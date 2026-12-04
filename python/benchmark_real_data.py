"""Walk-forward benchmark on REAL load data.

Two datasets are supported (--dataset):
  uci    UCI Electricity Load Diagrams 2011-2014 (Portugal, 15-min, auto-download)
  delhi  Delhi SLDC grid load, 5-min in MW, resampled to 15-min (Kaggle download,
         pass the CSV with --data; columns: timestamp, load_MW)

Same question as the simulated benchmark: does a learned model beat simple baselines
at 15-minute-ahead forecasting?  Real data has weather, holidays and noise that the
simulated plant does not, so this is the more honest test.

Data: https://archive.ics.uci.edu/dataset/321/electricityloaddiagrams20112014
      15-minute electricity use of 370 Portuguese clients, CC BY 4.0.
      We sum all clients (from 2012 on, when nearly all of them exist) into one
      "plant" load, then forecast the load 15 minutes ahead.

Usage:
    python python/benchmark_real_data.py                  # UCI, downloads ~250 MB once
    python python/benchmark_real_data.py --dataset delhi --data path\\to\\load_data.csv
    python python/benchmark_real_data.py --data path\\to\\LD2011_2014.txt
    python python/benchmark_real_data.py --folds 5 --start 2012-01-01

Output: results/benchmark_walkforward/real_data_uci_summary.csv (+ _all_folds.csv)
Needs only numpy and pandas.
"""
import argparse
import os
import sys
import urllib.request
import zipfile

import numpy as np
import pandas as pd

URL = "https://archive.ics.uci.edu/static/public/321/electricityloaddiagrams20112014.zip"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def get_data_file(path):
    if path and os.path.isfile(path):
        return path
    ext = os.path.join(ROOT, "data", "external")
    os.makedirs(ext, exist_ok=True)
    txt = os.path.join(ext, "LD2011_2014.txt")
    if os.path.isfile(txt):
        return txt
    zpath = os.path.join(ext, "electricityloaddiagrams20112014.zip")
    if not os.path.isfile(zpath):
        print("Downloading UCI dataset (~250 MB) ...")
        urllib.request.urlretrieve(URL, zpath)
    with zipfile.ZipFile(zpath) as z:
        name = [n for n in z.namelist() if n.endswith("LD2011_2014.txt")][0]
        z.extract(name, ext)
        if os.path.join(ext, name) != txt:
            os.replace(os.path.join(ext, name), txt)
    return txt


def load_plant(path, start):
    df = pd.read_csv(path, sep=";", decimal=",", index_col=0, parse_dates=True)
    df = df.loc[start:]
    total = df.sum(axis=1)
    total = total.where(total > 0)          # zero rows are the March DST gap
    total = total.asfreq("15min")
    return total


def load_delhi(path):
    df = pd.read_csv(path, parse_dates=["timestamp"])
    ser = df.set_index("timestamp")["load_MW"].sort_index()
    ser = ser[~ser.index.duplicated()]
    ser = ser.where(ser > 0)                 # zero / negative readings are faults
    return ser.resample("15min").mean()      # mean of three 5-minute readings


