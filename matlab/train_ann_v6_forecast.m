function train_ann_v6_forecast
%% ============================================================
% TRAIN ANN V6 - 15 MINUTE FORECAST MODEL
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
%
% Objective:
% - Predict activePower at T+15 minutes
% - Inputs are information available at time T
% - 72 leakage-free forecast features
% - Chronological train/validation/test split
%
% IMPORTANT:
% - Does NOT modify ANN V4
% - Does NOT modify ANN V5
% - Does NOT modify ANN V5 CLEAN
%% ============================================================

clc;
close all;

fprintf('\n');
fprintf('============================================================\n');
fprintf('             ANN V6 15-MINUTE FORECAST TRAINING\n');
fprintf('============================================================\n\n');

%% ============================================================
% PROJECT PATHS
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

dataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v6_forecast.mat');

modelFolder = fullfile( ...
    projectRoot, ...
    'models');

resultFolder = fullfile( ...
    projectRoot, ...
    'results', ...
    'ann_v6_forecast_training');

if ~exist(modelFolder,'dir')
    mkdir(modelFolder);
end

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

modelFile = fullfile( ...
    modelFolder, ...
    'industrial_load_ann_v6_forecast.mat');

%% ============================================================
% LOAD DATASET
%% ============================================================

fprintf('Loading ANN V6 forecast dataset...\n');

if ~isfile(dataFile)
    error('ANN V6 forecast dataset not found:\n%s',dataFile);
end

D = load(dataFile);

fprintf('[PASS] ANN V6 forecast dataset loaded\n');

%% ============================================================
% REQUIRED VARIABLES
%% ============================================================

requiredVariables = { ...
    'XTrain', ...
    'YTrain', ...
    'XValidation', ...
    'YValidation', ...
    'XTest', ...
    'YTest', ...
    'featureCount'};

for i = 1:numel(requiredVariables)

    if ~isfield(D,requiredVariables{i})

        error( ...
            'Required variable "%s" not found in V6 dataset.', ...
            requiredVariables{i});

    end

end

fprintf('[PASS] Required dataset variables found\n');

%% ============================================================
% DATASET INFORMATION
%% ============================================================

XTrain = D.XTrain;
YTrain = D.YTrain;

XValidation = D.XValidation;
YValidation = D.YValidation;

XTest = D.XTest;
YTest = D.YTest;

featureCount = D.featureCount;

fprintf('\n');
fprintf('============================================================\n');
fprintf('                  V6 FORECAST DATASET\n');
fprintf('============================================================\n');

fprintf('Input features : %d\n',featureCount);
fprintf('Training       : %d records\n',size(XTrain,2));
fprintf('Validation     : %d records\n',size(XValidation,2));
fprintf('Testing        : %d records\n',size(XTest,2));
fprintf('Total          : %d records\n', ...
    size(XTrain,2) + ...
    size(XValidation,2) + ...
    size(XTest,2));

%% ============================================================
% FEATURE VALIDATION
%% ============================================================

if featureCount ~= 72
    error( ...
        'Expected exactly 72 V6 forecast features. Found %d.', ...
        featureCount);
end

if size(XTrain,1) ~= 72
    error('Training input dimension mismatch.');
end

if size(XValidation,1) ~= 72
    error('Validation input dimension mismatch.');
end

if size(XTest,1) ~= 72
    error('Testing input dimension mismatch.');
end

fprintf('[PASS] Exactly 72 forecast features confirmed\n');

%% ============================================================
% NUMERICAL VALIDATION
%% ============================================================

if any(~isfinite(XTrain(:))) || ...
   any(~isfinite(XValidation(:))) || ...
   any(~isfinite(XTest(:)))

    error('NaN/Inf detected in input features.');

end

if any(~isfinite(YTrain(:))) || ...
   any(~isfinite(YValidation(:))) || ...
   any(~isfinite(YTest(:)))

    error('NaN/Inf detected in target values.');

end

fprintf('[PASS] No NaN/Inf values detected\n');

%% ============================================================
% INPUT NORMALIZATION
%
% Normalization parameters are calculated ONLY from training data.
%% ============================================================

fprintf('\nApplying input normalization...\n');

[XTrainN,PS] = mapminmax(XTrain,-1,1);

