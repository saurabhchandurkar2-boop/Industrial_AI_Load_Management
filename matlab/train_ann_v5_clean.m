function train_ann_v5_clean
%% ============================================================
% TRAIN ANN V5 CLEAN MODEL
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
%
% Purpose:
% - Train ANN using leakage-free clean V5 dataset
% - Preserve chronological train/validation/test split
% - Use exactly 72 features
% - Do NOT modify ANN V4 or original ANN V5
% - Save separate V5 CLEAN model
%% ============================================================

clc;
close all;

fprintf('\n');
fprintf('============================================================\n');
fprintf('             ANN V5 CLEAN MODEL TRAINING\n');
fprintf('============================================================\n\n');

%% ============================================================
% PROJECT PATHS
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

dataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v5_clean.mat');

modelFolder = fullfile( ...
    projectRoot, ...
    'models');

modelFile = fullfile( ...
    modelFolder, ...
    'industrial_load_ann_v5_clean.mat');

resultsFolder = fullfile( ...
    projectRoot, ...
    'results', ...
    'ann_v5_clean_training');

if ~exist(modelFolder,'dir')
    mkdir(modelFolder);
end

if ~exist(resultsFolder,'dir')
    mkdir(resultsFolder);
end

%% ============================================================
% LOAD CLEAN V5 DATASET
%% ============================================================

fprintf('Loading clean ANN V5 dataset...\n');

if ~isfile(dataFile)

    error( ...
        'Clean V5 dataset not found:\n%s', ...
        dataFile);

end

D = load(dataFile);

fprintf('[PASS] Clean V5 dataset loaded\n');

%% ============================================================
% CHECK REQUIRED VARIABLES
%% ============================================================

requiredVariables = { ...
    'XTrain', ...
    'YTrain', ...
    'XValidation', ...
    'YValidation', ...
    'XTest', ...
    'YTest', ...
    'featureTable', ...
    'featureCount'};

for i = 1:numel(requiredVariables)

    if ~isfield(D,requiredVariables{i})

        error( ...
            'Required variable "%s" is missing from dataset.', ...
            requiredVariables{i});

    end

end

fprintf('[PASS] Required dataset variables found\n');

%% ============================================================
% EXTRACT DATA
%% ============================================================

XTrainRaw = double(D.XTrain);
YTrainRaw = double(D.YTrain);

XValidationRaw = double(D.XValidation);
YValidationRaw = double(D.YValidation);

XTestRaw = double(D.XTest);
YTestRaw = double(D.YTest);

featureCount = D.featureCount;

%% ============================================================
% DATASET INFORMATION
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                  CLEAN V5 DATASET\n');
fprintf('============================================================\n');

fprintf('Input features : %d\n',featureCount);

fprintf('Training       : %d records\n',size(XTrainRaw,2));

fprintf('Validation     : %d records\n',size(XValidationRaw,2));

fprintf('Testing        : %d records\n',size(XTestRaw,2));

totalRecords = ...
    size(XTrainRaw,2) + ...
    size(XValidationRaw,2) + ...
    size(XTestRaw,2);

fprintf('Total          : %d records\n',totalRecords);

%% ============================================================
% FEATURE COUNT CHECK
%% ============================================================

if featureCount ~= 72

    error( ...
        'Expected exactly 72 V5 features, found %d.', ...
        featureCount);

end

if size(XTrainRaw,1) ~= 72
    error('Training data does not contain 72 features.');
end

if size(XValidationRaw,1) ~= 72
    error('Validation data does not contain 72 features.');
end

if size(XTestRaw,1) ~= 72
    error('Testing data does not contain 72 features.');
end

fprintf('[PASS] Exactly 72 clean V5 features confirmed\n');

%% ============================================================
% NUMERICAL VALIDATION
%% ============================================================

if any(~isfinite(XTrainRaw(:)))
    error('Invalid values detected in XTrain.');
end

if any(~isfinite(XValidationRaw(:)))
    error('Invalid values detected in XValidation.');
