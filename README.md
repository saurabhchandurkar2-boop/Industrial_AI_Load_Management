# Industrial AI Load Management System

> AI-powered industrial electrical load forecasting, energy management, predictive peak management, alert intelligence, and real-time monitoring system developed in MATLAB.

![MATLAB](https://img.shields.io/badge/MATLAB-R2024a%2B-orange)
![AI](https://img.shields.io/badge/AI-ANN%20Forecasting-blue)
![Status](https://img.shields.io/badge/Project-Completed-success)
![License](https://img.shields.io/badge/License-MIT-green)

---

## Project Overview

The **Industrial AI Load Management System** is an integrated artificial-intelligence-based platform designed for industrial electrical load monitoring, forecasting, energy management, predictive peak-load analysis, alert decision-making, and real-time visualization.

The system was developed progressively through multiple Artificial Neural Network (ANN) generations, from **ANN V2 to ANN V6 Forecast**, with improvements in feature engineering, forecasting methodology, validation, leakage analysis, timing verification, and system integration.

The final system combines:

- Industrial electrical load analysis
- ANN-based future load forecasting
- Predictive peak-load management
- Intelligent industrial alerts
- Energy-management recommendations
- Machine-level energy analysis
- Real-time load prediction
- Integrated AI decision logic
- MATLAB monitoring dashboards
- Automated testing and validation

---

# ANN V6 Forecast Performance

The final **ANN V6 Forecast** model achieved strong predictive performance on the project test dataset.

| Performance Metric | Result |
|---|---:|
| **MAE** | **7.915 kW** |
| **RMSE** | **10.853 kW** |
| **MAPE** | **4.529%** |
| **R-squared (R2)** | **0.99616** |
| **Mean Bias** | **1.432 kW** |
| **Maximum Error** | **56.726 kW** |
| **Performance Test** | **PASS** |

### Load-Range Performance

| Load Range | MAE |
|---|---:|
| Low Load | 5.357 kW |
| Medium Load | 5.780 kW |
| High Load | 12.611 kW |
| Peak Load | 13.600 kW |

**Peak Load RMSE:** 16.763 kW

The ANN V6 model provides a high-accuracy forecasting foundation for predictive industrial load management.

### ANN V6 Forecast Results

#### Actual vs Predicted Load

<p align="center">
  <img src="results/ann_v6_forecast_training/ann_v6_forecast_actual_vs_predicted.png" width="800">
</p>

#### Prediction Error Distribution

<p align="center">
  <img src="results/ann_v6_forecast_training/ann_v6_forecast_error_distribution.png" width="650">
</p>

#### Final Performance Test

<p align="center">
  <img src="results/ann_v6_forecast_performance_test/ann_v6_forecast_performance_test.png" width="800">
</p>

---

# Quick Start (fresh clone)

```matlab
setup_project                 % creates folders, generates data, builds V6 dataset, trains V6
benchmark_walkforward         % ANN V6 vs baselines, 5-fold walk-forward, 5 seeds
run_complete_project          % launch the integrated system
industrial_ai_dashboard_pro   % modern results dashboard (forecast, model comparison, peak alerts, errors)
```

`data/` and `models/` are git-ignored, so `setup_project` regenerates them
(the simulator is seeded, `rng(42)`). No MATLAB? `python python/benchmark_baselines.py`
runs an independent NumPy/scikit-learn version of the benchmark.

---

# How Good Is V6, Really? (Benchmark Notes)

The headline V6 numbers come from one chronological 70/15/15 split of one
simulated year, so the test set is only the last ~2 months. `matlab/evaluation/benchmark_walkforward.m`
re-scores the model with expanding-window validation and compares it to simple baselines
(persistence, seasonal-naive, weekday x time-slot mean, ridge).

An indicative run of the Python version (before the hybrid models were added) on data from the same simulator
(`results/benchmark_walkforward/python_walkforward_summary.csv`) found that a
**weekday x time-of-day lookup table already reaches MAE ~8.5 kW and R2 ~0.996**,
which is the same level as the reported V6 result. On simulated data
with a fixed shift schedule this is expected, and it means R2 alone does not show the ANN
learning anything beyond the schedule. Run `benchmark_walkforward` to see how V6 compares.

Adding a **hybrid** (weekday x time lookup + a model of the residual) lowered MAE from 8.5
to ~7.8 kW (std over folds 0.3, versus ~14 for a plain ANN). It did *not* improve peak recall
(0.57 -> 0.2-0.3): models trained on squared error shrink toward the mean, so peaks need their
own treatment (lower alert threshold or quantile model).

`python/peak_alerting.py` tests peak detection directly (peak = top 10% of load). A 90th-percentile
(quantile) hybrid catches ~97% of peaks but raises ~15 false alarms/day; a tuned-margin slot mean
catches ~82% with ~10/day. Precision stays near 0.3 for every model because the simulator's
random noise decides which individual intervals cross the limit, so choose the operating point by
the cost of a missed peak versus a false alarm.

Known caveats:
- Data is simulated; real plants have breakdowns, holidays, and drifting behaviour.
- Feature columns 3-8 (the six machine kW readings at time T) sum to the plant load at T,
  so the model sees the current load even though the `lag` features start at T-15 min.
- Peak-event recall/precision are reported alongside MAE/RMSE, since peak management
  cares about exceeding a limit, not average error.

---

# System Architecture

```text
Industrial Electrical Data
            |
            v
Data Generation / Preprocessing
            |
            v
Feature Engineering
            |
            v
ANN Dataset Preparation
            |
            v
ANN V6 Load Forecasting
            |
            +----------------------+
            |                      |
            v                      v
    Prediction Analysis     Model Testing
            |               and Validation
            +----------+-----------+
                       |
                       v
            Predictive Peak Management
                       |
          +------------+------------+
          |            |            |
          v            v            v
   Energy Management  Alert      Real-Time
                      Engine     Monitoring
          |            |            |
          +------------+------------+
                       |
                       v
              Master AI Controller
                       |
                       v
              Industrial AI Dashboard