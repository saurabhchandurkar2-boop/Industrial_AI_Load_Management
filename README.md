# Industrial AI Load Management System

> Industrial electrical load forecasting, peak-alert tuning, energy management and monitoring in MATLAB, with an honest benchmark of what the neural network really adds.

![MATLAB](https://img.shields.io/badge/MATLAB-R2024a%2B-orange)
![AI](https://img.shields.io/badge/AI-ANN%20%2B%20Hybrid%20Forecasting-blue)
![Status](https://img.shields.io/badge/Project-Active-success)
![License](https://img.shields.io/badge/License-MIT-green)

---

## Overview

A MATLAB platform for industrial load monitoring and **15-minute-ahead load forecasting**, with predictive peak management, alert decisions, energy recommendations and dashboards. The forecaster went through six ANN generations (V2 to V6) and was then re-examined against simple baselines. That produced a **hybrid forecaster** and a **tunable peak-alert** model.

**The main finding:** ANN V6 scores R2 of about 0.995, but on this simulated plant a plain weekday x time-of-day lookup table scores the same. Letting that lookup carry the schedule and fitting a small model on what it misses cuts average error and gives a peak alert with a chosen operating point. That result is for the simulated plant: on two real public load datasets the hybrid is at best slightly ahead of plain Ridge (see [Real-data check](#real-data-check-uci-electricity-load-diagrams-2012-2014)).

---

## Results at a Glance

The first three tables are MATLAB runs on the simulated dataset (`rng(42)`); reproduce them with the Quick Start below. The two real-data checks further down are Python runs on public datasets.

### Single test split (last 15% of the year)

| Model | MAE (kW) | RMSE (kW) | R2 |
|---|---:|---:|---:|
| ANN V6 [32 16] | 8.60 | 11.90 | 0.9954 |
| Weekday x time lookup | 8.20 | 11.23 | 0.9959 |
| **Hybrid (lookup + Ridge residual)** | **7.69** | **10.57** | **0.9964** |

### Walk-forward benchmark (3 time folds, 2 seeds)

One test split is a single season. Walk-forward validation trains on the past, tests on the next block, then moves forward.

| Model | MAE (kW) | RMSE (kW) | R2 | Peak recall |
|---|---:|---:|---:|---:|
| **Hybrid: lookup + Ridge residual** | **7.96** | 10.97 | 0.9961 | 0.16 |
| Hybrid: lookup + ANN residual | 8.52 | 11.57 | 0.9956 | 0.32 |
| Weekday x time lookup | 8.88 | 12.07 | 0.9952 | 0.59 |
| Seasonal naive (7 days) | 10.62 | 14.72 | 0.9929 | 0.26 |
| **ANN V6 [32 16]** | **12.44** | 19.09 | 0.9880 | 0.38 |
| Persistence (load now) | 16.04 | 37.07 | 0.9550 | 0.28 |

Full table: [`results/benchmark_walkforward/`](results/benchmark_walkforward/). The benchmark caps the network at 300 epochs, below the 548 its own training run used, so V6's figure may be slightly pessimistic. With 3 folds and 2 seeds, small gaps are not conclusive, but the gap between V6 and the rest is.

### Peak alerts (top 10% of load)

Models trained for average error flatten peaks, so peaks get their own alert rule: raise an alert when `forecast >= peak threshold - margin`. The margin is set on validation data to reach a target recall.

| Setting | Peaks caught | Alerts that were real | False alarms per day |
|---|---:|---:|---:|
| Hybrid, no margin | 18% | n/a | low |
| **Hybrid + margin (target 80% on validation)** | **89%** | 34% | 11.1 |

Raise `TargetRecall` to miss fewer peaks at the cost of more false alarms. Precision stays near 0.3 for every model tried, because the simulator's random noise decides which single 15-minute intervals cross the limit. Choose the operating point by the cost of a missed peak against a false alarm.

### Real-data check (UCI Electricity Load Diagrams, 2012-2014)

The same walk-forward test on real 15-minute data: [370 Portuguese clients](https://archive.ics.uci.edu/dataset/321/electricityloaddiagrams20112014) (CC BY 4.0), summed into one load, 5 time folds. Run it with `python python/benchmark_real_data.py`. Only the Python baselines were run here, not the MATLAB ANN.

| Model | MAE (kW) | RMSE (kW) | R2 | Skill vs persistence |
|---|---:|---:|---:|---:|
| **Ridge (lags + time)** | **5,175** | 8,055 | 0.989 | +15.1% |
| Hybrid: rolling lookup + Ridge residual | 5,186 | 7,999 | 0.989 | +14.9% |
| Hybrid: lookup + Ridge residual | 5,194 | 8,069 | 0.989 | +14.8% |
| Persistence (load now) | 6,114 | 9,404 | 0.985 | 0 |
| Seasonal naive (24 h) | 10,760 | 16,753 | 0.942 | -77% |
| Seasonal naive (7 d) | 14,482 | 21,862 | 0.915 | -135% |
| Rolling lookup (last 8 weeks) | 18,996 | 27,431 | 0.864 | -211% |
| Weekday x time lookup | 32,401 | 42,144 | 0.697 | -416% |

What this shows:

- **The simulated result does not carry over.** On the simulated plant a weekday x time lookup is almost as good as the best model. On real data it is the worst model, because real load drifts (clients join and leave, levels shift over the years), so a fixed weekly average goes stale.
- **A fresher lookup helps but is not enough.** Averaging only the last 8 weeks cuts the lookup's error from 32,401 to 18,996 kW, yet it is still about three times worse than "load now".
- **The hybrid gains nothing here.** Both hybrids are within 0.3% of plain Ridge. The fold-to-fold spread is about 540 kW, so differences this small are noise. On real data the recent load values carry the signal, and a weekly profile adds nothing on top of them.
- **Real forecasting is harder.** The best models beat "load now" by about 15%, against about 50% on the simulated plant.
- **What does hold:** R2 near 0.99 says little. Persistence alone scores 0.985, so compare against baselines, as this repo does.

### Second real-data check: Delhi grid load (India, 2023-2026)

Delhi's city-wide electricity demand, every 5 minutes, from the [Delhi SLDC data on Kaggle](https://www.kaggle.com/datasets/prash4nt/delhi-sldc-load-data-5-min-resolution) (April 2023 to January 2026, mean load about 4,320 MW). Each three 5-minute readings are averaged into one 15-minute value. The Kaggle page states no licence, so the file is not included in this repo: download `load_data.csv` yourself and run `python python/benchmark_real_data.py --dataset delhi --data path/to/load_data.csv`. This is a whole city, not a single plant, so it shows how the models behave on Indian demand, not on an Indian factory. Same 5-fold walk-forward test.

| Model | MAE (MW) | RMSE (MW) | R2 | Skill vs persistence |
|---|---:|---:|---:|---:|
| **Hybrid: lookup + Ridge residual** | **30.6** | 46.5 | 0.997 | +47.1% |
| Ridge (lags + time) | 31.0 | 46.8 | 0.997 | +46.4% |
| Hybrid: rolling lookup + Ridge residual | 31.0 | 46.8 | 0.997 | +46.4% |
| Persistence (load now) | 58.1 | 77.9 | 0.992 | 0 |
| Seasonal naive (24 h) | 236.9 | 332.2 | 0.850 | -313% |
| Seasonal naive (7 d) | 374.5 | 498.5 | 0.644 | -556% |
| Rolling lookup (last 8 weeks) | 655.9 | 840.8 | 0.102 | -1031% |
| Weekday x time lookup | 1,096.1 | 1,290.8 | -1.175 | -1780% |

What this shows:

- **Learned models help a lot here.** Ridge and the hybrids roughly halve the error of "load now" (+47%), a much bigger gain than on the Portuguese data (+15%).
- **The hybrid's edge is small.** It beats plain Ridge by 0.4 MW (1.3%) on average and wins in 4 of 5 folds, but the fold-to-fold spread is about 1.5 MW. That is modest evidence, not proof. Its error is 0.71% of mean load, against 1.35% for "load now".
- **Lookup tables alone fail on seasonal load.** Delhi demand swings between summer and winter, so a weekly profile goes stale quickly; the weekday x time lookup has a negative R2.
- **Fewer rows than the file holds.** 74,632 of roughly 92,000 possible rows were used, because the 8-week feature needs all eight earlier weeks present and gaps or zero readings remove rows.

---

## Quick Start (fresh clone)

```matlab
setup_project                   % folders, data, train V6
benchmark_walkforward           % V6 vs baselines vs hybrids
train_hybrid_v6                 % hybrid + peak-alert margin
industrial_ai_dashboard_pro     % results dashboard
industrial_ai_master_controller % live forecast + alarms
check_hybrid_integration        % 3 PASS/FAIL checks
run_complete_project            % legacy integrated system
```

`data/` and `models/` are git-ignored, so `setup_project` regenerates them. Requires MATLAB R2024a or newer with the Deep Learning Toolbox for V6 training; the hybrid model needs no neural network.

**Older programs need the V4 network.** `integrated_industrial_ai_system`, `industrial_alert_decision_engine`, `predictive_peak_management_v2`, `energy_management_ai`, `real_time_data_engine`, `industrial_ai_dashboard_v4` and `industrial_ai_master_dashboard` load the earlier V4 model, which `setup_project` does not create. Train it first with `prepare_ann_data_v4`, then `train_ann_model_v4`. The hybrid model, `industrial_ai_dashboard_pro` and `industrial_ai_master_controller` do not need it. These older programs were not re-tested during the cleanup.

No MATLAB? An independent Python version of the benchmarks needs only NumPy, pandas and scikit-learn:

```bash
python python/benchmark_baselines.py --seeds 3
python python/peak_alerting.py
```

It re-creates the simulator with its own random stream, so its numbers differ slightly from MATLAB; the model ranking is the same.

---

## Dashboard

`industrial_ai_dashboard_pro` is a dark-theme results dashboard with four tabs: **Overview** (KPIs and forecast against actual with the peak threshold and missed peaks), **Model Comparison**, **Peak Alerts** and **Error Analysis**. It reads saved result files, so it opens instantly, and it shows the hybrid model automatically once `train_hybrid_v6` has run.

<p align="center"><img src="docs/images/dashboard_overview.png" width="900"></p>

---

## Using the Hybrid Model

```matlab
model = train_hybrid_v6('TargetRecall',0.90);
% tunes the peak-alert operating point
[forecast, alert] = predict_hybrid_v6(X, targetTime);
% X: samples x 72 V6 features
```

How it works:
1. A lookup of the mean load for each weekday and 15-minute slot, learned from the training years.
2. Ridge regression on the 72 V6 features plus the lookup value, fitted to the residual.
3. An alert margin chosen on the validation split, so the test split stays untouched.

---

## Limitations

- **Mostly simulated data.** The hybrid model's clear advantage was measured on simulated data. On two real datasets it is at best slightly ahead of plain Ridge (+1.3% on Delhi grid load, none on Portuguese client load; see the real-data checks above). Treat the simulated results as a test of the method, not as expected accuracy on a real plant. No real single-plant 15-minute data was tested.
- **Current load is visible to the model.** Feature columns 3 to 8 are the six machine kW readings at time T. Their sum is the plant load at T, even though the lag features start at T-15 min.
- **One simulated year.** Seasonal effects beyond one year are not tested.
- **Original V6 report.** An earlier training run reported MAE 7.915 kW and R2 0.99616. Retraining on the same data gave 8.60 kW and 0.9954. Training is not fully repeatable run to run, which is another reason to report spread over several runs.

---

## Original ANN V6 Report (earlier training run)

| Metric | Result |
|---|---:|
| MAE | 7.915 kW |
| RMSE | 10.853 kW |
| MAPE | 4.529% |
| R2 | 0.99616 |
| Mean bias | 1.432 kW |
| Maximum error | 56.726 kW |

| Load range | MAE |
|---|---:|
| Low | 5.357 kW |
| Medium | 5.780 kW |
| High | 12.611 kW |
| Peak | 13.600 kW |

<p align="center">
  <img src="results/ann_v6_forecast_training/ann_v6_forecast_actual_vs_predicted.png" width="800">
</p>

<p align="center">
  <img src="results/ann_v6_forecast_training/ann_v6_forecast_error_distribution.png" width="650">
</p>

<p align="center">
  <img src="results/ann_v6_forecast_performance_test/ann_v6_forecast_performance_test.png" width="800">
</p>

The `documentation/` reports describe the project as originally delivered, before the benchmark above.

---

## System Architecture

```text
Industrial electrical data (simulated)
                  |
                  v
      Data generation and 72 V6 features
                  |
      +-----------+-----------+
      |           |           |
      v           v           v
  ANN V6        Hybrid     Baselines
 (neural     (lookup +    (persistence,
  network)    Ridge)       seasonal, lookup)
      |           |           |
      +-----------+-----------+
                  |
                  v
   Walk-forward benchmark, peak-alert margin
                  |
                  v
   Peak management -> alerts, recommendations
                  |
                  v
      Dashboard and master controller
```

---

## Repository Layout

| Path | Contents |
|---|---|
| `setup_project.m` | One-command setup for a fresh clone |
| `matlab/` | Pipeline, training, hybrid model, evaluation, dashboards |
| `matlab/evaluation/` | Walk-forward benchmark and `check_hybrid_integration` |
| `matlab/industrial_ai_master_controller.m` | Live forecast and alarm window (hybrid model) |
| `python/` | Independent Python benchmarks, including the real-data test |
| `results/` | Figures and benchmark tables |
| `tests/` | Validation scripts |
| `docs/images/` | Screenshots used in this README |
| `archive/` | Superseded ANN V2/V3/V5 scripts and early dashboards (history kept) |
| `documentation/` | Reports from the original release |
