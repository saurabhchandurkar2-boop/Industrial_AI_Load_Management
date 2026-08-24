function analyze_ann_v4_performance
%% ============================================================
% ANN V4 PERFORMANCE ANALYSIS
% Industrial AI Load Management System
%
% IMPORTANT:
% This version evaluates ANN V4 using the ORIGINAL
% ann_dataset_v4.mat splits.
%
% It does NOT rebuild the 47 features from the CSV.
%
% Therefore the evaluation matches the actual ANN V4
% training / validation / testing data.
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('             ANN V4 PERFORMANCE ANALYSIS\n');
fprintf('============================================================\n\n');

%% ============================================================
% PROJECT PATHS
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

modelFile = fullfile( ...
    projectRoot, ...
    'models', ...
    'industrial_load_ann_v4.mat');

datasetFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v4.mat');

resultFolder = fullfile( ...
    projectRoot, ...
    'results', ...
    'ann_v4_performance');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

%% ============================================================
% FILE CHECK
%% ============================================================

fprintf('Checking files...\n');

if ~isfile(modelFile)

    error('ANN V4 model not found:\n%s',modelFile);

end

if ~isfile(datasetFile)

    error('ANN V4 dataset not found:\n%s',datasetFile);

end

fprintf('[PASS] ANN V4 model found\n');
fprintf('[PASS] ANN V4 dataset found\n');

%% ============================================================
% LOAD MODEL
%% ============================================================

fprintf('\nLoading ANN V4 model...\n');

modelData = load(modelFile);

if ~isfield(modelData,'net')
    error('Variable "net" not found in ANN V4 model.');
end

if ~isfield(modelData,'PS')
    error('Variable "PS" not found in ANN V4 model.');
end

if ~isfield(modelData,'YPS')
    error('Variable "YPS" not found in ANN V4 model.');
end

net = modelData.net;
PS = modelData.PS;
YPS = modelData.YPS;

fprintf('ANN V4 loaded successfully.\n');

%% ============================================================
% CHECK INPUT FEATURES
%% ============================================================

numFeatures = size(net.IW{1},2);

fprintf('ANN input features: %d\n',numFeatures);

if numFeatures ~= 47

    error( ...
        'Expected ANN V4 to use 47 features, but found %d.', ...
        numFeatures);

end

fprintf('[PASS] 47 ANN input features confirmed\n');

%% ============================================================
% LOAD ORIGINAL ANN DATASET
%% ============================================================

fprintf('\nLoading original ANN V4 dataset...\n');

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
            'Required variable "%s" not found in ann_dataset_v4.mat.', ...
            requiredVariables{i});

    end

end

XTrain = D.XTrain;
YTrain = D.YTrain;

XValidation = D.XValidation;
YValidation = D.YValidation;

XTest = D.XTest;
YTest = D.YTest;

%% ============================================================
% ORIENTATION CHECK
%% ============================================================

if size(XTrain,1) ~= 47 && size(XTrain,2) == 47
    XTrain = XTrain';
end

if size(XValidation,1) ~= 47 && size(XValidation,2) == 47
    XValidation = XValidation';
end

if size(XTest,1) ~= 47 && size(XTest,2) == 47
    XTest = XTest';
end

YTrain = YTrain(:);
YValidation = YValidation(:);
YTest = YTest(:);

%% ============================================================
% DATASET SIZE
%% ============================================================

trainCount = size(XTrain,2);
validationCount = size(XValidation,2);
testCount = size(XTest,2);

totalCount = ...
    trainCount + ...
    validationCount + ...
    testCount;

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 ANN V4 EVALUATION SPLIT\n');
fprintf('============================================================\n');

fprintf('Training    : %d records\n',trainCount);
fprintf('Validation  : %d records\n',validationCount);
fprintf('Testing     : %d records\n',testCount);
fprintf('Total       : %d records\n',totalCount);

%% ============================================================
% DIMENSION VALIDATION
%% ============================================================

if trainCount ~= numel(YTrain)

    error('Training input/target size mismatch.');

end

if validationCount ~= numel(YValidation)

    error('Validation input/target size mismatch.');

end

if testCount ~= numel(YTest)

    error('Testing input/target size mismatch.');

end

fprintf('\n[PASS] Training dimensions verified\n');
fprintf('[PASS] Validation dimensions verified\n');
fprintf('[PASS] Testing dimensions verified\n');

%% ============================================================
% FEATURE VALIDATION
%% ============================================================

if size(XTrain,1) ~= 47 || ...
   size(XValidation,1) ~= 47 || ...
   size(XTest,1) ~= 47

    error('One or more datasets do not contain 47 features.');

end

fprintf('[PASS] All datasets contain exactly 47 features\n');

