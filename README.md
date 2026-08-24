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