function verify_ann_v6_forecast
%% ============================================================
% VERIFY ANN V6 15-MINUTE FORECAST MODEL
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
%
% FIXED VERSION
%
% Purpose:
% - Verify ANN V6 forecast model
% - Verify 72 input features
% - Verify T -> T+15 minute target alignment
% - Apply SAME input normalization used during training
% - Reverse target normalization correctly
% - Recalculate performance
% - Check direct target leakage
% - Compare V4, V5 CLEAN and V6
%% ============================================================

clc;
close all;

fprintf('\n');
fprintf('============================================================\n');
fprintf('          ANN V6 15-MINUTE FORECAST VERIFICATION\n');
fprintf('============================================================\n\n');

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
    'results', ...
    'ann_v6_forecast_verification');

if ~exist(resultsFolder,'dir')
    mkdir(resultsFolder);
end

%% ============================================================
% FILE CHECK
%% ============================================================

fprintf('Checking ANN V6 forecast model...\n');

if ~isfile(modelFile)
    error('ANN V6 forecast model not found:\n%s',modelFile);
end

fprintf('[PASS] ANN V6 forecast model found\n');

fprintf('Checking ANN V6 forecast dataset...\n');

if ~isfile(datasetFile)
    error('ANN V6 forecast dataset not found:\n%s',datasetFile);
end

fprintf('[PASS] ANN V6 forecast dataset found\n');

fprintf('Checking raw industrial dataset...\n');

if ~isfile(rawDataFile)
    error('Raw industrial dataset not found:\n%s',rawDataFile);
end

fprintf('[PASS] Raw industrial dataset found\n');

%% ============================================================
% LOAD MODEL
%% ============================================================

fprintf('\nLoading ANN V6 forecast model...\n');

M = load(modelFile);

if ~isfield(M,'net')
    error('Variable "net" not found in ANN V6 model.');
end

fprintf('[PASS] net found\n');

if ~isfield(M,'PS')
    error(['Variable "PS" not found in ANN V6 model. ', ...
           'Input normalization cannot be reproduced.']);
end

fprintf('[PASS] PS found\n');

if ~isfield(M,'YPS')
    error(['Variable "YPS" not found in ANN V6 model. ', ...
           'Target denormalization cannot be reproduced.']);
end

fprintf('[PASS] YPS found\n');

net = M.net;

PS = M.PS;
YPS = M.YPS;

%% ============================================================
% MODEL INPUT CHECK
%% ============================================================

inputFeatures = net.inputs{1}.size;

fprintf('\n');
fprintf('ANN input features: %d\n',inputFeatures);

if inputFeatures ~= 72
    error( ...
        'ANN input feature count is %d. Expected 72.', ...
        inputFeatures);
end

fprintf('[PASS] ANN uses exactly 72 forecast features\n');

%% ============================================================
% LOAD FORECAST DATASET
%% ============================================================

fprintf('\nLoading ANN V6 forecast dataset...\n');

D = load(datasetFile);

requiredVariables = { ...
    'XTrain', ...
    'YTrain', ...
    'XValidation', ...
    'YValidation', ...
    'XTest', ...
    'YTest'};

for i = 1:numel(requiredVariables)

    if ~isfield(D,requiredVariables{i})

        error( ...
            'Required dataset variable "%s" not found.', ...
            requiredVariables{i});

    end

end

fprintf('[PASS] Required dataset variables found\n');

%% ============================================================
% DATASET INFORMATION
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 V6 FORECAST DATASET\n');
fprintf('============================================================\n');

nTrain = size(D.XTrain,2);
nValidation = size(D.XValidation,2);
nTest = size(D.XTest,2);

totalRecords = ...
    nTrain + nValidation + nTest;

fprintf('Input features : %d\n',size(D.XTrain,1));
fprintf('Training       : %d records\n',nTrain);
fprintf('Validation     : %d records\n',nValidation);
fprintf('Testing        : %d records\n',nTest);
fprintf('Total          : %d records\n',totalRecords);

