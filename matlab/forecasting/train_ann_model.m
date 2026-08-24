%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% ANN Training Module
% 1-Hour Ahead Industrial Load Forecasting

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' INDUSTRIAL ANN MODEL TRAINING\n');
fprintf('=============================================\n');

%% Project paths

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

trainingDataFile = fullfile( ...
    projectRoot, ...
    'models', ...
    'ann_training_data.mat');

modelFolder = fullfile( ...
    projectRoot, ...
    'models');

resultsFolder = fullfile( ...
    projectRoot, ...
    'results', ...
    'predictions');

if ~exist(resultsFolder,'dir')
    mkdir(resultsFolder);
end

%% Check training data

if ~isfile(trainingDataFile)

    error('ANN training data not found.');

end

%% Load ANN data

load(trainingDataFile);

fprintf('\nANN training data loaded successfully.\n');

fprintf('Training samples   : %d\n',size(XTrainNorm,1));
fprintf('Validation samples : %d\n',size(XValidationNorm,1));
fprintf('Testing samples    : %d\n',size(XTestNorm,1));
fprintf('Input features     : %d\n',size(XTrainNorm,2));

%% Convert data format
% MATLAB feedforward networks use:
% columns = samples
% rows = features

XTrainANN = XTrainNorm';

YTrainANN = YTrainNorm';

XValidationANN = XValidationNorm';

YValidationANN = YValidationNorm';

XTestANN = XTestNorm';

YTestANN = YTestNorm';

%% Create ANN

fprintf('\nCreating ANN architecture...\n');

hiddenLayerSize = [32 16];

net = fitnet(hiddenLayerSize,'trainscg');

%% Configure data division manually

net.divideFcn = 'divideind';

trainCount = size(XTrainANN,2);

validationCount = size(XValidationANN,2);

testCount = size(XTestANN,2);

allX = [XTrainANN XValidationANN XTestANN];

allY = [YTrainANN YValidationANN YTestANN];

trainInd = 1:trainCount;

validationInd = ...
    trainCount + (1:validationCount);

testInd = ...
    trainCount + validationCount + ...
    (1:testCount);

net.divideParam.trainInd = trainInd;

net.divideParam.valInd = validationInd;

net.divideParam.testInd = testInd;

%% Network configuration

net.inputs{1}.processFcns = {};

net.outputs{2}.processFcns = {};

net.trainParam.epochs = 300;

net.trainParam.max_fail = 20;

net.trainParam.min_grad = 1e-7;

%% Training settings

fprintf('\nANN architecture:\n');

fprintf('Input neurons  : %d\n',size(XTrainANN,1));

fprintf('Hidden layer 1 : 32 neurons\n');

fprintf('Hidden layer 2 : 16 neurons\n');

fprintf('Output neurons : 1\n');

fprintf('\nTraining ANN...\n');

%% Train network

[net,tr] = train(net,allX,allY);

fprintf('\nANN training completed.\n');

%% Predictions

YTrainPredNorm = net(XTrainANN);

YValidationPredNorm = net(XValidationANN);

YTestPredNorm = net(XTestANN);

%% Convert predictions back to kW

YTrainPred = ...
    YTrainPredNorm' .* preprocessingParams.YRange ...
    + preprocessingParams.YMin;

YValidationPred = ...
    YValidationPredNorm' .* preprocessingParams.YRange ...
    + preprocessingParams.YMin;

YTestPred = ...
    YTestPredNorm' .* preprocessingParams.YRange ...
    + preprocessingParams.YMin;

%% Calculate performance metrics

% Training

trainError = YTrainPred - YTrain;

validationError = ...
    YValidationPred - YValidation;

testError = YTestPred - YTest;

%% MAE

MAE_Train = mean(abs(trainError));

MAE_Validation = mean(abs(validationError));

MAE_Test = mean(abs(testError));

%% RMSE

RMSE_Train = sqrt(mean(trainError.^2));

RMSE_Validation = ...
    sqrt(mean(validationError.^2));

RMSE_Test = sqrt(mean(testError.^2));

%% MAPE

MAPE_Train = ...
    mean(abs(trainError ./ max(abs(YTrain),1))) * 100;