XValidationN = mapminmax( ...
    'apply', ...
    XValidation, ...
    PS);

XTestN = mapminmax( ...
    'apply', ...
    XTest, ...
    PS);

fprintf('[PASS] Input normalization completed\n');

%% ============================================================
% TARGET NORMALIZATION
%
% Target normalization is also calculated ONLY from training data.
%% ============================================================

fprintf('Applying target normalization...\n');

[YTrainN,YPS] = mapminmax(YTrain,-1,1);

YValidationN = mapminmax( ...
    'apply', ...
    YValidation, ...
    YPS);

YTestN = mapminmax( ...
    'apply', ...
    YTest, ...
    YPS);

fprintf('[PASS] Target normalization completed\n');

%% ============================================================
% CREATE ANN ARCHITECTURE
%% ============================================================

fprintf('\n');
fprintf('Creating ANN V6 FORECAST architecture...\n');

net = fitnet( ...
    [32 16], ...
    'trainscg');

%% ============================================================
% NETWORK CONFIGURATION
%% ============================================================

net.name = ...
    'Industrial Load Forecast ANN V6 - 15 Minute';

net.layers{1}.transferFcn = 'tansig';
net.layers{2}.transferFcn = 'tansig';
net.layers{3}.transferFcn = 'purelin';

%% ============================================================
% TRAINING DATA
%
% We explicitly provide train/validation/test data.
%% ============================================================

net.divideFcn = 'divideind';

net.divideParam.trainInd = ...
    1:size(XTrainN,2);

net.divideParam.valInd = ...
    size(XTrainN,2) + ...
    (1:size(XValidationN,2));

net.divideParam.testInd = ...
    size(XTrainN,2) + ...
    size(XValidationN,2) + ...
    (1:size(XTestN,2));

%% ============================================================
% TRAINING PARAMETERS
%% ============================================================

net.trainParam.epochs = 1000;

net.trainParam.max_fail = 25;

net.trainParam.min_grad = 1e-7;

net.trainParam.showWindow = true;

net.trainParam.showCommandLine = true;

%% ============================================================
% PERFORMANCE FUNCTION
%% ============================================================

net.performFcn = 'mse';

%% ============================================================
% INPUT / OUTPUT PROCESSING
%
% Data is already normalized manually.
%% ============================================================

net.inputs{1}.processFcns = {};

net.outputs{end}.processFcns = {};

%% ============================================================
% DISPLAY ARCHITECTURE
%% ============================================================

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
% COMBINE DATA FOR MATLAB TRAINING
%% ============================================================

XAll = [ ...
    XTrainN, ...
    XValidationN, ...
    XTestN];

YAll = [ ...
    YTrainN, ...
    YValidationN, ...
    YTestN];

%% ============================================================
% TRAIN NETWORK
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('          STARTING ANN V6 15-MINUTE FORECAST TRAINING\n');
fprintf('============================================================\n');

tic;

[net,tr] = train( ...
    net, ...
    XAll, ...
    YAll);

trainingTime = toc;

fprintf('\nTraining completed.\n');
fprintf('Training time: %.2f seconds\n',trainingTime);

%% ============================================================
% GENERATE PREDICTIONS
%% ============================================================

fprintf('\nGenerating 15-minute forecast predictions...\n');

YPredTrainN = net(XTrainN);

YPredValidationN = net(XValidationN);

YPredTestN = net(XTestN);

%% ============================================================
% DENORMALIZE PREDICTIONS
%% ============================================================

YPredTrain = mapminmax( ...
    'reverse', ...
    YPredTrainN, ...
    YPS);

YPredValidation = mapminmax( ...
    'reverse', ...
    YPredValidationN, ...
    YPS);

YPredTest = mapminmax( ...
    'reverse', ...
    YPredTestN, ...
    YPS);

%% ============================================================
% PERFORMANCE CALCULATION
%% ============================================================

[trainMAE,trainRMSE,trainMAPE,trainR2] = ...
    calculateMetrics(YTrain,YPredTrain);

[valMAE,valRMSE,valMAPE,valR2] = ...
    calculateMetrics(YValidation,YPredValidation);

[testMAE,testRMSE,testMAPE,testR2] = ...
    calculateMetrics(YTest,YPredTest);