if size(D.XTrain,1) ~= 72 || ...
   size(D.XValidation,1) ~= 72 || ...
   size(D.XTest,1) ~= 72

    error('One or more dataset splits do not contain exactly 72 features.');

end

fprintf('[PASS] Exactly 72 forecast features confirmed\n');

%% ============================================================
% DIMENSION CHECK
%% ============================================================

if numel(D.YTrain) ~= nTrain
    error('Training target dimension mismatch.');
end

if numel(D.YValidation) ~= nValidation
    error('Validation target dimension mismatch.');
end

if numel(D.YTest) ~= nTest
    error('Testing target dimension mismatch.');
end

fprintf('[PASS] Training dimensions verified\n');
fprintf('[PASS] Validation dimensions verified\n');
fprintf('[PASS] Testing dimensions verified\n');

%% ============================================================
% NUMERICAL VALIDITY
%% ============================================================

fprintf('\nChecking numerical validity...\n');

if any(~isfinite(D.XTrain(:)))
    error('NaN/Inf detected in XTrain.');
end

if any(~isfinite(D.XValidation(:)))
    error('NaN/Inf detected in XValidation.');
end

if any(~isfinite(D.XTest(:)))
    error('NaN/Inf detected in XTest.');
end

if any(~isfinite(D.YTrain(:)))
    error('NaN/Inf detected in YTrain.');
end

if any(~isfinite(D.YValidation(:)))
    error('NaN/Inf detected in YValidation.');
end

if any(~isfinite(D.YTest(:)))
    error('NaN/Inf detected in YTest.');
end

fprintf('[PASS] No NaN/Inf values detected\n');

%% ============================================================
% TARGET ALIGNMENT CHECK
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('              FORECAST TARGET ALIGNMENT\n');
fprintf('============================================================\n');

if ~isfield(D,'timeTrain') || ...
   ~isfield(D,'timeValidation') || ...
   ~isfield(D,'timeTest')

    warning('Time variables not found in forecast dataset.');

else

    timeTrain = D.timeTrain;
    timeValidation = D.timeValidation;
    timeTest = D.timeTest;

    fprintf('Training first time : %s\n', ...
        datestr(timeTrain(1)));

    fprintf('Training last time  : %s\n', ...
        datestr(timeTrain(end)));

    fprintf('Validation first   : %s\n', ...
        datestr(timeValidation(1)));

    fprintf('Testing first time  : %s\n', ...
        datestr(timeTest(1)));

    fprintf('[PASS] Forecast time variables found\n');

end

%% ============================================================
% RAW DATA LOAD
%% ============================================================

fprintf('\nLoading raw industrial dataset for alignment check...\n');

rawData = readtable(rawDataFile);

rawData = sortrows(rawData,'time');

fprintf('[PASS] Raw dataset loaded\n');

%% ============================================================
% SAMPLING INTERVAL
%% ============================================================

timeRaw = rawData.time;

timeDifference = minutes(diff(timeRaw));

expectedInterval = 15;

badIntervals = ...
    sum(timeDifference ~= expectedInterval);

if badIntervals ~= 0

    error( ...
        'Raw dataset contains %d invalid sampling intervals.', ...
        badIntervals);

end

fprintf('[PASS] Raw dataset sampling interval = 15 minutes\n');

%% ============================================================
% FORECAST ALIGNMENT
%
% For every input time T:
%
% Target = activePower(T + 15 minutes)
%% ============================================================

fprintf('\nChecking T -> T+15 minute target alignment...\n');

activePower = rawData.activePower;

expectedTargets = activePower(2:end);

actualTargetCount = ...
    nTrain + nValidation + nTest;

if actualTargetCount ~= numel(expectedTargets)

    error( ...
        ['Forecast dataset record count does not match ', ...
         'the expected T+15 target count.']);