end

if any(~isfinite(XTestRaw(:)))
    error('Invalid values detected in XTest.');
end

if any(~isfinite(YTrainRaw(:)))
    error('Invalid values detected in YTrain.');
end

if any(~isfinite(YValidationRaw(:)))
    error('Invalid values detected in YValidation.');
end

if any(~isfinite(YTestRaw(:)))
    error('Invalid values detected in YTest.');
end

fprintf('[PASS] No NaN/Inf values detected\n');

%% ============================================================
% COMBINE DATA
%
% Required by MATLAB ANN training.
%
% The divideind method below ensures that the original
% chronological split remains unchanged.
%% ============================================================

XAll = [ ...
    XTrainRaw, ...
    XValidationRaw, ...
    XTestRaw];

YAll = [ ...
    YTrainRaw, ...
    YValidationRaw, ...
    YTestRaw];

trainCount = size(XTrainRaw,2);

validationCount = size(XValidationRaw,2);

testCount = size(XTestRaw,2);

validationStart = trainCount + 1;

validationEnd = ...
    trainCount + validationCount;

testStart = validationEnd + 1;

testEnd = ...
    trainCount + ...
    validationCount + ...
    testCount;

trainIndices = ...
    1:trainCount;

validationIndices = ...
    validationStart:validationEnd;

testIndices = ...
    testStart:testEnd;

%% ============================================================
% NORMALIZATION
%
% IMPORTANT:
% Input normalization parameters are learned from the training
% data only.
%
% This prevents information from validation/testing datasets
% from influencing normalization.
%% ============================================================

fprintf('\n');
fprintf('Applying input normalization...\n');

[XTrainNorm, PS] = ...
    mapminmax(XTrainRaw);

XValidationNorm = ...
    mapminmax('apply', ...
    XValidationRaw, ...
    PS);

XTestNorm = ...
    mapminmax('apply', ...
    XTestRaw, ...
    PS);

%% ============================================================
% TARGET NORMALIZATION
%
% Target normalization is also learned only from training data.
%% ============================================================

[YTrainNorm, YPS] = ...
    mapminmax(YTrainRaw);

YValidationNorm = ...
    mapminmax('apply', ...
    YValidationRaw, ...
    YPS);

YTestNorm = ...
    mapminmax('apply', ...
    YTestRaw, ...
    YPS);

fprintf('[PASS] Input normalization completed\n');
fprintf('[PASS] Target normalization completed\n');

%% ============================================================
% COMBINE NORMALIZED DATA
%% ============================================================

XNorm = [ ...
    XTrainNorm, ...
    XValidationNorm, ...
    XTestNorm];

YNorm = [ ...
    YTrainNorm, ...
    YValidationNorm, ...
    YTestNorm];

%% ============================================================
% CREATE ANN V5 CLEAN ARCHITECTURE
%% ============================================================

fprintf('\n');
fprintf('Creating ANN V5 CLEAN architecture...\n');

% Two hidden layers provide a stronger model while keeping
% computational requirements reasonable.

hiddenLayerSize = [32 16];

net = fitnet( ...
    hiddenLayerSize, ...
    'trainscg');

%% ============================================================
% NETWORK CONFIGURATION
%% ============================================================

% Hidden-layer activation
net.layers{1}.transferFcn = 'tansig';
net.layers{2}.transferFcn = 'tansig';

% Output layer
net.layers{end}.transferFcn = 'purelin';

% Performance function
net.performFcn = 'mse';

%% ============================================================
% DATA DIVISION
%
% IMPORTANT:
% divideind explicitly preserves our chronological split.
%% ============================================================

net.divideFcn = 'divideind';

net.divideParam.trainInd = ...
    trainIndices;

net.divideParam.valInd = ...
    validationIndices;

net.divideParam.testInd = ...
    testIndices;

%% ============================================================
% TRAINING PARAMETERS
%% ============================================================

net.trainParam.epochs = 1000;

net.trainParam.max_fail = 25;