%% ============================================================
% ANN PREDICTION FUNCTION
%% ============================================================

fprintf('\nApplying ANN V4 normalization...\n');

try

    XTrainNorm = mapminmax('apply',XTrain,PS);
    XValidationNorm = mapminmax('apply',XValidation,PS);
    XTestNorm = mapminmax('apply',XTest,PS);

catch ME

    error( ...
        'ANN normalization failed:\n%s', ...
        ME.message);

end

fprintf('[PASS] Training normalization\n');
fprintf('[PASS] Validation normalization\n');
fprintf('[PASS] Testing normalization\n');

%% ============================================================
% PREDICTIONS
%% ============================================================

fprintf('\nRunning ANN V4 prediction...\n');

trainPredictionNorm = net(XTrainNorm);

validationPredictionNorm = net(XValidationNorm);

testPredictionNorm = net(XTestNorm);

fprintf('[PASS] ANN prediction completed\n');

%% ============================================================
% REVERSE NORMALIZATION
%% ============================================================

trainPrediction = ...
    mapminmax('reverse', ...
    trainPredictionNorm, ...
    YPS);

validationPrediction = ...
    mapminmax('reverse', ...
    validationPredictionNorm, ...
    YPS);

testPrediction = ...
    mapminmax('reverse', ...
    testPredictionNorm, ...
    YPS);

trainPrediction = trainPrediction(:);
validationPrediction = validationPrediction(:);
testPrediction = testPrediction(:);

%% ============================================================
% METRIC FUNCTION
%% ============================================================

[trainMAE, ...
 trainRMSE, ...
 trainMAPE, ...
 trainR2] = calculateMetrics( ...
 YTrain, ...
 trainPrediction);

[valMAE, ...
 valRMSE, ...
 valMAPE, ...
 valR2] = calculateMetrics( ...
 YValidation, ...
 validationPrediction);

[testMAE, ...
 testRMSE, ...
 testMAPE, ...
 testR2] = calculateMetrics( ...
 YTest, ...
 testPrediction);

%% ============================================================
% DISPLAY PERFORMANCE
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 ANN V4 PERFORMANCE\n');
fprintf('============================================================\n\n');

fprintf('TRAINING\n');
fprintf('MAE  : %.4f kW\n',trainMAE);
fprintf('RMSE : %.4f kW\n',trainRMSE);
fprintf('MAPE : %.4f %%\n',trainMAPE);
fprintf('R^2  : %.4f\n',trainR2);

fprintf('\nVALIDATION\n');
fprintf('MAE  : %.4f kW\n',valMAE);
fprintf('RMSE : %.4f kW\n',valRMSE);
fprintf('MAPE : %.4f %%\n',valMAPE);
fprintf('R^2  : %.4f\n',valR2);

fprintf('\nTESTING\n');
fprintf('MAE  : %.4f kW\n',testMAE);
fprintf('RMSE : %.4f kW\n',testRMSE);
fprintf('MAPE : %.4f %%\n',testMAPE);
fprintf('R^2  : %.4f\n',testR2);

%% ============================================================
% PERFORMANCE SUMMARY TABLE
%% ============================================================

Dataset = { ...
    'Training'; ...
    'Validation'; ...
    'Testing'};

MAE = [ ...
    trainMAE; ...
    valMAE; ...
    testMAE];

RMSE = [ ...
    trainRMSE; ...
    valRMSE; ...
    testRMSE];

MAPE = [ ...
    trainMAPE; ...
    valMAPE; ...
    testMAPE];

R2 = [ ...
    trainR2; ...
    valR2; ...
    testR2];

Samples = [ ...
    trainCount; ...
    validationCount; ...
    testCount];

performanceTable = table( ...
    Dataset, ...
    Samples, ...
    MAE, ...
    RMSE, ...
    MAPE, ...
    R2);

%% ============================================================
% SAVE CSV
%% ============================================================

summaryFile = fullfile( ...
    resultFolder, ...
    'ann_v4_performance_summary.csv');

writetable( ...
    performanceTable, ...
    summaryFile);

fprintf('\n[PASS] Performance summary saved\n');

%% ============================================================
% SAVE MAT
%% ============================================================

results = struct();

results.Training.MAE = trainMAE;
results.Training.RMSE = trainRMSE;
results.Training.MAPE = trainMAPE;
results.Training.R2 = trainR2;
results.Training.Samples = trainCount;

results.Validation.MAE = valMAE;
results.Validation.RMSE = valRMSE;
results.Validation.MAPE = valMAPE;
results.Validation.R2 = valR2;
results.Validation.Samples = validationCount;

results.Testing.MAE = testMAE;
results.Testing.RMSE = testRMSE;
results.Testing.MAPE = testMAPE;
results.Testing.R2 = testR2;
results.Testing.Samples = testCount;