end

fprintf('[PASS] Forecast target count verified\n');

%% ============================================================
% TARGET RECONSTRUCTION CHECK
%% ============================================================

YCombined = [ ...
    D.YTrain(:); ...
    D.YValidation(:); ...
    D.YTest(:)];

%% ------------------------------------------------------------
% IMPORTANT:
% Dataset targets may already be normalized.
% We therefore compare them to raw targets only after
% checking their scale.
%% ------------------------------------------------------------

if max(abs(YCombined)) < 5

    fprintf('[INFO] Dataset targets appear normalized.\n');
    fprintf('[INFO] Reversing target normalization for alignment check...\n');

    YCombinedOriginal = ...
        mapminmax('reverse',YCombined',YPS)';

else

    fprintf('[INFO] Dataset targets appear to be in original kW units.\n');

    YCombinedOriginal = YCombined;

end

targetDifference = ...
    abs(YCombinedOriginal - expectedTargets);

maxTargetDifference = ...
    max(targetDifference);

fprintf('Maximum target alignment error: %.12f kW\n', ...
    maxTargetDifference);

if maxTargetDifference > 1e-6

    error( ...
        ['Target alignment failed. Maximum error = ', ...
         '%.12f kW'], ...
        maxTargetDifference);

end

fprintf('[PASS] Every target is exactly T+15 minutes\n');

%% ============================================================
% DIRECT TARGET LEAKAGE CHECK
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('               DIRECT TARGET LEAKAGE CHECK\n');
fprintf('============================================================\n');

XCombined = [ ...
    D.XTrain, ...
    D.XValidation, ...
    D.XTest];

if size(XCombined,2) ~= numel(expectedTargets)

    error('Combined feature count does not match target count.');

end

%% ============================================================
% FEATURE-TARGET CORRELATION
% ============================================================

fprintf('\nChecking feature relationship with future target...\n');

futureCorrelation = zeros(72,1);

for i = 1:72

    featureVector = XCombined(i,:)';

    futureCorrelation(i) = ...
        corr(featureVector,expectedTargets);

end

[maxCorrelation,maxCorrelationIndex] = ...
    max(abs(futureCorrelation));

fprintf('Highest absolute correlation: %.9f\n', ...
    maxCorrelation);

fprintf('Feature number: %d\n', ...
    maxCorrelationIndex);

%% ============================================================
% DIRECT TARGET MATCH CHECK
%% ============================================================

directMatches = zeros(72,1);

for i = 1:72

    featureVector = XCombined(i,:)';

    difference = ...
        abs(featureVector - expectedTargets);

    directMatches(i) = ...
        max(difference);

end

exactMatchFeatures = ...
    find(directMatches < 1e-10);

fprintf('Direct target matches: %d\n', ...
    numel(exactMatchFeatures));

if isempty(exactMatchFeatures)

    fprintf('[PASS] No feature directly equals future target\n');

else

    fprintf('[WARNING] Direct target match detected:\n');

    fprintf('%d ',exactMatchFeatures);

    fprintf('\n');

end

%% ============================================================
% FUTURE TARGET LEAKAGE CHECK
%% ============================================================

fprintf('\nChecking future activePower exposure...\n');

futureLeakageFound = false;

for i = 1:72

    featureVector = XCombined(i,:)';

    correlationValue = ...
        corr(featureVector,expectedTargets);

    if abs(correlationValue) > 0.999999999

        fprintf( ...
            'Feature %d has extremely high target correlation: %.12f\n', ...
            i,correlationValue);

        futureLeakageFound = true;

    end

end

if ~futureLeakageFound

    fprintf('[PASS] No near-perfect future-target feature detected\n');

else

    fprintf('[INFO] Extremely high correlation requires review.\n');

end

%% ============================================================
% =============================================================
% CRITICAL FIX:
% APPLY INPUT NORMALIZATION BEFORE ANN PREDICTION
% =============================================================
% =============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('             APPLYING SAVED INPUT NORMALIZATION\n');
fprintf('============================================================\n');

fprintf('Normalizing training inputs...\n');

XTrainNorm = ...
    mapminmax('apply',D.XTrain,PS);

fprintf('[PASS] Training input normalization applied\n');

fprintf('Normalizing validation inputs...\n');

XValidationNorm = ...
    mapminmax('apply',D.XValidation,PS);

fprintf('[PASS] Validation input normalization applied\n');

fprintf('Normalizing testing inputs...\n');

XTestNorm = ...
    mapminmax('apply',D.XTest,PS);

fprintf('[PASS] Testing input normalization applied\n');

%% ============================================================
% RUN PREDICTIONS
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('             RUNNING V6 FORECAST VERIFICATION\n');
fprintf('============================================================\n');

fprintf('\nRunning training prediction...\n');

YTrainPredNorm = ...
    net(XTrainNorm);

fprintf('[PASS] Training prediction completed\n');

fprintf('Running validation prediction...\n');

YValidationPredNorm = ...
    net(XValidationNorm);

fprintf('[PASS] Validation prediction completed\n');

fprintf('Running testing prediction...\n');

YTestPredNorm = ...
    net(XTestNorm);

fprintf('[PASS] Testing prediction completed\n');

%% ============================================================
% DENORMALIZE PREDICTIONS
%% ============================================================

fprintf('\nDenormalizing ANN predictions...\n');

YTrainPredOriginal = ...
    mapminmax('reverse',YTrainPredNorm,YPS);

YValidationPredOriginal = ...
    mapminmax('reverse',YValidationPredNorm,YPS);

YTestPredOriginal = ...
    mapminmax('reverse',YTestPredNorm,YPS);

fprintf('[PASS] Prediction denormalization completed\n');

%% ============================================================
% CONVERT DATASET TARGETS TO ORIGINAL UNITS
%% ============================================================

if max(abs(D.YTrain)) < 5

    YTrainActualOriginal = ...
        mapminmax('reverse',D.YTrain,YPS);

else

    YTrainActualOriginal = ...
        D.YTrain;

end

if max(abs(D.YValidation)) < 5

    YValidationActualOriginal = ...
        mapminmax('reverse',D.YValidation,YPS);

else

    YValidationActualOriginal = ...
        D.YValidation;

end

if max(abs(D.YTest)) < 5

    YTestActualOriginal = ...
        mapminmax('reverse',D.YTest,YPS);

else

    YTestActualOriginal = ...
        D.YTest;

end

%% ============================================================
% PERFORMANCE
%% ============================================================

trainMetrics = calculateMetrics( ...
    YTrainActualOriginal, ...
    YTrainPredOriginal);

validationMetrics = calculateMetrics( ...
    YValidationActualOriginal, ...
    YValidationPredOriginal);

testMetrics = calculateMetrics( ...
    YTestActualOriginal, ...
    YTestPredOriginal);

%% ============================================================
% DISPLAY PERFORMANCE
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('              V6 VERIFIED PERFORMANCE\n');
fprintf('============================================================\n');

fprintf('\nTRAINING\n');

fprintf('MAE  : %.4f kW\n',trainMetrics.MAE);
fprintf('RMSE : %.4f kW\n',trainMetrics.RMSE);
fprintf('MAPE : %.4f %%\n',trainMetrics.MAPE);
fprintf('R^2  : %.4f\n',trainMetrics.R2);

fprintf('\nVALIDATION\n');

fprintf('MAE  : %.4f kW\n',validationMetrics.MAE);
fprintf('RMSE : %.4f kW\n',validationMetrics.RMSE);
fprintf('MAPE : %.4f %%\n',validationMetrics.MAPE);
fprintf('R^2  : %.4f\n',validationMetrics.R2);

fprintf('\nTESTING\n');

fprintf('MAE  : %.4f kW\n',testMetrics.MAE);
fprintf('RMSE : %.4f kW\n',testMetrics.RMSE);
fprintf('MAPE : %.4f %%\n',testMetrics.MAPE);
fprintf('R^2  : %.4f\n',testMetrics.R2);

%% ============================================================
% MODEL COMPARISON
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 MODEL COMPARISON\n');
fprintf('============================================================\n');

%% V4 verified test metrics

V4_MAE = 7.7514;
V4_RMSE = 10.6844;
V4_MAPE = 4.3719;
V4_R2 = 0.9963;

%% V5 CLEAN verified test metrics

V5_MAE = 0.9650;
V5_RMSE = 1.2729;
V5_MAPE = 0.6163;
V5_R2 = 0.9999;

fprintf('\n');
fprintf('                         V4          V5 CLEAN       V6 FORECAST\n');

fprintf('MAE              %.4f      %.4f         %.4f kW\n', ...
    V4_MAE,V5_MAE,testMetrics.MAE);

fprintf('RMSE             %.4f      %.4f         %.4f kW\n', ...
    V4_RMSE,V5_RMSE,testMetrics.RMSE);

fprintf('MAPE             %.4f      %.4f         %.4f %%\n', ...
    V4_MAPE,V5_MAPE,testMetrics.MAPE);

fprintf('R^2              %.4f      %.4f         %.4f\n', ...
    V4_R2,V5_R2,testMetrics.R2);

%% ============================================================
% V6 VS V4
%% ============================================================

maeChangeV4 = ...
    ((V4_MAE-testMetrics.MAE)/V4_MAE)*100;

rmseChangeV4 = ...
    ((V4_RMSE-testMetrics.RMSE)/V4_RMSE)*100;

mapeChangeV4 = ...
    ((V4_MAPE-testMetrics.MAPE)/V4_MAPE)*100;

r2ChangeV4 = ...
    ((testMetrics.R2-V4_R2)/V4_R2)*100;

%% ============================================================
% V6 VS V5
%% ============================================================

maeChangeV5 = ...
    ((V5_MAE-testMetrics.MAE)/V5_MAE)*100;

rmseChangeV5 = ...
    ((V5_RMSE-testMetrics.RMSE)/V5_RMSE)*100;

mapeChangeV5 = ...
    ((V5_MAPE-testMetrics.MAPE)/V5_MAPE)*100;

r2ChangeV5 = ...
    ((testMetrics.R2-V5_R2)/V5_R2)*100;

fprintf('\n');
fprintf('V6 vs V4:\n');

fprintf('MAE change  : %.2f %%\n',maeChangeV4);
fprintf('RMSE change : %.2f %%\n',rmseChangeV4);
fprintf('MAPE change : %.2f %%\n',mapeChangeV4);
fprintf('R^2 change  : %.2f %%\n',r2ChangeV4);

fprintf('\n');
fprintf('V6 vs V5 CLEAN:\n');

fprintf('MAE change  : %.2f %%\n',maeChangeV5);
fprintf('RMSE change : %.2f %%\n',rmseChangeV5);
fprintf('MAPE change : %.2f %%\n',mapeChangeV5);
fprintf('R^2 change  : %.2f %%\n',r2ChangeV5);

%% ============================================================
% SAVE SUMMARY
%% ============================================================

summaryFile = fullfile( ...
    resultsFolder, ...
    'ann_v6_forecast_verification_summary.csv');

summaryTable = table( ...
    ["Training";"Validation";"Testing"], ...
    [trainMetrics.MAE; ...
     validationMetrics.MAE; ...
     testMetrics.MAE], ...
    [trainMetrics.RMSE; ...
     validationMetrics.RMSE; ...
     testMetrics.RMSE], ...
    [trainMetrics.MAPE; ...
     validationMetrics.MAPE; ...
     testMetrics.MAPE], ...
    [trainMetrics.R2; ...
     validationMetrics.R2; ...
     testMetrics.R2], ...
    'VariableNames', ...
    {'Dataset','MAE_kW','RMSE_kW','MAPE_percent','R2'});

writetable(summaryTable,summaryFile);

fprintf('\n[PASS] Verification summary saved\n');

%% ============================================================
% SAVE DETAILED RESULTS
%% ============================================================

resultsFile = fullfile( ...
    resultsFolder, ...
    'ann_v6_forecast_verification_results.mat');

save( ...
    resultsFile, ...
    'trainMetrics', ...
    'validationMetrics', ...
    'testMetrics', ...
    'YTrainPredOriginal', ...
    'YValidationPredOriginal', ...
    'YTestPredOriginal', ...
    'YTrainActualOriginal', ...
    'YValidationActualOriginal', ...
    'YTestActualOriginal', ...
    'directMatches', ...
    'futureCorrelation', ...
    'maxTargetDifference', ...
    'maeChangeV4', ...
    'rmseChangeV4', ...
    'mapeChangeV4', ...
    'r2ChangeV4', ...
    'maeChangeV5', ...
    'rmseChangeV5', ...
    'mapeChangeV5', ...
    'r2ChangeV5', ...
    '-v7.3');

fprintf('[PASS] Detailed verification results saved\n');

%% ============================================================
% TEST ACTUAL VS PREDICTED GRAPH
%% ============================================================

fprintf('\nGenerating verification graph...\n');

figure('Visible','off');

plot(YTestActualOriginal,'LineWidth',1);
hold on;

plot(YTestPredOriginal,'LineWidth',1);

grid on;

xlabel('Test Sample');
ylabel('Active Power (kW)');

title('ANN V6 15-Minute Forecast - Actual vs Predicted');

legend( ...
    'Actual T+15 Load', ...
    'Predicted T+15 Load', ...
    'Location','best');

graphFile = fullfile( ...
    resultsFolder, ...
    'ann_v6_forecast_verification_actual_vs_predicted.png');

saveas(gcf,graphFile);

close(gcf);

fprintf('[PASS] Verification graph saved\n');

%% ============================================================
% FINAL ASSESSMENT
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('       ANN V6 FORECAST VERIFICATION FINISHED\n');
fprintf('============================================================\n');

fprintf('\nTest performance:\n');

fprintf('MAE  : %.4f kW\n',testMetrics.MAE);
fprintf('RMSE : %.4f kW\n',testMetrics.RMSE);
fprintf('MAPE : %.4f %%\n',testMetrics.MAPE);
fprintf('R^2  : %.4f\n',testMetrics.R2);

fprintf('\nForecast horizon: 15 minutes\n');

fprintf('\nGenerated files:\n');

fprintf('1. ann_v6_forecast_verification_summary.csv\n');
fprintf('2. ann_v6_forecast_verification_results.mat\n');
fprintf('3. ann_v6_forecast_verification_actual_vs_predicted.png\n');

fprintf('\nResults folder:\n');
fprintf('%s\n',resultsFolder);

fprintf('\n============================================================\n');
fprintf('             V6 FORECAST VERIFICATION COMPLETE\n');
fprintf('============================================================\n\n');

end


%% ============================================================
% METRICS FUNCTION
%% ============================================================

function metrics = calculateMetrics(actual,predicted)

actual = actual(:);
predicted = predicted(:);

errorValue = predicted-actual;

metrics.MAE = ...
    mean(abs(errorValue));

metrics.RMSE = ...
    sqrt(mean(errorValue.^2));

safeActual = actual;

safeActual(abs(safeActual) < 1e-6) = 1e-6;

metrics.MAPE = ...
    mean(abs(errorValue)./abs(safeActual))*100;

SSres = ...
    sum((actual-predicted).^2);

SStot = ...
    sum((actual-mean(actual)).^2);

metrics.R2 = ...
    1-(SSres/SStot);

end