net.trainParam.min_grad = 1e-7;

net.trainParam.showWindow = true;

net.trainParam.showCommandLine = true;

% Display progress every 25 epochs
net.trainParam.show = 25;

%% ============================================================
% INITIALIZE NETWORK
%% ============================================================

net = configure( ...
    net, ...
    XNorm, ...
    YNorm);

fprintf('[PASS] ANN architecture configured\n');

fprintf('\n');
fprintf('Architecture:\n');
fprintf('Input features : 72\n');
fprintf('Hidden layer 1 : 32 neurons\n');
fprintf('Hidden layer 2 : 16 neurons\n');
fprintf('Output         : 1 neuron\n');
fprintf('Training       : TRAINSCG\n');
fprintf('Maximum epochs : 1000\n');

%% ============================================================
% START TRAINING
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('             STARTING ANN V5 CLEAN TRAINING\n');
fprintf('============================================================\n');

trainingStart = tic;

[net,tr] = train( ...
    net, ...
    XNorm, ...
    YNorm);

trainingTime = toc(trainingStart);

fprintf('\n');
fprintf('Training completed.\n');
fprintf('Training time: %.2f seconds\n',trainingTime);

%% ============================================================
% GENERATE PREDICTIONS
%% ============================================================

fprintf('\n');
fprintf('Generating predictions...\n');

YTrainPredNorm = ...
    net(XTrainNorm);

YValidationPredNorm = ...
    net(XValidationNorm);

YTestPredNorm = ...
    net(XTestNorm);

%% ============================================================
% DENORMALIZE PREDICTIONS
%% ============================================================

YTrainPred = ...
    mapminmax('reverse', ...
    YTrainPredNorm, ...
    YPS);

YValidationPred = ...
    mapminmax('reverse', ...
    YValidationPredNorm, ...
    YPS);

YTestPred = ...
    mapminmax('reverse', ...
    YTestPredNorm, ...
    YPS);

%% ============================================================
% CALCULATE PERFORMANCE
%% ============================================================

trainMetrics = calculateMetrics( ...
    YTrainRaw, ...
    YTrainPred);

validationMetrics = calculateMetrics( ...
    YValidationRaw, ...
    YValidationPred);

testMetrics = calculateMetrics( ...
    YTestRaw, ...
    YTestPred);

%% ============================================================
% DISPLAY PERFORMANCE
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 ANN V5 CLEAN PERFORMANCE\n');
fprintf('============================================================\n');

fprintf('\n');

fprintf('TRAINING\n');
fprintf('MAE  : %.4f kW\n',trainMetrics.MAE);
fprintf('RMSE : %.4f kW\n',trainMetrics.RMSE);
fprintf('MAPE : %.4f %%\n',trainMetrics.MAPE);
fprintf('R^2  : %.4f\n',trainMetrics.R2);

fprintf('\n');

fprintf('VALIDATION\n');
fprintf('MAE  : %.4f kW\n',validationMetrics.MAE);
fprintf('RMSE : %.4f kW\n',validationMetrics.RMSE);
fprintf('MAPE : %.4f %%\n',validationMetrics.MAPE);
fprintf('R^2  : %.4f\n',validationMetrics.R2);

fprintf('\n');

fprintf('TESTING\n');
fprintf('MAE  : %.4f kW\n',testMetrics.MAE);
fprintf('RMSE : %.4f kW\n',testMetrics.RMSE);
fprintf('MAPE : %.4f %%\n',testMetrics.MAPE);
fprintf('R^2  : %.4f\n',testMetrics.R2);

%% ============================================================
% SAVE PERFORMANCE SUMMARY
%% ============================================================

summaryFile = fullfile( ...
    resultsFolder, ...
    'ann_v5_clean_training_summary.csv');

Model = { ...
    'ANN V5 Clean'
    'ANN V5 Clean'
    'ANN V5 Clean'};

Dataset = { ...
    'Training'
    'Validation'
    'Testing'};

MAE = [ ...
    trainMetrics.MAE
    validationMetrics.MAE
    testMetrics.MAE];

