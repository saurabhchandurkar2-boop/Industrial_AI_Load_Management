"""
Independent Python re-implementation of the walk-forward benchmark.

Purpose
-------
* Lets anyone without a MATLAB licence check how a 15-minute-ahead ANN
  compares with trivial baselines on the same kind of simulated plant data.
* Cross-checks the MATLAB script matlab/evaluation/benchmark_walkforward.m.

NOTE: this re-creates the simulator of generate_industrial_dataset_v2.m in
NumPy with its own random stream, so absolute numbers differ slightly from
the MATLAB dataset (rng(42) in MATLAB is a different generator).  The
*ranking* of models is what matters.

Usage:  python python/benchmark_baselines.py [--seeds 3] [--out results/benchmark_walkforward]
"""
import argparse, os, warnings
warnings.filterwarnings("ignore")
import numpy as np
import pandas as pd
from sklearn.neural_network import MLPRegressor
from sklearn.preprocessing import StandardScaler
from sklearn.linear_model import Ridge
from sklearn.ensemble import HistGradientBoostingRegressor


def simulate(seed=42):
    rng = np.random.default_rng(seed)
    t = pd.date_range("2025-01-01", "2025-12-31 23:45", freq="15min")
    N = len(t)
    h = t.hour.values
    wk = t.day_of_week.values >= 5            # Sat/Sun
    doy = t.day_of_year.values
    work = (h >= 8) & (h < 18) & ~wk
    s1 = (h >= 6) & (h < 14) & ~wk
    s2 = (h >= 14) & (h < 22) & ~wk
    night = ~s1 & ~s2
    shift = s1 | s2

    prod = np.where(work, 75 + 12*np.sin((h-8)/10*np.pi) + 5*rng.standard_normal(N),
                    20 + 4*rng.standard_normal(N))
    prod = np.clip(prod, 0, 100)
    temp = 29 + 5*np.sin(2*np.pi*(h-14)/24) + 3*np.sin(2*np.pi*doy/365) + 1.5*rng.standard_normal(N)

    m1 = np.where(shift, 0.55 + 0.35*prod/100, 0.08)
    m2 = np.where(shift, 0.50 + 0.40*prod/100, 0.06)
    comp = np.where(work, 0.45 + 0.40*prod/100, 0.18)
    pump = np.where(work, 0.35 + 0.35*prod/100, 0.12)
    te = np.maximum(0, temp - 24)/15
    hvac = np.where(work, 0.25 + 0.50*te, 0.15 + 0.20*te)
    light = np.where(work, 0.75, 0.25)

    def jitter(f, s):
        return np.clip(f*(1 + s*rng.standard_normal(N)), 0, 1)
    m1, m2 = jitter(m1, .04), jitter(m2, .04)
    comp, pump, hvac, light = jitter(comp, .05), jitter(pump, .05), jitter(hvac, .05), jitter(light, .03)

    def meas(rating, f, s):
        return np.maximum(0, rating*f + s*rng.standard_normal(N))
    M1, M2 = meas(150, m1, 3), meas(180, m2, 3)
    C, P = meas(120, comp, 2), meas(80, pump, 1.5)
    H, L = meas(100, hvac, 1.5), meas(40, light, .5)
    total = M1 + M2 + C + P + H + L
    machines = (M1 > 20).astype(int) + (M2 > 20) + (C > 15) + (P > 10) + (H > 10) + (L > 5)
    return pd.DataFrame(dict(time=t, activePower=total, temperature=temp, production=prod,
                             m1=M1, m2=M2, comp=C, pump=P, hvac=H, light=L, machines=machines))


def build_features(df):
    """Inputs known at time T; target = activePower at T+15 min (like V6)."""
    p = df["activePower"]
    X = pd.DataFrame({c: df[c] for c in ["temperature", "production", "m1", "m2", "comp",
                                          "pump", "hvac", "light", "machines"]})
    for k in (1, 2, 3, 4, 8, 16):
        X[f"lag{k}"] = p.shift(k)
    X["mean4"] = p.shift(1).rolling(4).mean()
    X["std4"] = p.shift(1).rolling(4).std()
    X["mean16"] = p.shift(1).rolling(16).mean()
    tgt = df["time"] + pd.Timedelta(minutes=15)
    X["hs"], X["hc"] = np.sin(2*np.pi*(tgt.dt.hour+tgt.dt.minute/60)/24), np.cos(2*np.pi*(tgt.dt.hour+tgt.dt.minute/60)/24)
    X["weekend"] = (tgt.dt.day_of_week >= 5).astype(float)
    y = p.shift(-1)
    ok = X.notna().all(axis=1) & y.notna()
    return X[ok].reset_index(drop=True), y[ok].reset_index(drop=True), tgt[ok].reset_index(drop=True)


