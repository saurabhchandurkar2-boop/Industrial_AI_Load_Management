%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% ANN V4 Model Evaluation
% Transition-aware load forecasting evaluation

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' ANN V4 MODEL EVALUATION\n');
fprintf('=============================================\n');

%% Project paths

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

modelFile = fullfile( ...
    projectRoot, ...
    'models', ...
    'industrial_load_ann_v4.mat');

dataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v4.mat');

resultFolder = fullfile( ...
    projectRoot, ...
    'results');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

%% Load model and dataset

if ~isfile(modelFile)
    error('ANN V4 model was not found.');
end

if ~isfile(dataFile)
    error('ANN V4 dataset was not found.');
end

load(modelFile);
load(dataFile);

fprintf('\nModel and dataset loaded successfully.\n');

%% Generate test predictions

XTestANN = XTest';

YTestANN = YTest';

YPredTest = net(XTestANN)';

%% Prediction error

error_kW = YTest - YPredTest;

absoluteError = abs(error_kW);

percentageError = ...
    absoluteError ./ max(abs(YTest),1e-6) * 100;

%% Overall metrics

MAE = mean(absoluteError);

RMSE = sqrt(mean(error_kW.^2));

MAPE = mean(percentageError);

R2 = 1 - ...
    sum(error_kW.^2) ./ ...
    sum((YTest-mean(YTest)).^2);

meanError = mean(error_kW);

errorStd = std(error_kW);

maximumAbsoluteError = max(absoluteError);

maximumPositiveError = max(error_kW);

maximumNegativeError = min(error_kW);

%% Display overall performance

fprintf('\n=============================================\n');
fprintf(' OVERALL TEST PERFORMANCE\n');
fprintf('=============================================\n');

fprintf('\nMAE                 : %.4f kW\n',MAE);

fprintf('RMSE                : %.4f kW\n',RMSE);

fprintf('MAPE                : %.4f %%\n',MAPE);

fprintf('R²                  : %.4f\n',R2);

fprintf('Mean Error          : %.4f kW\n',meanError);

fprintf('Error Std. Dev.     : %.4f kW\n',errorStd);

fprintf('Maximum Abs. Error  : %.4f kW\n',maximumAbsoluteError);

fprintf('Maximum Positive    : %.4f kW\n',maximumPositiveError);

fprintf('Maximum Negative    : %.4f kW\n',maximumNegativeError);

%% Prediction accuracy distribution

within5 = ...
    mean(percentageError <= 5)*100;

within10 = ...
    mean(percentageError <= 10)*100;

within15 = ...
    mean(percentageError <= 15)*100;

within20 = ...
    mean(percentageError <= 20)*100;

fprintf('\n=============================================\n');
fprintf(' PREDICTION ACCURACY DISTRIBUTION\n');
fprintf('=============================================\n');

fprintf('\nWithin ±5%% error  : %.2f %%\n',within5);

fprintf('Within ±10%% error : %.2f %%\n',within10);

fprintf('Within ±15%% error : %.2f %%\n',within15);

fprintf('Within ±20%% error : %.2f %%\n',within20);

%% High-load analysis

highLoadThreshold = ...
    prctile(YTest,90);

highLoadIndex = ...
    YTest >= highLoadThreshold;

highLoadActual = ...
    YTest(highLoadIndex);

highLoadPredicted = ...
    YPredTest(highLoadIndex);

highLoadError = ...
    highLoadActual-highLoadPredicted;

highLoadAbsoluteError = ...
    abs(highLoadError);

highLoadMAE = ...
    mean(highLoadAbsoluteError);

highLoadRMSE = ...
    sqrt(mean(highLoadError.^2));

highLoadMAPE = ...
    mean(highLoadAbsoluteError ./ ...
    max(abs(highLoadActual),1e-6))*100;

highLoadR2 = ...
    1-sum(highLoadError.^2)/ ...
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

%% Anomaly analysis

anomalyIndex = false(size(YTest));

if exist('featureTable','var')

    if ismember('AnomalyFlag', ...
            featureTable.Properties.VariableNames)

        anomalyFlag = ...
            featureTable.AnomalyFlag;

        anomalyIndex = ...
            logical(anomalyFlag(end-length(YTest)+1:end));

    end

end

%% If anomaly flag is unavailable, use high-error detection

if sum(anomalyIndex) == 0

    anomalyIndex = ...
        percentageError > 15;

end

anomalyActual = ...
    YTest(anomalyIndex);

anomalyPredicted = ...
    YPredTest(anomalyIndex);

anomalyError = ...
    anomalyActual-anomalyPredicted;

if ~isempty(anomalyActual)

    anomalyMAE = ...
        mean(abs(anomalyError));

    anomalyRMSE = ...
        sqrt(mean(anomalyError.^2));

    anomalyMAPE = ...
        mean(abs(anomalyError) ./ ...
        max(abs(anomalyActual),1e-6))*100;

    anomalyR2 = ...
        1-sum(anomalyError.^2)/ ...
        max(sum((anomalyActual- ...
        mean(anomalyActual)).^2),eps);

else

    anomalyMAE = NaN;

    anomalyRMSE = NaN;

    anomalyMAPE = NaN;

    anomalyR2 = NaN;

end

fprintf('\n=============================================\n');
fprintf(' ANOMALY PERFORMANCE\n');
fprintf('=============================================\n');

fprintf('\nAnomaly test samples: %d\n', ...
    sum(anomalyIndex));

fprintf('Anomaly MAE         : %.4f kW\n', ...
    anomalyMAE);

fprintf('Anomaly RMSE        : %.4f kW\n', ...
    anomalyRMSE);

fprintf('Anomaly MAPE        : %.4f %%\n', ...
    anomalyMAPE);

fprintf('Anomaly R²          : %.4f\n', ...
    anomalyR2);

%% Save evaluation results

evaluationFile = fullfile( ...
    resultFolder, ...
    'ann_v4_evaluation.mat');

save(evaluationFile, ...
    'MAE', ...
    'RMSE', ...
    'MAPE', ...
    'R2', ...
    'meanError', ...
    'errorStd', ...
    'maximumAbsoluteError', ...
    'maximumPositiveError', ...
    'maximumNegativeError', ...
    'within5', ...
    'within10', ...
    'within15', ...
    'within20', ...
    'highLoadThreshold', ...
    'highLoadMAE', ...
    'highLoadRMSE', ...
    'highLoadMAPE', ...
    'highLoadR2', ...
    'anomalyMAE', ...
    'anomalyRMSE', ...
    'anomalyMAPE', ...
    'anomalyR2');

%% Detailed prediction table

detailedTable = table( ...
    timeTest, ...
    YTest, ...
    YPredTest, ...
    error_kW, ...
    percentageError, ...
    'VariableNames', ...
    {'Time', ...
     'ActualLoad_kW', ...
     'PredictedLoad_kW', ...
     'Error_kW', ...
     'ErrorPercent'});

detailedFile = fullfile( ...
    resultFolder, ...
    'ann_v4_detailed_predictions.csv');

writetable(detailedTable,detailedFile);

%% Final message

fprintf('\n=============================================\n');
fprintf(' ANN V4 EVALUATION COMPLETE\n');
fprintf('=============================================\n');

fprintf('\nEvaluation saved to:\n');

fprintf('%s\n',evaluationFile);

fprintf('\nDetailed predictions saved to:\n');

fprintf('%s\n',detailedFile);

fprintf('\n=============================================\n');