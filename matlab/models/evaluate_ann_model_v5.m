%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% ANN V5 Model Evaluation
% Overall + high-load + anomaly performance

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' ANN V5 MODEL EVALUATION\n');
fprintf('=============================================\n');

%% Project paths

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

modelFile = fullfile( ...
    projectRoot, ...
    'models', ...
    'industrial_load_ann_v5.mat');

dataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v5.mat');

resultFolder = fullfile( ...
    projectRoot, ...
    'results');

%% Load model

if ~isfile(modelFile)
    error('ANN V5 model was not found.');
end

if ~isfile(dataFile)
    error('ANN V5 dataset was not found.');
end

load(modelFile);
load(dataFile);

fprintf('\nModel and dataset loaded successfully.\n');

%% Prepare test data

XTestANN = XTest';

%% Normalize test inputs

XTestNorm = mapminmax('apply',XTestANN,PS);

%% Predict

predictionNorm = net(XTestNorm);

prediction = ...
    mapminmax('reverse',predictionNorm,YPS)';

actual = YTest;

%% Errors

errorValue = actual - prediction;

absoluteError = abs(errorValue);

percentageError = ...
    absoluteError ./ max(abs(actual),1e-6)*100;

%% Overall metrics

MAE = mean(absoluteError);

RMSE = sqrt(mean(errorValue.^2));

MAPE = mean(percentageError);

R2 = 1 - ...
    sum(errorValue.^2) / ...
    sum((actual-mean(actual)).^2);

meanError = mean(errorValue);

errorStd = std(errorValue);

maximumAbsError = max(absoluteError);

maximumPositive = max(errorValue);

maximumNegative = min(errorValue);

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

fprintf('Maximum Abs. Error  : %.4f kW\n',maximumAbsError);

fprintf('Maximum Positive    : %.4f kW\n',maximumPositive);

fprintf('Maximum Negative    : %.4f kW\n',maximumNegative);

%% Accuracy distribution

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

%% High-load performance

highLoadThreshold = ...
    prctile(actual,90);

highLoadIndex = ...
    actual >= highLoadThreshold;

highActual = actual(highLoadIndex);

highPrediction = prediction(highLoadIndex);

highError = ...
    highActual-highPrediction;

highAbsoluteError = abs(highError);

highPercentageError = ...
    highAbsoluteError ./ ...
    max(abs(highActual),1e-6)*100;

highMAE = mean(highAbsoluteError);

highRMSE = sqrt(mean(highError.^2));

highMAPE = mean(highPercentageError);

if length(highActual) > 1

    highR2 = 1 - ...
        sum(highError.^2) / ...
        sum((highActual-mean(highActual)).^2);

else

    highR2 = NaN;

end

fprintf('\n=============================================\n');
fprintf(' HIGH-LOAD PERFORMANCE\n');
fprintf('=============================================\n');

fprintf('\nHigh-load threshold : %.2f kW\n', ...
    highLoadThreshold);

fprintf('High-load samples   : %d\n', ...
    sum(highLoadIndex));

fprintf('High-load MAE       : %.4f kW\n',highMAE);

fprintf('High-load RMSE      : %.4f kW\n',highRMSE);

fprintf('High-load MAPE      : %.4f %%\n',highMAPE);

fprintf('High-load R²        : %.4f\n',highR2);

%% Anomaly performance

% V5 dataset has anomaly-related features.
% Use the original V2 dataset to identify actual anomaly samples.

originalDataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'simulated', ...
    'industrial_electrical_dataset_v2.csv');

originalData = readtable(originalDataFile);

%% Match test timestamps

anomalyTestFlag = false(length(timeTest),1);

for i = 1:length(timeTest)

    matchIndex = ...
        find(originalData.time == timeTest(i),1);

    if ~isempty(matchIndex)

        anomalyTestFlag(i) = ...
            originalData.anomalyFlag(matchIndex) == 1;

    end

end

anomalyActual = ...
    actual(anomalyTestFlag);

anomalyPrediction = ...
    prediction(anomalyTestFlag);

if ~isempty(anomalyActual)

    anomalyError = ...
        anomalyActual-anomalyPrediction;

    anomalyAbsoluteError = ...
        abs(anomalyError);

    anomalyPercentageError = ...
        anomalyAbsoluteError ./ ...
        max(abs(anomalyActual),1e-6)*100;

    anomalyMAE = ...
        mean(anomalyAbsoluteError);

    anomalyRMSE = ...
        sqrt(mean(anomalyError.^2));

    anomalyMAPE = ...
        mean(anomalyPercentageError)*1;

    if length(anomalyActual) > 1

        anomalyR2 = 1 - ...
            sum(anomalyError.^2) / ...
            sum((anomalyActual-mean(anomalyActual)).^2);

    else

        anomalyR2 = NaN;

    end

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
    sum(anomalyTestFlag));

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
    'ann_v5_evaluation.mat');

save(evaluationFile, ...
    'MAE', ...
    'RMSE', ...
    'MAPE', ...
    'R2', ...
    'meanError', ...
    'errorStd', ...
    'maximumAbsError', ...
    'maximumPositive', ...
    'maximumNegative', ...
    'within5', ...
    'within10', ...
    'within15', ...
    'within20', ...
    'highLoadThreshold', ...
    'highMAE', ...
    'highRMSE', ...
    'highMAPE', ...
    'highR2', ...
    'anomalyMAE', ...
    'anomalyRMSE', ...
    'anomalyMAPE', ...
    'anomalyR2');

%% Detailed predictions

detailedTable = table( ...
    timeTest, ...
    actual, ...
    prediction, ...
    errorValue, ...
    absoluteError, ...
    percentageError, ...
    anomalyTestFlag, ...
    'VariableNames', ...
    {'Time', ...
     'ActualLoad_kW', ...
     'PredictedLoad_kW', ...
     'Error_kW', ...
     'AbsoluteError_kW', ...
     'ErrorPercent', ...
     'AnomalyFlag'});

detailedFile = fullfile( ...
    resultFolder, ...
    'ann_v5_detailed_predictions.csv');

writetable(detailedTable,detailedFile);

%% Plot actual vs predicted

figure;

plot(timeTest,actual);

hold on;

plot(timeTest,prediction);

grid on;

xlabel('Time');

ylabel('Plant Load (kW)');

title('ANN V5 - Actual vs Predicted');

legend( ...
    'Actual Load', ...
    'Predicted Load', ...
    'Location','best');

%% Plot prediction error

figure;

plot(timeTest,errorValue);

grid on;

xlabel('Time');

ylabel('Prediction Error (kW)');

title('ANN V5 Prediction Error');

%% Final message

fprintf('\n=============================================\n');
fprintf(' ANN V5 EVALUATION COMPLETE\n');
fprintf('=============================================\n');

fprintf('\nEvaluation saved to:\n');

fprintf('%s\n',evaluationFile);

fprintf('\nDetailed predictions saved to:\n');

fprintf('%s\n',detailedFile);

fprintf('\n=============================================\n');