RMSE = [ ...
    trainMetrics.RMSE
    validationMetrics.RMSE
    testMetrics.RMSE];

MAPE = [ ...
    trainMetrics.MAPE
    validationMetrics.MAPE
    testMetrics.MAPE];

R2 = [ ...
    trainMetrics.R2
    validationMetrics.R2
    testMetrics.R2];

performanceTable = table( ...
    Model, ...
    Dataset, ...
    MAE, ...
    RMSE, ...
    MAPE, ...
    R2);

writetable( ...
    performanceTable, ...
    summaryFile);

fprintf('\n[PASS] Performance summary saved\n');

%% ============================================================
% SAVE TEST PREDICTIONS
%% ============================================================

predictionFile = fullfile( ...
    resultsFolder, ...
    'ann_v5_clean_test_predictions.csv');

testActual = YTestRaw(:);

testPredicted = YTestPred(:);

testError = ...
    testActual-testPredicted;

predictionTable = table( ...
    testActual, ...
    testPredicted, ...
    testError, ...
    'VariableNames', ...
    {'ActualLoad_kW', ...
     'PredictedLoad_kW', ...
     'Error_kW'});

writetable( ...
    predictionTable, ...
    predictionFile);

fprintf('[PASS] Test predictions saved\n');

%% ============================================================
% GRAPH 1
% ACTUAL VS PREDICTED
%% ============================================================

fprintf('\nGenerating performance graphs...\n');

figure( ...
    'Name','ANN V5 Clean - Actual vs Predicted', ...
    'NumberTitle','off');

plot( ...
    YTestRaw, ...
    'LineWidth',1.0);

hold on;

plot( ...
    YTestPred, ...
    'LineWidth',1.0);

grid on;

xlabel('Testing Sample');

ylabel('Load (kW)');

title( ...
    'ANN V5 Clean - Actual vs Predicted Load');

legend( ...
    'Actual', ...
    'Predicted', ...
    'Location','best');

actualPredictedFile = fullfile( ...
    resultsFolder, ...
    'ann_v5_clean_actual_vs_predicted.png');

exportgraphics( ...
    gcf, ...
    actualPredictedFile, ...
    'Resolution',150);

close(gcf);

%% ============================================================
% GRAPH 2
% ERROR DISTRIBUTION
%% ============================================================

figure( ...
    'Name','ANN V5 Clean - Error Distribution', ...
    'NumberTitle','off');

histogram(testError,40);

grid on;

xlabel('Prediction Error (kW)');

ylabel('Number of Samples');

title( ...
    'ANN V5 Clean - Testing Error Distribution');

errorDistributionFile = fullfile( ...
    resultsFolder, ...
    'ann_v5_clean_error_distribution.png');

exportgraphics( ...
    gcf, ...
    errorDistributionFile, ...
    'Resolution',150);

close(gcf);

%% ============================================================
% GRAPH 3
% ERROR METRICS
%% ============================================================

figure( ...
    'Name','ANN V5 Clean - Error Metrics', ...
    'NumberTitle','off');

metricValues = [ ...
    trainMetrics.MAE, ...
    validationMetrics.MAE, ...
    testMetrics.MAE; ...
    trainMetrics.RMSE, ...
    validationMetrics.RMSE, ...
    testMetrics.RMSE];

