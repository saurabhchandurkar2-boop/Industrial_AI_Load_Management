%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% ANN V3 Model Evaluation
% Schedule-aware ANN performance analysis

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' ANN V3 MODEL EVALUATION\n');
fprintf('=============================================\n');

%% Project paths

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

modelFile = fullfile( ...
    projectRoot, ...
    'models', ...
    'industrial_load_ann_v3.mat');

dataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v3.mat');

originalDataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'simulated', ...
    'industrial_electrical_dataset_v2.csv');

resultFolder = fullfile( ...
    projectRoot, ...
    'results');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

%% Check files

if ~isfile(modelFile)
    error('Trained ANN V3 model was not found.');
end

if ~isfile(dataFile)
    error('ANN Dataset V3 was not found.');
end

if ~isfile(originalDataFile)
    error('Industrial Dataset V2 was not found.');
end

%% Load model and dataset

load(modelFile);
load(dataFile);

fprintf('\nModel and dataset loaded successfully.\n');

%% Generate test predictions

YPredTest = net(XTest')';

%% Prediction error

predictionError = YTest - YPredTest;

absoluteError = abs(predictionError);

percentageError = ...
    absoluteError ./ max(abs(YTest),1e-6) * 100;

%% Basic performance metrics

MAE = mean(absoluteError);

RMSE = sqrt(mean(predictionError.^2));

MAPE = mean(percentageError);

MeanError = mean(predictionError);

ErrorStd = std(predictionError);

MaximumError = max(absoluteError);

MaximumPositiveError = max(predictionError);

MaximumNegativeError = min(predictionError);

R2 = ...
    1 - sum(predictionError.^2) / ...
    sum((YTest-mean(YTest)).^2);

%% Prediction accuracy distribution

within5 = ...
    sum(percentageError <= 5) / length(percentageError) * 100;

within10 = ...
    sum(percentageError <= 10) / length(percentageError) * 100;

within15 = ...
    sum(percentageError <= 15) / length(percentageError) * 100;

within20 = ...
    sum(percentageError <= 20) / length(percentageError) * 100;

%% Display overall performance

fprintf('\n=============================================\n');
fprintf(' OVERALL TEST PERFORMANCE\n');
fprintf('=============================================\n');

fprintf('\nMAE                 : %.4f kW\n',MAE);

fprintf('RMSE                : %.4f kW\n',RMSE);

fprintf('MAPE                : %.4f %%\n',MAPE);

fprintf('R²                  : %.4f\n',R2);

fprintf('Mean Error          : %.4f kW\n',MeanError);

fprintf('Error Std. Dev.     : %.4f kW\n',ErrorStd);

fprintf('Maximum Abs. Error  : %.4f kW\n',MaximumError);

fprintf('Maximum Positive    : %.4f kW\n',MaximumPositiveError);

fprintf('Maximum Negative    : %.4f kW\n',MaximumNegativeError);

%% Accuracy distribution

fprintf('\n=============================================\n');
fprintf(' PREDICTION ACCURACY DISTRIBUTION\n');
fprintf('=============================================\n');

fprintf('\nWithin ±5%% error  : %.2f %%\n',within5);

fprintf('Within ±10%% error : %.2f %%\n',within10);

fprintf('Within ±15%% error : %.2f %%\n',within15);

fprintf('Within ±20%% error : %.2f %%\n',within20);

%% High-load performance

highLoadThreshold = prctile(YTest,90);

highLoadIndex = YTest >= highLoadThreshold;

if sum(highLoadIndex) > 0

    highLoadActual = YTest(highLoadIndex);

    highLoadPredicted = YPredTest(highLoadIndex);

    highLoadError = ...
        highLoadActual - highLoadPredicted;

    highLoadMAE = ...
        mean(abs(highLoadError));

    highLoadRMSE = ...
        sqrt(mean(highLoadError.^2));

    highLoadMAPE = ...
        mean(abs(highLoadError) ./ ...
        max(abs(highLoadActual),1e-6))*100;

    highLoadR2 = ...
        1 - sum(highLoadError.^2) / ...
        sum((highLoadActual-mean(highLoadActual)).^2);

    fprintf('\n=============================================\n');
    fprintf(' HIGH-LOAD PERFORMANCE\n');
    fprintf('=============================================\n');

    fprintf('\nHigh-load threshold : %.2f kW\n', ...
        highLoadThreshold);

    fprintf('High-load samples   : %d\n', ...
        sum(highLoadIndex));

    fprintf('High-load MAE       : %.4f kW\n', ...
        highLoadMAE);

    fprintf('High-load RMSE      : %.4f kW\n', ...
        highLoadRMSE);

    fprintf('High-load MAPE      : %.4f %%\n', ...
        highLoadMAPE);

    fprintf('High-load R²        : %.4f\n', ...
        highLoadR2);

else

    highLoadMAE = NaN;
    highLoadRMSE = NaN;
    highLoadMAPE = NaN;
    highLoadR2 = NaN;

end

%% Anomaly performance

originalData = readtable(originalDataFile);

originalData = sortrows(originalData,'time');

anomalyTestIndex = ...
    originalData.time >= timeTest(1) & ...
    originalData.time <= timeTest(end) & ...
    originalData.anomalyFlag == 1;

anomalyTimes = originalData.time(anomalyTestIndex);

[~,anomalyPosition] = ...
    ismember(anomalyTimes,timeTest);

anomalyPosition = ...
    anomalyPosition(anomalyPosition > 0);

if ~isempty(anomalyPosition)

    anomalyActual = ...
        YTest(anomalyPosition);

    anomalyPredicted = ...
        YPredTest(anomalyPosition);

    anomalyError = ...
        anomalyActual - anomalyPredicted;

    anomalyMAE = ...
        mean(abs(anomalyError));

    anomalyRMSE = ...
        sqrt(mean(anomalyError.^2));

    anomalyMAPE = ...
        mean(abs(anomalyError) ./ ...
        max(abs(anomalyActual),1e-6))*100;

    anomalyR2 = ...
        1 - sum(anomalyError.^2) / ...
        sum((anomalyActual-mean(anomalyActual)).^2);

    fprintf('\n=============================================\n');
    fprintf(' ANOMALY PERFORMANCE\n');
    fprintf('=============================================\n');

    fprintf('\nAnomaly test samples: %d\n', ...
        length(anomalyPosition));

    fprintf('Anomaly MAE         : %.4f kW\n', ...
        anomalyMAE);

    fprintf('Anomaly RMSE        : %.4f kW\n', ...
        anomalyRMSE);

    fprintf('Anomaly MAPE        : %.4f %%\n', ...
        anomalyMAPE);

    fprintf('Anomaly R²          : %.4f\n', ...
        anomalyR2);

else

    anomalyMAE = NaN;
    anomalyRMSE = NaN;
    anomalyMAPE = NaN;
    anomalyR2 = NaN;

    fprintf('\nNo anomaly samples found in test set.\n');

end

%% Plot actual vs predicted

figure;

plot(timeTest,YTest,'LineWidth',1);

hold on;

plot(timeTest,YPredTest,'LineWidth',1);

grid on;

xlabel('Time');

ylabel('Plant Load (kW)');

title('ANN V3 - Actual vs Predicted Test Load');

legend( ...
    'Actual Load', ...
    'Predicted Load', ...
    'Location','best');

%% Plot prediction error

figure;

plot(timeTest,predictionError);

grid on;

xlabel('Time');

ylabel('Prediction Error (kW)');

title('ANN V3 - Prediction Error');

%% Error histogram

figure;

histogram(predictionError,30);

grid on;

xlabel('Prediction Error (kW)');

ylabel('Number of Samples');

title('ANN V3 - Prediction Error Distribution');

%% Actual vs predicted scatter

figure;

scatter(YTest,YPredTest,10,'filled');

hold on;

minimumValue = min([YTest;YPredTest]);

maximumValue = max([YTest;YPredTest]);

plot( ...
    [minimumValue maximumValue], ...
    [minimumValue maximumValue], ...
    'k--', ...
    'LineWidth',1.5);

grid on;

xlabel('Actual Load (kW)');

ylabel('Predicted Load (kW)');

title('ANN V3 - Actual vs Predicted');

legend( ...
    'Predictions', ...
    'Perfect Prediction', ...
    'Location','best');

%% Save evaluation results

evaluation = struct();

evaluation.MAE = MAE;
evaluation.RMSE = RMSE;
evaluation.MAPE = MAPE;
evaluation.R2 = R2;

evaluation.MeanError = MeanError;
evaluation.ErrorStd = ErrorStd;
evaluation.MaximumError = MaximumError;

evaluation.Within5Percent = within5;
evaluation.Within10Percent = within10;
evaluation.Within15Percent = within15;
evaluation.Within20Percent = within20;

evaluation.HighLoadThreshold = highLoadThreshold;
evaluation.HighLoadMAE = highLoadMAE;
evaluation.HighLoadRMSE = highLoadRMSE;
evaluation.HighLoadMAPE = highLoadMAPE;
evaluation.HighLoadR2 = highLoadR2;

evaluation.AnomalyMAE = anomalyMAE;
evaluation.AnomalyRMSE = anomalyRMSE;
evaluation.AnomalyMAPE = anomalyMAPE;
evaluation.AnomalyR2 = anomalyR2;

evaluationFile = fullfile( ...
    resultFolder, ...
    'ann_v3_evaluation.mat');

save(evaluationFile,'evaluation');

%% Save detailed predictions

evaluationTable = table( ...
    timeTest, ...
    YTest, ...
    YPredTest, ...
    predictionError, ...
    percentageError, ...
    'VariableNames', ...
    {'Time', ...
     'ActualLoad_kW', ...
     'PredictedLoad_kW', ...
     'Error_kW', ...
     'ErrorPercent'});

predictionFile = fullfile( ...
    resultFolder, ...
    'ann_v3_detailed_predictions.csv');

writetable(evaluationTable,predictionFile);

%% Final message

fprintf('\n=============================================\n');
fprintf(' ANN V3 EVALUATION COMPLETE\n');
fprintf('=============================================\n');

fprintf('\nEvaluation saved to:\n');

fprintf('%s\n',evaluationFile);

fprintf('\nDetailed predictions saved to:\n');

fprintf('%s\n',predictionFile);

fprintf('\n=============================================\n');