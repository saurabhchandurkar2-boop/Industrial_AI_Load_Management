function test_industrial_ai_system_final
%% ============================================================
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% FINAL AUTOMATED SYSTEM TEST
% ANN V6 | 72 FEATURES | Dashboard | Data Integrity
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('       INDUSTRIAL AI LOAD MANAGEMENT SYSTEM\n');
fprintf('              FINAL SYSTEM STRESS TEST\n');
fprintf('============================================================\n');

%% ============================================================
% PROJECT PATHS
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

modelFile = fullfile( ...
    projectRoot, ...
    'models', ...
    'industrial_load_ann_v6_forecast.mat');

datasetFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v6_forecast.mat');

rawDataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'simulated', ...
    'industrial_electrical_dataset_v2.csv');

resultsFolder = fullfile( ...
    projectRoot, ...
    'results');

%% ============================================================
% TEST COUNTERS
%% ============================================================

totalTests = 0;
passedTests = 0;
failedTests = 0;

%% ============================================================
% TEST 1 — MODEL FILE
%% ============================================================

fprintf('\n[TEST 1] Checking ANN V6 model file...\n');

totalTests = totalTests + 1;

if isfile(modelFile)

    fprintf('[PASS] ANN V6 model file exists\n');
    passedTests = passedTests + 1;

else

    fprintf('[FAIL] ANN V6 model file missing\n');
    failedTests = failedTests + 1;

end

%% ============================================================
% TEST 2 — MODEL CONTENT
%% ============================================================

fprintf('\n[TEST 2] Checking model contents...\n');

totalTests = totalTests + 1;

try

    M = load(modelFile);

    if isfield(M,'net') && ...
       isfield(M,'PS') && ...
       isfield(M,'YPS')

        fprintf('[PASS] net, PS and YPS found\n');
        passedTests = passedTests + 1;

    else

        fprintf('[FAIL] Required model variables missing\n');
        failedTests = failedTests + 1;

    end

catch ME

    fprintf('[FAIL] %s\n',ME.message);
    failedTests = failedTests + 1;

end

%% ============================================================
% TEST 3 — 72 FEATURES
%% ============================================================

fprintf('\n[TEST 3] Checking ANN feature count...\n');

totalTests = totalTests + 1;

try

    if M.net.inputs{1}.size == 72

        fprintf('[PASS] ANN V6 contains exactly 72 features\n');
        passedTests = passedTests + 1;

    else

        fprintf('[FAIL] Feature count is %d\n', ...
            M.net.inputs{1}.size);

        failedTests = failedTests + 1;

    end

catch ME

    fprintf('[FAIL] %s\n',ME.message);
    failedTests = failedTests + 1;

end

%% ============================================================
% TEST 4 — FORECAST DATASET
%% ============================================================

fprintf('\n[TEST 4] Checking forecast dataset...\n');

totalTests = totalTests + 1;

try

    D = load(datasetFile);

    if isfield(D,'XTest') && ...
       isfield(D,'YTest') && ...
       size(D.XTest,1) == 72

        fprintf('[PASS] Forecast dataset valid\n');
        fprintf('       Features : %d\n',size(D.XTest,1));
        fprintf('       Samples  : %d\n',size(D.XTest,2));

        passedTests = passedTests + 1;

    else

        fprintf('[FAIL] Forecast dataset structure invalid\n');
        failedTests = failedTests + 1;

    end

catch ME

    fprintf('[FAIL] %s\n',ME.message);
    failedTests = failedTests + 1;

end

%% ============================================================
% TEST 5 — RAW DATASET
%% ============================================================

fprintf('\n[TEST 5] Checking raw industrial dataset...\n');

totalTests = totalTests + 1;

try

    data = readtable(rawDataFile);

    requiredColumns = ...
        {'time','activePower'};

    missing = setdiff( ...
        requiredColumns, ...
        data.Properties.VariableNames);

    if isempty(missing)

        fprintf('[PASS] Raw dataset valid\n');
        fprintf('       Records : %d\n',height(data));

        passedTests = passedTests + 1;

    else

        fprintf('[FAIL] Required columns missing\n');
        failedTests = failedTests + 1;

    end

catch ME

    fprintf('[FAIL] %s\n',ME.message);
    failedTests = failedTests + 1;

end

%% ============================================================
% TEST 6 — TIME SERIES INTEGRITY
%% ============================================================

fprintf('\n[TEST 6] Checking time-series integrity...\n');

totalTests = totalTests + 1;

