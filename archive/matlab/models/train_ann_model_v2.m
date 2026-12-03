%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% ANN Model Training - Dataset V2
% 15-minute ahead industrial load forecasting

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' ANN MODEL TRAINING - DATASET V2\n');
fprintf('=============================================\n');

%% Project paths

projectRoot = fileparts(fileparts(mfilename('fullpath')));
inputFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v2.mat');

modelFolder = fullfile( ...
    projectRoot, ...
    'models');

resultFolder = fullfile( ...
    projectRoot, ...
    'results');

if ~exist(modelFolder,'dir')
    mkdir(modelFolder);
end

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

%% Load prepared ANN data

if ~isfile(inputFile)
    error('ANN Dataset V2 was not found.');
end

load(inputFile);

fprintf('\nANN dataset loaded successfully.\n');

fprintf('Training samples   : %d\n',size(XTrain,1));
fprintf('Validation samples : %d\n',size(XValidation,1));
fprintf('Testing samples    : %d\n',size(XTest,1));
fprintf('Input features     : %d\n',size(XTrain,2));

%% Convert data to ANN format

% MATLAB feedforward networks expect:
% rows = features
% columns = observations

XTrainANN = XTrain';
YTrainANN = YTrain';

XValidationANN = XValidation';
YValidationANN = YValidation';

XTestANN = XTest';
YTestANN = YTest';

%% Create ANN

fprintf('\nCreating neural network...\n');

hiddenLayerSize = [20 10];

net = fitnet(hiddenLayerSize,'trainlm');

%% Training configuration

net.divideFcn = 'divideind';

net.divideParam.trainInd = ...
    1:size(XTrainANN,2);

net.divideParam.valInd = ...
    [];

net.divideParam.testInd = ...
    [];

%% Network settings

net.performFcn = 'mse';

net.trainParam.epochs = 1000;

net.trainParam.goal = 1e-5;

net.trainParam.max_fail = 20;

net.trainParam.min_grad = 1e-7;

net.trainParam.showWindow = true;

%% Train ANN

fprintf('\n=============================================\n');
fprintf(' STARTING ANN TRAINING\n');
fprintf('=============================================\n');

[net,tr] = train( ...
    net, ...
    XTrainANN, ...
    YTrainANN);

fprintf('\nANN training completed.\n');

%% Predictions

YPredTrain = ...
    net(XTrainANN)';

YPredValidation = ...
    net(XValidationANN)';

YPredTest = ...
    net(XTestANN)';

%% Calculate performance metrics

% Training

errorTrain = ...
    YTrain - YPredTrain;

MAE_Train = ...
    mean(abs(errorTrain));

RMSE_Train = ...
    sqrt(mean(errorTrain.^2));

R2_Train = ...
    1 - sum(errorTrain.^2) / ...
    sum((YTrain-mean(YTrain)).^2);

% Validation

errorValidation = ...
    YValidation - YPredValidation;

MAE_Validation = ...
    mean(abs(errorValidation));

RMSE_Validation = ...
    sqrt(mean(errorValidation.^2));

R2_Validation = ...
    1 - sum(errorValidation.^2) / ...
    sum((YValidation-mean(YValidation)).^2);

% Testing

errorTest = ...
    YTest - YPredTest;

MAE_Test = ...
    mean(abs(errorTest));

RMSE_Test = ...
    sqrt(mean(errorTest.^2));

R2_Test = ...
    1 - sum(errorTest.^2) / ...
    sum((YTest-mean(YTest)).^2);

%% MAPE

nonZeroTrain = abs(YTrain) > 1e-6;
nonZeroValidation = abs(YValidation) > 1e-6;
nonZeroTest = abs(YTest) > 1e-6;

MAPE_Train = ...
    mean(abs( ...
    errorTrain(nonZeroTrain) ./ ...
    YTrain(nonZeroTrain))) * 100;

MAPE_Validation = ...
    mean(abs( ...
    errorValidation(nonZeroValidation) ./ ...
    YValidation(nonZeroValidation))) * 100;

MAPE_Test = ...
    mean(abs( ...
    errorTest(nonZeroTest) ./ ...
    YTest(nonZeroTest))) * 100;

%% Display performance

fprintf('\n=============================================\n');
fprintf(' ANN PERFORMANCE RESULTS\n');
fprintf('=============================================\n');

fprintf('\nTRAINING:\n');

fprintf('MAE  : %.4f kW\n',MAE_Train);

fprintf('RMSE : %.4f kW\n',RMSE_Train);

fprintf('MAPE : %.4f %%\n',MAPE_Train);

fprintf('R²   : %.4f\n',R2_Train);

fprintf('\nVALIDATION:\n');

fprintf('MAE  : %.4f kW\n',MAE_Validation);

fprintf('RMSE : %.4f kW\n',RMSE_Validation);

fprintf('MAPE : %.4f %%\n',MAPE_Validation);

fprintf('R²   : %.4f\n',R2_Validation);

fprintf('\nTESTING:\n');

fprintf('MAE  : %.4f kW\n',MAE_Test);

fprintf('RMSE : %.4f kW\n',RMSE_Test);

fprintf('MAPE : %.4f %%\n',MAPE_Test);

fprintf('R²   : %.4f\n',R2_Test);

%% Actual vs predicted test load

figure;

plot(timeTest,YTest,'LineWidth',1);

hold on;

plot(timeTest,YPredTest,'LineWidth',1);

grid on;

xlabel('Time');

ylabel('Plant Load (kW)');

title('ANN V2 - Actual vs Predicted Plant Load');

legend( ...
    'Actual Load', ...
    'Predicted Load');

%% Test prediction scatter plot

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

title('ANN V2 Prediction Accuracy');

legend( ...
    'Predictions', ...
    'Perfect Prediction');

%% Error plot

figure;

plot(timeTest,errorTest);

grid on;

xlabel('Time');

ylabel('Prediction Error (kW)');

title('ANN V2 Prediction Error');

%% Save performance results

performance = struct();

performance.Training.MAE = MAE_Train;
performance.Training.RMSE = RMSE_Train;
performance.Training.MAPE = MAPE_Train;
performance.Training.R2 = R2_Train;

performance.Validation.MAE = MAE_Validation;
performance.Validation.RMSE = RMSE_Validation;
performance.Validation.MAPE = MAPE_Validation;
performance.Validation.R2 = R2_Validation;

performance.Test.MAE = MAE_Test;
performance.Test.RMSE = RMSE_Test;
performance.Test.MAPE = MAPE_Test;
performance.Test.R2 = R2_Test;

%% Save model

modelFile = fullfile( ...
    modelFolder, ...
    'industrial_load_ann_v2.mat');

save(modelFile, ...
    'net', ...
    'tr', ...
    'performance');

%% Save prediction results

predictionResults = table( ...
    timeTest, ...
    YTest, ...
    YPredTest, ...
    errorTest, ...
    'VariableNames', ...
    {'Time','ActualLoad_kW', ...
     'PredictedLoad_kW','Error_kW'});

predictionFile = fullfile( ...
    resultFolder, ...
    'ann_v2_test_predictions.csv');

writetable( ...
    predictionResults, ...
    predictionFile);

%% Final message

fprintf('\n=============================================\n');
fprintf(' ANN V2 MODEL READY\n');
fprintf('=============================================\n');

fprintf('\nModel saved to:\n');

fprintf('%s\n',modelFile);

fprintf('\nPrediction results saved to:\n');

fprintf('%s\n',predictionFile);

fprintf('\n=============================================\n');