%% ============================================================
% DISPLAY PERFORMANCE
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('             ANN V6 FORECAST PERFORMANCE\n');
fprintf('============================================================\n');

fprintf('\n');
fprintf('TRAINING\n');
fprintf('MAE  : %.4f kW\n',trainMAE);
fprintf('RMSE : %.4f kW\n',trainRMSE);
fprintf('MAPE : %.4f %%\n',trainMAPE);
fprintf('R^2  : %.4f\n',trainR2);

fprintf('\n');
fprintf('VALIDATION\n');
fprintf('MAE  : %.4f kW\n',valMAE);
fprintf('RMSE : %.4f kW\n',valRMSE);
fprintf('MAPE : %.4f %%\n',valMAPE);
fprintf('R^2  : %.4f\n',valR2);

fprintf('\n');
fprintf('TESTING\n');
fprintf('MAE  : %.4f kW\n',testMAE);
fprintf('RMSE : %.4f kW\n',testRMSE);
fprintf('MAPE : %.4f %%\n',testMAPE);
fprintf('R^2  : %.4f\n',testR2);

%% ============================================================
% SAVE PERFORMANCE SUMMARY
%% ============================================================

summaryFile = fullfile( ...
    resultFolder, ...
    'ann_v6_forecast_training_summary.csv');

Summary = table( ...
    {'Training';'Validation';'Testing'}, ...
    [trainMAE;valMAE;testMAE], ...
    [trainRMSE;valRMSE;testRMSE], ...
    [trainMAPE;valMAPE;testMAPE], ...
    [trainR2;valR2;testR2], ...
    'VariableNames', ...
    {'Dataset','MAE_kW','RMSE_kW','MAPE_percent','R2'});

writetable(Summary,summaryFile);

fprintf('\n[PASS] Performance summary saved\n');

%% ============================================================
% SAVE TEST PREDICTIONS
%% ============================================================

predictionFile = fullfile( ...
    resultFolder, ...
    'ann_v6_forecast_test_predictions.csv');

if isfield(D,'timeTest')

    predictionTable = table( ...
        D.timeTest, ...
        YTest(:), ...
        YPredTest(:), ...
        YTest(:)-YPredTest(:), ...
        'VariableNames', ...
        {'ForecastTime','Actual_kW','Predicted_kW','Error_kW'});

else

    predictionTable = table( ...
        YTest(:), ...
        YPredTest(:), ...
        YTest(:)-YPredTest(:), ...
        'VariableNames', ...
        {'Actual_kW','Predicted_kW','Error_kW'});

end

writetable(predictionTable,predictionFile);

fprintf('[PASS] Test predictions saved\n');

%% ============================================================
% ACTUAL VS PREDICTED GRAPH
%% ============================================================

fprintf('\nGenerating performance graphs...\n');

figure('Visible','off');

plot(YTest,'LineWidth',1);

hold on;

plot(YPredTest,'LineWidth',1);

grid on;

xlabel('Test Sample');

ylabel('Active Power (kW)');

title( ...
    'ANN V6 - 15 Minute Forecast: Actual vs Predicted');

legend( ...
    'Actual T+15 Load', ...
    'Predicted T+15 Load', ...
    'Location','best');

actualPredictedFile = fullfile( ...
    resultFolder, ...
    'ann_v6_forecast_actual_vs_predicted.png');

saveas(gcf,actualPredictedFile);

close(gcf);

fprintf('[PASS] Actual vs predicted graph saved\n');

%% ============================================================
% ERROR DISTRIBUTION
%% ============================================================

testError = YTest - YPredTest;

figure('Visible','off');

histogram(testError,50);

grid on;

xlabel('Prediction Error (kW)');

ylabel('Frequency');

title( ...
    'ANN V6 - 15 Minute Forecast Error Distribution');

errorDistributionFile = fullfile( ...
    resultFolder, ...
    'ann_v6_forecast_error_distribution.png');

saveas(gcf,errorDistributionFile);

close(gcf);

fprintf('[PASS] Error distribution graph saved\n');

%% ============================================================
% ERROR METRICS GRAPH
%% ============================================================

figure('Visible','off');

metrics = [ ...
    testMAE, ...
    testRMSE, ...
    testMAPE];

bar(metrics);

grid on;