try

    data = sortrows(data,'time');

    timeDiff = minutes(diff(data.time));

    invalidIntervals = ...
        sum(abs(timeDiff - 15) > 0.001);

    if invalidIntervals == 0

        fprintf('[PASS] 15-minute sampling interval verified\n');
        passedTests = passedTests + 1;

    else

        fprintf('[WARNING] %d invalid time intervals detected\n', ...
            invalidIntervals);

        failedTests = failedTests + 1;

    end

catch ME

    fprintf('[FAIL] %s\n',ME.message);
    failedTests = failedTests + 1;

end

%% ============================================================
% TEST 7 — ANN COMPLETE TEST PREDICTION
%% ============================================================

fprintf('\n[TEST 7] Running complete ANN V6 test prediction...\n');

totalTests = totalTests + 1;

try

    XTest = D.XTest;
    YTest = D.YTest;

    XNorm = ...
        mapminmax('apply',XTest,M.PS);

    YPredNorm = ...
        M.net(XNorm);

    YPred = ...
        mapminmax( ...
        'reverse', ...
        YPredNorm, ...
        M.YPS);

    if all(isfinite(YPred))

        fprintf('[PASS] All ANN predictions are finite\n');
        passedTests = passedTests + 1;

    else

        fprintf('[FAIL] Invalid ANN prediction detected\n');
        failedTests = failedTests + 1;

    end

catch ME

    fprintf('[FAIL] %s\n',ME.message);
    failedTests = failedTests + 1;

end

%% ============================================================
% TEST 8 — PERFORMANCE
%% ============================================================

fprintf('\n[TEST 8] Checking ANN performance...\n');

totalTests = totalTests + 1;

try

    YTrue = double(YTest(:)');
    YPred = double(YPred(:)');

    errorValues = YPred - YTrue;

    MAE = mean(abs(errorValues));

    RMSE = sqrt(mean(errorValues.^2));

    SSres = sum((YTrue - YPred).^2);

    SStot = sum((YTrue - mean(YTrue)).^2);

    R2 = 1 - SSres/SStot;

    fprintf('       MAE  = %.4f kW\n',MAE);
    fprintf('       RMSE = %.4f kW\n',RMSE);
    fprintf('       R²   = %.6f\n',R2);

    if MAE <= 10 && ...
       RMSE <= 15 && ...
       R2 >= 0.99

        fprintf('[PASS] ANN performance within target\n');
        passedTests = passedTests + 1;

    else

        fprintf('[FAIL] ANN performance target not achieved\n');
        failedTests = failedTests + 1;

    end

catch ME

    fprintf('[FAIL] %s\n',ME.message);
    failedTests = failedTests + 1;

end

%% ============================================================
% TEST 9 — LOAD VALUE INTEGRITY
%% ============================================================

fprintf('\n[TEST 9] Checking load data integrity...\n');

totalTests = totalTests + 1;

try

    loadValues = double(data.activePower);

    invalidValues = sum(~isfinite(loadValues));

    negativeValues = sum(loadValues < 0);

    if invalidValues == 0 && ...
       negativeValues == 0

        fprintf('[PASS] Load data contains valid values\n');
        passedTests = passedTests + 1;

    else

        fprintf('[FAIL] Invalid load values detected\n');
        failedTests = failedTests + 1;

    end

catch ME

    fprintf('[FAIL] %s\n',ME.message);
    failedTests = failedTests + 1;

end

%% ============================================================
% TEST 10 — RESULTS FOLDER
%% ============================================================

fprintf('\n[TEST 10] Checking results folder...\n');

totalTests = totalTests + 1;

if exist(resultsFolder,'dir')

    fprintf('[PASS] Results folder available\n');
    passedTests = passedTests + 1;

else

    fprintf('[INFO] Results folder missing — creating it\n');

    try

        mkdir(resultsFolder);

        fprintf('[PASS] Results folder created\n');
        passedTests = passedTests + 1;

    catch ME

        fprintf('[FAIL] %s\n',ME.message);
        failedTests = failedTests + 1;

    end

end

%% ============================================================
% FINAL REPORT
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                  FINAL TEST REPORT\n');
fprintf('============================================================\n');

fprintf('Total Tests  : %d\n',totalTests);
fprintf('Passed       : %d\n',passedTests);
fprintf('Failed       : %d\n',failedTests);

fprintf('\n');

if failedTests == 0

    fprintf('============================================================\n');
    fprintf('          [PASS] SYSTEM VALIDATION SUCCESSFUL\n');
    fprintf('============================================================\n');

else

    fprintf('============================================================\n');
    fprintf('          [WARNING] SYSTEM NEEDS REVIEW\n');
    fprintf('============================================================\n');

end

fprintf('\n');

end