MAPE_Validation = ...
    mean(abs(validationError ./ ...
    max(abs(YValidation),1))) * 100;

MAPE_Test = ...
    mean(abs(testError ./ max(abs(YTest),1))) * 100;

%% R-squared

SSresTrain = sum((YTrain - YTrainPred).^2);

SStotTrain = ...
    sum((YTrain - mean(YTrain)).^2);

R2_Train = 1 - SSresTrain/SStotTrain;

SSresValidation = ...
    sum((YValidation - YValidationPred).^2);

SStotValidation = ...
    sum((YValidation - mean(YValidation)).^2);

R2_Validation = ...
    1 - SSresValidation/SStotValidation;

SSresTest = ...
    sum((YTest - YTestPred).^2);

SStotTest = ...
    sum((YTest - mean(YTest)).^2);

R2_Test = ...
    1 - SSresTest/SStotTest;

%% Display performance

fprintf('\n=============================================\n');
fprintf(' ANN PERFORMANCE\n');
fprintf('=============================================\n');

fprintf('\nTRAINING:\n');

fprintf('MAE  = %.4f kW\n',MAE_Train);

fprintf('RMSE = %.4f kW\n',RMSE_Train);

fprintf('MAPE = %.2f %%\n',MAPE_Train);

fprintf('R²   = %.4f\n',R2_Train);

fprintf('\nVALIDATION:\n');

fprintf('MAE  = %.4f kW\n',MAE_Validation);

fprintf('RMSE = %.4f kW\n',RMSE_Validation);

fprintf('MAPE = %.2f %%\n',MAPE_Validation);

fprintf('R²   = %.4f\n',R2_Validation);

fprintf('\nTEST:\n');

fprintf('MAE  = %.4f kW\n',MAE_Test);

fprintf('RMSE = %.4f kW\n',RMSE_Test);

fprintf('MAPE = %.2f %%\n',MAPE_Test);

fprintf('R²   = %.4f\n',R2_Test);

%% Actual vs predicted - Test data

figure;

plot(YTest,'LineWidth',1);

hold on;

plot(YTestPred,'LineWidth',1);

grid on;

xlabel('Test Sample');

ylabel('Electrical Load (kW)');

title('ANN: Actual vs Predicted Industrial Load');

legend('Actual','Predicted');

%% Prediction error

figure;

plot(testError);

grid on;

xlabel('Test Sample');

ylabel('Prediction Error (kW)');

title('ANN Prediction Error');

%% Regression plot

figure;

scatter(YTest,YTestPred,10,'filled');

hold on;

minimumValue = min([YTest;YTestPred]);

maximumValue = max([YTest;YTestPred]);

plot( ...
    [minimumValue maximumValue], ...
    [minimumValue maximumValue], ...
    'LineWidth',1.5);

grid on;

xlabel('Actual Load (kW)');

ylabel('Predicted Load (kW)');

title('ANN Regression - Test Dataset');

%% Training performance

figure;

plotperform(tr);

%% Save trained model

modelFile = fullfile( ...
    modelFolder, ...
    'industrial_ann_model.mat');

save(modelFile, ...
    'net', ...
    'tr', ...
    'preprocessingParams', ...
    'MAE_Train', ...
    'RMSE_Train', ...
    'MAPE_Train', ...
    'R2_Train', ...
    'MAE_Validation', ...
    'RMSE_Validation', ...
    'MAPE_Validation', ...
    'R2_Validation', ...
    'MAE_Test', ...
    'RMSE_Test', ...
    'MAPE_Test', ...
    'R2_Test');

fprintf('\nTrained ANN saved to:\n');

fprintf('%s\n',modelFile);

%% Save test predictions

predictionTable = table( ...
    YTest, ...
    YTestPred, ...
    testError, ...
    'VariableNames', ...
    {'ActualLoad_kW', ...
     'PredictedLoad_kW', ...
     'Error_kW'});

predictionFile = fullfile( ...
    resultsFolder, ...
    'ann_test_predictions.csv');

writetable(predictionTable,predictionFile);

fprintf('\nTest predictions saved to:\n');

fprintf('%s\n',predictionFile);

%% Final message

fprintf('\n=============================================\n');
fprintf(' INDUSTRIAL ANN MODEL READY\n');
fprintf('=============================================\n');