set(gca, ...
    'XTickLabel', ...
    {'MAE (kW)','RMSE (kW)','MAPE (%)'});

ylabel('Metric Value');

title( ...
    'ANN V6 - 15 Minute Forecast Test Metrics');

errorMetricsFile = fullfile( ...
    resultFolder, ...
    'ann_v6_forecast_error_metrics.png');

saveas(gcf,errorMetricsFile);

close(gcf);

fprintf('[PASS] Error metrics graph saved\n');

%% ============================================================
% R2 GRAPH
%% ============================================================

figure('Visible','off');

r2Values = [ ...
    trainR2, ...
    valR2, ...
    testR2];

bar(r2Values);

grid on;

set(gca, ...
    'XTickLabel', ...
    {'Training','Validation','Testing'});

ylim([max(0,min(r2Values)-0.01),1.01]);

ylabel('R^2');

title( ...
    'ANN V6 - 15 Minute Forecast R^2 Performance');

r2File = fullfile( ...
    resultFolder, ...
    'ann_v6_forecast_r2_performance.png');

saveas(gcf,r2File);

close(gcf);

fprintf('[PASS] R^2 graph saved\n');

%% ============================================================
% SAVE TRAINING RESULTS
%% ============================================================

trainingResultsFile = fullfile( ...
    resultFolder, ...
    'ann_v6_forecast_training_results.mat');

save( ...
    trainingResultsFile, ...
    'net', ...
    'tr', ...
    'PS', ...
    'YPS', ...
    'trainMAE', ...
    'trainRMSE', ...
    'trainMAPE', ...
    'trainR2', ...
    'valMAE', ...
    'valRMSE', ...
    'valMAPE', ...
    'valR2', ...
    'testMAE', ...
    'testRMSE', ...
    'testMAPE', ...
    'testR2', ...
    'trainingTime', ...
    '-v7.3');

fprintf('[PASS] Training results saved\n');

%% ============================================================
% SAVE MODEL
%% ============================================================

fprintf('\nSaving ANN V6 forecast model...\n');

forecastHorizonMinutes = 15;

modelVersion = 'ANN V6 - Genuine 15 Minute Forecast';

save( ...
    modelFile, ...
    'net', ...
    'PS', ...
    'YPS', ...
    'featureCount', ...
    'forecastHorizonMinutes', ...
    'modelVersion', ...
    'trainingTime', ...
    '-v7.3');

fprintf('[PASS] ANN V6 forecast model saved\n');

%% ============================================================
% FINAL OUTPUT
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('          ANN V6 FORECAST TRAINING FINISHED\n');
fprintf('============================================================\n');

fprintf('\nGenerated model:\n');
fprintf('%s\n',modelFile);

fprintf('\nGenerated results:\n');

fprintf('1. ann_v6_forecast_training_summary.csv\n');
fprintf('2. ann_v6_forecast_test_predictions.csv\n');
fprintf('3. ann_v6_forecast_actual_vs_predicted.png\n');
fprintf('4. ann_v6_forecast_error_distribution.png\n');
fprintf('5. ann_v6_forecast_error_metrics.png\n');
fprintf('6. ann_v6_forecast_r2_performance.png\n');
fprintf('7. ann_v6_forecast_training_results.mat\n');

fprintf('\nResults folder:\n');
fprintf('%s\n',resultFolder);

fprintf('\n');
fprintf('============================================================\n');
fprintf('       ANN V6 READY FOR FORECAST VERIFICATION\n');
fprintf('============================================================\n\n');

end


%% ============================================================
% METRIC CALCULATION FUNCTION
%% ============================================================

function [MAE,RMSE,MAPE,R2] = calculateMetrics(actual,predicted)

actual = actual(:);

predicted = predicted(:);

error = actual-predicted;

%% MAE

MAE = mean(abs(error));

%% RMSE

RMSE = sqrt(mean(error.^2));

%% MAPE
%
% Ignore extremely small actual values to avoid division problems.

validMAPE = abs(actual) > 0.001;

MAPE = mean( ...
    abs(error(validMAPE)./actual(validMAPE))) * 100;

%% R2

SSres = sum((actual-predicted).^2);

SStot = sum((actual-mean(actual)).^2);

if SStot > 0

    R2 = 1-(SSres/SStot);

else

    R2 = NaN;

end

end