results.numFeatures = numFeatures;

matFile = fullfile( ...
    resultFolder, ...
    'ann_v4_performance_results.mat');

save( ...
    matFile, ...
    'results', ...
    'performanceTable');

%% ============================================================
% ACTUAL VS PREDICTED
%% ============================================================

fig1 = figure( ...
    'Name','ANN V4 Actual vs Predicted', ...
    'NumberTitle','off', ...
    'Color','w', ...
    'Position',[150 100 1000 600]);

plot(YTest,'LineWidth',1.2);

hold on;

plot(testPrediction,'LineWidth',1.2);

grid on;

xlabel('Testing Sample');

ylabel('Load (kW)');

title('ANN V4 - Testing Actual vs Predicted');

legend( ...
    'Actual', ...
    'Predicted', ...
    'Location','best');

hold off;

saveas( ...
    fig1, ...
    fullfile( ...
    resultFolder, ...
    'ann_v4_actual_vs_predicted.png'));

close(fig1);

%% ============================================================
% ERROR DISTRIBUTION
%% ============================================================

testErrors = testPrediction-YTest;

fig2 = figure( ...
    'Name','ANN V4 Error Distribution', ...
    'NumberTitle','off', ...
    'Color','w', ...
    'Position',[150 100 900 550]);

histogram(testErrors,30);

grid on;

xlabel('Prediction Error (kW)');

ylabel('Frequency');

title('ANN V4 Testing Error Distribution');

saveas( ...
    fig2, ...
    fullfile( ...
    resultFolder, ...
    'ann_v4_error_distribution.png'));

close(fig2);

%% ============================================================
% ERROR METRICS GRAPH
%% ============================================================

fig3 = figure( ...
    'Name','ANN V4 Error Metrics', ...
    'NumberTitle','off', ...
    'Color','w', ...
    'Position',[150 100 900 550]);

metricsMatrix = [ ...
    MAE, ...
    RMSE, ...
    MAPE];

bar(metricsMatrix);

grid on;

xlabel('Dataset');

ylabel('Metric Value');

title('ANN V4 Performance Metrics');

xticks(1:3);

xticklabels({ ...
    'Training', ...
    'Validation', ...
    'Testing'});

legend( ...
    'MAE', ...
    'RMSE', ...
    'MAPE', ...
    'Location','best');

saveas( ...
    fig3, ...
    fullfile( ...
    resultFolder, ...
    'ann_v4_error_metrics.png'));

close(fig3);

%% ============================================================
% R2 GRAPH
%% ============================================================

fig4 = figure( ...
    'Name','ANN V4 R2 Performance', ...
    'NumberTitle','off', ...
    'Color','w', ...
    'Position',[150 100 900 550]);

bar(R2);

grid on;

xlabel('Dataset');

ylabel('R^2');

title('ANN V4 R^2 Performance');

xticks(1:3);

xticklabels({ ...
    'Training', ...
    'Validation', ...
    'Testing'});

ylim([0 1]);

saveas( ...
    fig4, ...
    fullfile( ...
    resultFolder, ...
    'ann_v4_r2_performance.png'));

close(fig4);

%% ============================================================
% FINAL MESSAGE
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                  ANALYSIS FINISHED\n');
fprintf('============================================================\n');

fprintf('\nGenerated files:\n');
fprintf('1. ann_v4_performance_summary.csv\n');
fprintf('2. ann_v4_actual_vs_predicted.png\n');
fprintf('3. ann_v4_error_distribution.png\n');
fprintf('4. ann_v4_error_metrics.png\n');
fprintf('5. ann_v4_r2_performance.png\n');
fprintf('6. ann_v4_performance_results.mat\n');

fprintf('\nResults folder:\n');
fprintf('%s\n',resultFolder);

fprintf('\n============================================================\n');
fprintf('             ANN V4 PERFORMANCE MODULE FINISHED\n');
fprintf('============================================================\n\n');

%% ============================================================
% LOCAL METRIC FUNCTION
%% ============================================================

    function [mae,rmse,mape,r2] = calculateMetrics(actual,predicted)

        actual = actual(:);
        predicted = predicted(:);

        errorValues = predicted-actual;

        mae = mean(abs(errorValues));

        rmse = sqrt(mean(errorValues.^2));

        valid = abs(actual) > 0.001;

        if any(valid)

            mape = mean( ...
                abs(errorValues(valid)./actual(valid)))*100;

        else

            mape = NaN;

        end

        SSres = sum((actual-predicted).^2);

        SStot = sum((actual-mean(actual)).^2);

        if SStot > 0

            r2 = 1-(SSres/SStot);

        else

            r2 = NaN;

        end

    end

end