def metrics(y, yh, thr):
    e = yh - y
    ap, pp = y >= thr, yh >= thr
    tp, fp, fn = (ap & pp).sum(), (~ap & pp).sum(), (ap & ~pp).sum()
    rec, prec = tp/max(tp+fn, 1), tp/max(tp+fp, 1)
    return dict(MAE=np.abs(e).mean(), RMSE=np.sqrt((e**2).mean()),
                MAPE=100*(np.abs(e)/np.maximum(np.abs(y), 1)).mean(),
                R2=1 - (e**2).sum()/((y-y.mean())**2).sum(),
                PeakRecall=rec, PeakPrecision=prec)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--seeds", type=int, default=3)
    ap.add_argument("--folds", type=int, default=5)
    ap.add_argument("--out", default="results/benchmark_walkforward")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)

    X, y, tgt = build_features(simulate())
    Xv, yv = X.values, y.values
    N = len(yv)
    n0 = N//2
    blk = (N - n0)//a.folds
    slot = ((tgt.dt.day_of_week*96) + tgt.dt.hour*4 + tgt.dt.minute//15).values
    rows = []
    for k in range(a.folds):
        tr = np.arange(0, n0 + k*blk)
        te = np.arange(n0 + k*blk, n0 + (k+1)*blk)
        thr = np.percentile(yv[tr], 90)
        preds = {
            "Persistence (load at T)": X["m1"].values[te] + X["m2"].values[te] + X["comp"].values[te]
                                       + X["pump"].values[te] + X["hvac"].values[te] + X["light"].values[te],
            "Seasonal naive (24 h)": yv[te - 96],
            "Seasonal naive (7 d)": yv[te - 672],
        }
        sm = pd.Series(yv[tr]).groupby(slot[tr]).mean()
        preds["Slot mean (weekday x time)"] = pd.Series(slot[te]).map(sm).fillna(yv[tr].mean()).values
        sc = StandardScaler().fit(Xv[tr])
        preds["Ridge (all features)"] = Ridge(alpha=1.0).fit(sc.transform(Xv[tr]), yv[tr]).predict(sc.transform(Xv[te]))
        # --- residual hybrids: slot-mean forecast + model of what the schedule misses ---
        smf = lambda idx: pd.Series(slot[idx]).map(sm).fillna(yv[tr].mean()).values
        sm_tr, sm_te = smf(tr), smf(te)
        Htr = np.column_stack([Xv[tr], sm_tr]); Hte = np.column_stack([Xv[te], sm_te])
        hs = StandardScaler().fit(Htr)
        res_tr = yv[tr] - sm_tr
        preds["Hybrid: slot mean + Ridge residual"] = sm_te + Ridge(alpha=1.0).fit(hs.transform(Htr), res_tr).predict(hs.transform(Hte))
        preds["Hybrid: slot mean + GBM residual"] = sm_te + HistGradientBoostingRegressor(
            max_iter=300, learning_rate=0.05, random_state=0).fit(Htr, res_tr).predict(Hte)
        for s in range(a.seeds):
            hn = MLPRegressor(hidden_layer_sizes=(32, 16), activation="tanh", early_stopping=True,
                              validation_fraction=0.15, max_iter=500, n_iter_no_change=25, random_state=s)
            hn.fit(hs.transform(Htr), res_tr)
            rows.append(dict(Model="Hybrid: slot mean + ANN residual", Fold=k+1, Seed=s+1,
                             **metrics(yv[te], sm_te + hn.predict(hs.transform(Hte)), thr)))
        for s in range(a.seeds):
            nn = MLPRegressor(hidden_layer_sizes=(32, 16), activation="tanh", early_stopping=True, validation_fraction=0.15,
                              max_iter=300, n_iter_no_change=25, random_state=s)
            nn.fit(sc.transform(Xv[tr]), yv[tr])
            rows.append(dict(Model="ANN [32 16]", Fold=k+1, Seed=s+1,
                             **metrics(yv[te], nn.predict(sc.transform(Xv[te])), thr)))
        for name, p in preds.items():
            rows.append(dict(Model=name, Fold=k+1, Seed=0, **metrics(yv[te], p, thr)))
    R = pd.DataFrame(rows)
    R.to_csv(os.path.join(a.out, "python_walkforward_all_folds.csv"), index=False)
    S = R.groupby("Model")[["MAE", "RMSE", "MAPE", "R2", "PeakRecall", "PeakPrecision"]].agg(["mean", "std"])
    base = R[R.Model.str.startswith("Persistence")]["RMSE"].mean()
    S[("SkillVsPersistence", "")] = 1 - S[("RMSE", "mean")]/base
    S = S.sort_values(("RMSE", "mean"))
    S.to_csv(os.path.join(a.out, "python_walkforward_summary.csv"))
    pd.set_option("display.width", 200)
    print(f"samples={N}, folds={a.folds}, test block={blk} steps")
    print(S.round(3).to_string())


if __name__ == "__main__":
    main()