bar(metricValues');

grid on;

xlabel('Dataset');

ylabel('Error (kW)');

title( ...
    'ANN V5 Clean - MAE and RMSE');

xticklabels({ ...
    'Training', ...
    'Validation', ...
    'Testing'});

legend( ...
    'MAE', ...
    'RMSE', ...
    'Location','best');

errorMetricsFile = fullfile( ...
    resultsFolder, ...
    'ann_v5_clean_error_metrics.png');

exportgraphics( ...
    gcf, ...
    errorMetricsFile, ...
    'Resolution',150);

close(gcf);

%% ============================================================
% GRAPH 4
% R2 PERFORMANCE
%% ============================================================

figure( ...
    'Name','ANN V5 Clean - R2 Performance', ...
    'NumberTitle','off');

r2Values = [ ...
    trainMetrics.R2, ...
    validationMetrics.R2, ...
    testMetrics.R2];

bar(r2Values);

grid on;

ylim([0 1.05]);

xlabel('Dataset');

ylabel('R^2');

title( ...
    'ANN V5 Clean - R^2 Performance');

xticklabels({ ...
    'Training', ...
    'Validation', ...
    'Testing'});

r2File = fullfile( ...
    resultsFolder, ...
    'ann_v5_clean_r2_performance.png');

exportgraphics( ...
    gcf, ...
    r2File, ...
    'Resolution',150);

close(gcf);

%% ============================================================
% SAVE TRAINING RESULTS
%% ============================================================

trainingResultsFile = fullfile( ...
    resultsFolder, ...
    'ann_v5_clean_training_results.mat');

save( ...
    trainingResultsFile, ...
    'net', ...
    'tr', ...
    'PS', ...
    'YPS', ...
    'featureCount', ...
    'trainMetrics', ...
    'validationMetrics', ...
    'testMetrics', ...
    'YTrainRaw', ...
    'YTrainPred', ...
    'YValidationRaw', ...
    'YValidationPred', ...
    'YTestRaw', ...
    'YTestPred', ...
    'trainingTime', ...
    '-v7.3');

fprintf('[PASS] Training results saved\n');

%% ============================================================
% SAVE FINAL MODEL
%% ============================================================

fprintf('\n');
fprintf('Saving ANN V5 CLEAN model...\n');

save( ...
    modelFile, ...
    'net', ...
    'PS', ...
    'YPS', ...
    'featureCount', ...
    'trainingTime', ...
    'trainMetrics', ...
    'validationMetrics', ...
    'testMetrics', ...
    '-v7.3');

fprintf('[PASS] ANN V5 CLEAN model saved\n');

%% ============================================================
% FINAL OUTPUT
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('             ANN V5 CLEAN TRAINING FINISHED\n');
fprintf('============================================================\n');

fprintf('\nGenerated model:\n');
fprintf('%s\n',modelFile);

fprintf('\nGenerated results:\n');
fprintf('1. ann_v5_clean_training_summary.csv\n');
fprintf('2. ann_v5_clean_test_predictions.csv\n');
fprintf('3. ann_v5_clean_actual_vs_predicted.png\n');
fprintf('4. ann_v5_clean_error_distribution.png\n');
fprintf('5. ann_v5_clean_error_metrics.png\n');
fprintf('6. ann_v5_clean_r2_performance.png\n');
fprintf('7. ann_v5_clean_training_results.mat\n');

fprintf('\nResults folder:\n');
fprintf('%s\n',resultsFolder);

fprintf('\n============================================================\n');
fprintf('            ANN V5 CLEAN READY FOR VERIFICATION\n');
fprintf('============================================================\n\n');

end


%% ============================================================
% LOCAL FUNCTION
% PERFORMANCE METRICS
%% ============================================================

function metrics = calculateMetrics(actual,predicted)

actual = actual(:);
predicted = predicted(:);

errorValues = ...
    actual-predicted;

absoluteError = ...
    abs(errorValues);

squaredError = ...
    errorValues.^2;

metrics.MAE = ...
    mean(absoluteError);

metrics.RMSE = ...
    sqrt(mean(squaredError));

% Avoid division problems for MAPE
validMAPE = ...
    abs(actual) > 1e-6;

metrics.MAPE = ...
    mean( ...
    abs( ...
    (actual(validMAPE)- ...
     predicted(validMAPE)) ./ ...
     actual(validMAPE))) * 100;

SSres = ...
    sum((actual-predicted).^2);

SStot = ...
    sum((actual-mean(actual)).^2);

if SStot > 0

    metrics.R2 = ...
        1-(SSres/SStot);

else

    metrics.R2 = NaN;

end

end