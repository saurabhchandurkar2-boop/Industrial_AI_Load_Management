%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% ANN V5 Training
% Anomaly-aware + transition-aware + machine-aware model

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' ANN MODEL TRAINING - DATASET V5\n');
fprintf('=============================================\n');

%% Project paths

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

dataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v5.mat');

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

%% Load dataset

if ~isfile(dataFile)
    error('ANN Dataset V5 was not found.');
end

load(dataFile);

fprintf('\nANN dataset V5 loaded successfully.\n');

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

%% Normalize input data

[XTrainNorm,PS] = mapminmax(XTrainANN);

XValidationNorm = ...
    mapminmax('apply',XValidationANN,PS);

XTestNorm = ...
    mapminmax('apply',XTestANN,PS);

%% Normalize target

[YTrainNorm,YPS] = ...
    mapminmax(YTrainANN);

YValidationNorm = ...
    mapminmax('apply',YValidationANN,YPS);

YTestNorm = ...
    mapminmax('apply',YTestANN,YPS);

%% Create neural network

fprintf('\nCreating anomaly-aware neural network...\n');

hiddenLayerSize = [32 16 8];

net = fitnet(hiddenLayerSize,'trainscg');

%% Network configuration

net.layers{1}.transferFcn = 'tansig';

net.layers{2}.transferFcn = 'tansig';

net.layers{3}.transferFcn = 'tansig';

net.layers{4}.transferFcn = 'purelin';

%% Training parameters

net.trainParam.epochs = 1000;

net.trainParam.goal = 1e-5;

net.trainParam.min_grad = 1e-7;

net.trainParam.max_fail = 20;

net.trainParam.showWindow = true;

net.trainParam.showCommandLine = true;

%% Use predefined data splits

net.divideFcn = 'divideind';

net.divideParam.trainInd = ...
    1:size(XTrainNorm,2);

net.divideParam.valInd = ...
    size(XTrainNorm,2) + ...
    (1:size(XValidationNorm,2));

%% Combine training and validation data

XCombined = ...
    [XTrainNorm XValidationNorm];

YCombined = ...
    [YTrainNorm YValidationNorm];

%% Correct validation indices

validationStart = size(XTrainNorm,2) + 1;

validationEnd = ...
    validationStart + size(XValidationNorm,2) - 1;

net.divideParam.trainInd = ...
    1:size(XTrainNorm,2);

net.divideParam.valInd = ...
    validationStart:validationEnd;

net.divideParam.testInd = [];

%% Start training

fprintf('\n=============================================\n');
fprintf(' STARTING ANN V5 TRAINING\n');
fprintf('=============================================\n');

[net,tr] = train( ...
    net, ...
    XCombined, ...
    YCombined);

fprintf('\nANN V5 training completed.\n');

%% Predictions

trainPredictionNorm = ...
    net(XTrainNorm);

validationPredictionNorm = ...
    net(XValidationNorm);

testPredictionNorm = ...
    net(XTestNorm);

%% Convert predictions back to kW

trainPrediction = ...
    mapminmax('reverse', ...
    trainPredictionNorm,YPS)';

validationPrediction = ...
    mapminmax('reverse', ...
    validationPredictionNorm,YPS)';

testPrediction = ...
    mapminmax('reverse', ...
    testPredictionNorm,YPS)';

%% Performance function

calculateMetrics = @(actual,predicted) struct( ...
    'MAE',mean(abs(actual-predicted)), ...
    'RMSE',sqrt(mean((actual-predicted).^2)), ...
    'MAPE',mean(abs((actual-predicted) ./ ...
        max(abs(actual),1e-6)))*100, ...
    'R2',1-sum((actual-predicted).^2) / ...
        sum((actual-mean(actual)).^2));

%% Calculate metrics

trainMetrics = ...
    calculateMetrics(YTrain,trainPrediction);

validationMetrics = ...
    calculateMetrics(YValidation,validationPrediction);

testMetrics = ...
    calculateMetrics(YTest,testPrediction);

%% Display results

fprintf('\n=============================================\n');
fprintf(' ANN V5 PERFORMANCE RESULTS\n');
fprintf('=============================================\n');

fprintf('\nTRAINING:\n');

fprintf('MAE  : %.4f kW\n',trainMetrics.MAE);

fprintf('RMSE : %.4f kW\n',trainMetrics.RMSE);

fprintf('MAPE : %.4f %%\n',trainMetrics.MAPE);

fprintf('R²   : %.4f\n',trainMetrics.R2);

fprintf('\nVALIDATION:\n');

fprintf('MAE  : %.4f kW\n',validationMetrics.MAE);

fprintf('RMSE : %.4f kW\n',validationMetrics.RMSE);

fprintf('MAPE : %.4f %%\n',validationMetrics.MAPE);

fprintf('R²   : %.4f\n',validationMetrics.R2);

fprintf('\nTESTING:\n');

fprintf('MAE  : %.4f kW\n',testMetrics.MAE);

fprintf('RMSE : %.4f kW\n',testMetrics.RMSE);

fprintf('MAPE : %.4f %%\n',testMetrics.MAPE);

fprintf('R²   : %.4f\n',testMetrics.R2);

%% Save model

modelFile = fullfile( ...
    modelFolder, ...
    'industrial_load_ann_v5.mat');

save(modelFile, ...
    'net', ...
    'tr', ...
    'PS', ...
    'YPS', ...
    'trainMetrics', ...
    'validationMetrics', ...
    'testMetrics');

%% Save predictions

predictionTable = table( ...
    timeTest, ...
    YTest, ...
    testPrediction, ...
    YTest-testPrediction, ...
    abs(YTest-testPrediction), ...
    'VariableNames', ...
    {'Time', ...
     'ActualLoad_kW', ...
     'PredictedLoad_kW', ...
     'Error_kW', ...
     'AbsoluteError_kW'});

predictionFile = fullfile( ...
    resultFolder, ...
    'ann_v5_test_predictions.csv');

writetable(predictionTable,predictionFile);

%% Plot actual vs predicted

figure;

plot(timeTest,YTest);

hold on;

plot(timeTest,testPrediction);

grid on;

xlabel('Time');

ylabel('Plant Load (kW)');

title('ANN V5 - Actual vs Predicted Plant Load');

legend( ...
    'Actual Load', ...
    'Predicted Load', ...
    'Location','best');

%% Plot prediction error

figure;

plot(timeTest,YTest-testPrediction);

grid on;

xlabel('Time');

ylabel('Prediction Error (kW)');

title('ANN V5 Prediction Error');

%% Final message

fprintf('\n=============================================\n');
fprintf(' ANN V5 MODEL READY\n');
fprintf('=============================================\n');

fprintf('\nModel saved to:\n');

fprintf('%s\n',modelFile);

fprintf('\nPrediction results saved to:\n');

fprintf('%s\n',predictionFile);

fprintf('\n=============================================\n');