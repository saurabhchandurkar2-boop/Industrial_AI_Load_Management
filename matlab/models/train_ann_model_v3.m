%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% ANN V3 Model Training
% Schedule-aware industrial load forecasting

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' ANN MODEL TRAINING - DATASET V3\n');
fprintf('=============================================\n');

%% Project paths

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

dataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v3.mat');

modelFolder = fullfile( ...
    projectRoot, ...
    'models');

if ~exist(modelFolder,'dir')
    mkdir(modelFolder);
end

%% Check dataset

if ~isfile(dataFile)
    error('ANN Dataset V3 was not found.');
end

%% Load dataset

load(dataFile);

fprintf('\nANN dataset V3 loaded successfully.\n');

fprintf('Training samples   : %d\n',size(XTrain,1));
fprintf('Validation samples : %d\n',size(XValidation,1));
fprintf('Testing samples    : %d\n',size(XTest,1));
fprintf('Input features     : %d\n',size(XTrain,2));

%% Prepare ANN format

XTrainANN = XTrain';
YTrainANN = YTrain';

XValidationANN = XValidation';
YValidationANN = YValidation';

XTestANN = XTest';
YTestANN = YTest';

%% Create neural network

fprintf('\nCreating schedule-aware neural network...\n');

hiddenLayerSize = [20 10];

net = fitnet(hiddenLayerSize,'trainscg');

%% Data division

net.divideFcn = 'divideind';

net.divideParam.trainInd = ...
    1:size(XTrainANN,2);

%% Training parameters

net.trainParam.epochs = 1000;

net.trainParam.max_fail = 20;

net.trainParam.min_grad = 1e-7;

net.trainParam.showWindow = true;

net.trainParam.showCommandLine = true;

%% Configure network

net = configure( ...
    net, ...
    XTrainANN, ...
    YTrainANN);

%% Train network

fprintf('\n=============================================\n');
fprintf(' STARTING ANN V3 TRAINING\n');
fprintf('=============================================\n');

[net,tr] = train( ...
    net, ...
    XTrainANN, ...
    YTrainANN);

fprintf('\nANN V3 training completed.\n');

%% Generate predictions

YPredTrain = net(XTrainANN)';

YPredValidation = net(XValidationANN)';

YPredTest = net(XTestANN)';

%% Performance function

calculateMetrics = @(actual,predicted) struct( ...
    'MAE',mean(abs(actual-predicted)), ...
    'RMSE',sqrt(mean((actual-predicted).^2)), ...
    'MAPE',mean(abs(actual-predicted)./max(abs(actual),1e-6))*100, ...
    'R2',1-sum((actual-predicted).^2)/ ...
    sum((actual-mean(actual)).^2));

%% Calculate metrics

trainMetrics = ...
    calculateMetrics(YTrain,YPredTrain);

validationMetrics = ...
    calculateMetrics(YValidation,YPredValidation);

testMetrics = ...
    calculateMetrics(YTest,YPredTest);

%% Display performance

fprintf('\n=============================================\n');
fprintf(' ANN V3 PERFORMANCE RESULTS\n');
fprintf('=============================================\n');

fprintf('\nTRAINING:\n');

fprintf('MAE  : %.4f kW\n', ...
    trainMetrics.MAE);

fprintf('RMSE : %.4f kW\n', ...
    trainMetrics.RMSE);

fprintf('MAPE : %.4f %%\n', ...
    trainMetrics.MAPE);

fprintf('R²   : %.4f\n', ...
    trainMetrics.R2);

fprintf('\nVALIDATION:\n');

fprintf('MAE  : %.4f kW\n', ...
    validationMetrics.MAE);

fprintf('RMSE : %.4f kW\n', ...
    validationMetrics.RMSE);

fprintf('MAPE : %.4f %%\n', ...
    validationMetrics.MAPE);

fprintf('R²   : %.4f\n', ...
    validationMetrics.R2);

fprintf('\nTESTING:\n');

fprintf('MAE  : %.4f kW\n', ...
    testMetrics.MAE);

fprintf('RMSE : %.4f kW\n', ...
    testMetrics.RMSE);

fprintf('MAPE : %.4f %%\n', ...
    testMetrics.MAPE);

fprintf('R²   : %.4f\n', ...
    testMetrics.R2);

%% Plot training performance

figure;

plotperform(tr);

title('ANN V3 Training Performance');

%% Actual vs predicted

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

%% Prediction error

testError = YTest - YPredTest;

figure;

plot(timeTest,testError);

grid on;

xlabel('Time');

ylabel('Prediction Error (kW)');

title('ANN V3 - Test Prediction Error');

%% Save model

modelFile = fullfile( ...
    modelFolder, ...
    'industrial_load_ann_v3.mat');

save(modelFile, ...
    'net', ...
    'tr', ...
    'trainMetrics', ...
    'validationMetrics', ...
    'testMetrics', ...
    'YPredTrain', ...
    'YPredValidation', ...
    'YPredTest');

%% Save test predictions

resultFolder = fullfile( ...
    projectRoot, ...
    'results');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

predictionTable = table( ...
    timeTest, ...
    YTest, ...
    YPredTest, ...
    testError, ...
    'VariableNames', ...
    {'Time', ...
     'ActualLoad_kW', ...
     'PredictedLoad_kW', ...
     'Error_kW'});

predictionFile = fullfile( ...
    resultFolder, ...
    'ann_v3_test_predictions.csv');

writetable(predictionTable,predictionFile);

%% Final message

fprintf('\n=============================================\n');
fprintf(' ANN V3 MODEL READY\n');
fprintf('=============================================\n');

fprintf('\nModel saved to:\n');

fprintf('%s\n',modelFile);

fprintf('\nPrediction results saved to:\n');

fprintf('%s\n',predictionFile);

fprintf('\n=============================================\n');