def build(total):
    y = total
    f = pd.DataFrame(index=y.index)
    for lag in (0, 1, 2, 3, 4, 8, 16, 96, 672):
        f[f"lag{lag}"] = y.shift(lag)
    f["mean4"] = y.rolling(4).mean()
    f["mean16"] = y.rolling(16).mean()
    # same weekday and time, averaged over the previous 8 weeks (only past values:
    # the target one week ago is y.shift(672 - 1) seen from time T)
    f["slot8"] = pd.concat([y.shift(672 * k - 1) for k in range(1, 9)], axis=1).mean(axis=1, skipna=False)
    f["ramp1"] = f["lag0"] - f["lag1"]
    f["ramp4"] = f["lag0"] - f["lag4"]
    tgt_time = y.index + pd.Timedelta(minutes=15)
    h = tgt_time.hour + tgt_time.minute / 60
    d = tgt_time.day_of_week
    f["hsin"] = np.sin(2 * np.pi * h / 24)
    f["hcos"] = np.cos(2 * np.pi * h / 24)
    f["dsin"] = np.sin(2 * np.pi * d / 7)
    f["dcos"] = np.cos(2 * np.pi * d / 7)
    f["weekend"] = (d >= 5).astype(float)
    target = y.shift(-1)
    slot = (d * 96 + tgt_time.hour * 4 + tgt_time.minute // 15).astype(int)
    ok = f.notna().all(axis=1) & target.notna()
    return f[ok].to_numpy(float), target[ok].to_numpy(float), np.asarray(slot)[ok.to_numpy()], f.columns.tolist()


def ridge_fit(X, y, lam=1.0):
    mu, sd = X.mean(0), X.std(0) + 1e-9
    Z = (X - mu) / sd
    ym = y.mean()
    w = np.linalg.solve(Z.T @ Z + lam * np.eye(Z.shape[1]), Z.T @ (y - ym))
    return lambda Xn: ((Xn - mu) / sd) @ w + ym


def slot_table(slot_tr, y_tr):
    s = np.zeros(672)
    c = np.zeros(672)
    np.add.at(s, slot_tr, y_tr)
    np.add.at(c, slot_tr, 1)
    glob = y_tr.mean()
    return np.where(c > 0, s / np.maximum(c, 1), glob)


def metrics(y, p, persist):
    e = y - p
    mae = np.mean(np.abs(e))
    rmse = np.sqrt(np.mean(e ** 2))
    r2 = 1 - np.sum(e ** 2) / np.sum((y - y.mean()) ** 2)
    skill = 1 - mae / np.mean(np.abs(y - persist))
    return mae, rmse, r2, skill


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dataset", choices=["uci", "delhi"], default="uci")
    ap.add_argument("--data", default=None)
    ap.add_argument("--folds", type=int, default=5)
    ap.add_argument("--start", default="2012-01-01")
    ap.add_argument("--init", type=float, default=0.5, help="initial train fraction")
    ap.add_argument("--out", default=os.path.join(ROOT, "results", "benchmark_walkforward"))
    a = ap.parse_args()

    if a.dataset == "delhi":
        if not (a.data and os.path.isfile(a.data)):
            sys.exit("--dataset delhi needs --data path\\to\\load_data.csv")
        total = load_delhi(a.data)
        units = "MW"
    else:
        total = load_plant(get_data_file(a.data), a.start)
        units = "kW"
    X, y, slot, _cols = build(total)
    n = len(y)
    print(f"Plant load: {n} usable 15-min rows from {total.index[0]} to {total.index[-1]}")
    cols = _cols
    i96, i672, i0 = cols.index("lag96"), cols.index("lag672"), cols.index("lag0")
    iroll = cols.index("slot8")
    keep = [i for i, c in enumerate(cols) if c != "slot8"]   # Ridge does not see slot8

    start = int(a.init * n)
    edges = np.linspace(start, n, a.folds + 1).astype(int)
    rows = []
    for k in range(a.folds):
        tr = np.arange(0, edges[k])
        te = np.arange(edges[k], edges[k + 1])
        persist = X[te, i0]
        st = slot_table(slot[tr], y[tr])
        lookup = st[slot[te]]
        ridge = ridge_fit(X[tr][:, keep], y[tr])(X[te][:, keep])
        # hybrid: lookup + ridge on the residual (features + lookup value)
        Xh_tr = np.c_[X[tr][:, keep], st[slot[tr]]]
        Xh_te = np.c_[X[te][:, keep], lookup]
        hyb = lookup + ridge_fit(Xh_tr, y[tr] - st[slot[tr]])(Xh_te)
        roll = X[te, iroll]
        Xr_tr = np.c_[X[tr][:, keep], X[tr, iroll]]
        Xr_te = np.c_[X[te][:, keep], roll]
        hyb8 = roll + ridge_fit(Xr_tr, y[tr] - X[tr, iroll])(Xr_te)
        preds = {
            "Persistence": persist,
            "Seasonal naive (24 h)": X[te, i96],
            "Seasonal naive (7 d)": X[te, i672],
            "Weekday x time lookup": lookup,
            "Ridge (lags + time)": ridge,
            "Hybrid: lookup + Ridge residual": hyb,
            "Rolling lookup (last 8 weeks)": roll,
            "Hybrid: rolling lookup + Ridge residual": hyb8,
        }
        for name, p in preds.items():
            mae, rmse, r2, skill = metrics(y[te], p, persist)
            rows.append(dict(Fold=k + 1, Model=name, MAE=mae, RMSE=rmse, R2=r2, SkillVsPersistence=skill))
        print(f"fold {k + 1}/{a.folds} done ({len(te)} test rows)")

    allf = pd.DataFrame(rows)
    summ = allf.groupby("Model", sort=False).agg(
        MAE_mean=("MAE", "mean"), MAE_std=("MAE", "std"), RMSE_mean=("RMSE", "mean"),
        R2_mean=("R2", "mean"), SkillVsPersistence=("SkillVsPersistence", "mean")).reset_index()
    summ = summ.sort_values("MAE_mean").reset_index(drop=True)
    os.makedirs(a.out, exist_ok=True)
    allf.to_csv(os.path.join(a.out, f"real_data_{a.dataset}_all_folds.csv"), index=False)
    summ.to_csv(os.path.join(a.out, f"real_data_{a.dataset}_summary.csv"), index=False)
    pd.set_option("display.width", 140)
    print(f"\nWalk-forward results on real data: {a.dataset} (mean over folds, {units}; lower MAE is better)")
    print(summ.round(3).to_string(index=False))
    print(f"\nSaved to {a.out}")


if __name__ == "__main__":
    sys.exit(main())
