"""
Peak-focused forecasting: can we detect demand peaks better than a mean forecast?

Peak event = target load >= 90th percentile of the training window.
Compared per walk-forward fold:
  * Slot mean                      (weekday x time lookup)
  * Hybrid mean (GBM residual)     (best average-error model)
  * Hybrid + tuned alert margin    (alert when forecast >= threshold - margin,
                                    margin tuned on the last 15% of the training window)
  * Quantile hybrid (q=0.90)       (GBM trained for the 90th percentile of the residual)
  * Quantile hybrid + tuned margin

Usage: python python/peak_alerting.py [--out results/benchmark_walkforward]
"""
import argparse, os, sys, warnings
warnings.filterwarnings("ignore")
import numpy as np, pandas as pd
from sklearn.ensemble import HistGradientBoostingRegressor as GBM
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from benchmark_baselines import simulate, build_features


def prf(y, flag, thr):
    ap = y >= thr
    tp, fp, fn = (ap & flag).sum(), (~ap & flag).sum(), (ap & ~flag).sum()
    rec, prec = tp/max(tp+fn, 1), tp/max(tp+fp, 1)
    return rec, prec, 2*prec*rec/max(prec+rec, 1e-9), fp


def forecasts(Xv, yv, slot, tr, te):
    """Return slot-mean, hybrid-mean and hybrid-q90 forecasts for te, fitted on tr."""
    sm = pd.Series(yv[tr]).groupby(slot[tr]).mean()
    f = lambda i: pd.Series(slot[i]).map(sm).fillna(yv[tr].mean()).values
    s_tr, s_te = f(tr), f(te)
    Htr, Hte = np.column_stack([Xv[tr], s_tr]), np.column_stack([Xv[te], s_te])
    r = yv[tr] - s_tr
    mean = s_te + GBM(max_iter=300, learning_rate=0.05, random_state=0).fit(Htr, r).predict(Hte)
    q90 = s_te + GBM(loss="quantile", quantile=0.9, max_iter=300, learning_rate=0.05,
                     random_state=0).fit(Htr, r).predict(Hte)
    return {"Slot mean": s_te, "Hybrid mean (GBM)": mean, "Quantile hybrid q90": q90}


def tune_margin(y, f, thr):
    best, bm = -1, 0.0
    for m in np.arange(0, 40.5, 1.0):
        s = prf(y, f >= thr - m, thr)[2]
        if s > best:
            best, bm = s, m
    return bm


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--folds", type=int, default=5)
    ap.add_argument("--out", default="results/benchmark_walkforward")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    X, y, tgt = build_features(simulate())
    Xv, yv = X.values, y.values
    N = len(yv); n0 = N//2; blk = (N-n0)//a.folds
    slot = (tgt.dt.day_of_week*96 + tgt.dt.hour*4 + tgt.dt.minute//15).values
    rows = []
    for k in range(a.folds):
        tr = np.arange(0, n0+k*blk); te = np.arange(n0+k*blk, n0+(k+1)*blk)
        thr = np.percentile(yv[tr], 90)
        nfit = int(0.85*len(tr)); fit, val = tr[:nfit], tr[nfit:]
        Fv = forecasts(Xv, yv, slot, fit, val)      # for margin tuning (no peeking at test)
        Ft = forecasts(Xv, yv, slot, tr, te)
        for name, f in Ft.items():
            for tuned in (False, True):
                if name == "Slot mean" and tuned is False:
                    label = name
                elif tuned:
                    label = name + " + tuned margin"
                else:
                    label = name
                m = tune_margin(yv[val], Fv[name], thr) if tuned else 0.0
                rec, prec, f1, fp = prf(yv[te], f >= thr - m, thr)
                rows.append(dict(Model=label, Fold=k+1, Margin=m, Recall=rec, Precision=prec, F1=f1,
                                 FalseAlarmsPerDay=fp/(len(te)/96)))
    R = pd.DataFrame(rows).drop_duplicates(["Model", "Fold"])
    S = R.groupby("Model")[["Recall", "Precision", "F1", "FalseAlarmsPerDay", "Margin"]].agg(["mean", "std"])
    S = S.sort_values(("F1", "mean"), ascending=False)
    R.to_csv(os.path.join(a.out, "python_peak_alerting_all_folds.csv"), index=False)
    S.to_csv(os.path.join(a.out, "python_peak_alerting_summary.csv"))
    pd.set_option("display.width", 200)
    print(S.round(3).to_string())


if __name__ == "__main__":
    main()
