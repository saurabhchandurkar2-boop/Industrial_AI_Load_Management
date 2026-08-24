%% ANN V5 WORST ERROR INVESTIGATION
% Uses the exact normalization procedure from train_ann_model_v5.m

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' ANN V5 WORST ERROR INVESTIGATION\n');
fprintf('=============================================\n');

%% Project paths

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

modelFile = fullfile( ...
    projectRoot, ...
    'models', ...
    'industrial_load_ann_v5.mat');

datasetFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v5.mat');

resultFolder = fullfile( ...
    projectRoot, ...
    'results');

%% Check files

if ~isfile(modelFile)
    error('ANN V5 model was not found.');
end

if ~isfile(datasetFile)
    error('ANN V5 dataset was not found.');
end

%% Load model and dataset

load(modelFile,'net','PS','YPS');

load(datasetFile, ...
    'XTest', ...
    'YTest', ...
    'timeTest');

fprintf('\nModel and prepared dataset loaded.\n');

%% Prepare test data exactly like training

XTestANN = XTest';

YTestANN = YTest';

%% Apply SAME input normalization used during training

XTestNorm = ...
    mapminmax('apply',XTestANN,PS);

%% Generate normalized prediction

testPredictionNorm = ...
    net(XTestNorm);

%% Reverse target normalization

testPrediction = ...
    mapminmax('reverse', ...
    testPredictionNorm,YPS)';

%% Make sure vectors are columns

YTest = YTest(:);

testPrediction = testPrediction(:);

timeTest = timeTest(:);

%% Calculate errors

predictionError = ...
    YTest - testPrediction;

absoluteError = ...
    abs(predictionError);

percentageError = ...
    absoluteError ./ ...
    max(abs(YTest),1e-6) * 100;

%% Sort errors

[~,sortIndex] = ...
    sort(absoluteError,'descend');

topN = min(10,length(sortIndex));

worstIndex = ...
    sortIndex(1:topN);

%% Display top 10

fprintf('\n=============================================\n');
fprintf(' TOP 10 WORST PREDICTIONS\n');
fprintf('=============================================\n');

fprintf('\n');

fprintf('Time                 Actual(kW)     Predicted(kW)  Error(kW)      Error(%%)\n');

fprintf('--------------------------------------------------------------------------------\n');

for i = 1:topN

    idx = worstIndex(i);

    fprintf('%s     %10.2f       %10.2f      %10.2f      %10.2f\n', ...
        datestr(timeTest(idx),'yyyy-mm-dd HH:MM'), ...
        YTest(idx), ...
        testPrediction(idx), ...
        predictionError(idx), ...
        percentageError(idx));

end

%% Maximum error

idx = worstIndex(1);

fprintf('\n=============================================\n');
fprintf(' MAXIMUM ERROR ANALYSIS\n');
fprintf('=============================================\n');

fprintf('\n');

fprintf('Time             : %s\n', ...
    datestr(timeTest(idx),'yyyy-mm-dd HH:MM'));

fprintf('Actual Load      : %.2f kW\n', ...
    YTest(idx));

fprintf('Predicted Load   : %.2f kW\n', ...
    testPrediction(idx));

fprintf('Prediction Error : %.2f kW\n', ...
    predictionError(idx));

fprintf('Absolute Error   : %.2f kW\n', ...
    absoluteError(idx));

fprintf('Percentage Error : %.2f %%\n', ...
    percentageError(idx));

%% Save worst-error table

worstTime = timeTest(worstIndex);

worstActual = YTest(worstIndex);

worstPredicted = ...
    testPrediction(worstIndex);

worstError = ...
    predictionError(worstIndex);

worstAbsoluteError = ...
    absoluteError(worstIndex);

worstPercentageError = ...
    percentageError(worstIndex);

rank = (1:topN)';

worstErrorTable = table( ...
    rank, ...
    worstTime, ...
    worstActual, ...
    worstPredicted, ...
    worstError, ...
    worstAbsoluteError, ...
    worstPercentageError, ...
    'VariableNames', ...
    {'Rank', ...
     'Time', ...
     'ActualLoad_kW', ...
     'PredictedLoad_kW', ...
     'Error_kW', ...
     'AbsoluteError_kW', ...
     'ErrorPercent'});

outputFile = fullfile( ...
    resultFolder, ...
    'ann_v5_worst_errors.csv');

writetable( ...
    worstErrorTable, ...
    outputFile);

%% Plot actual vs predicted

figure;

plot(timeTest,YTest);

hold on;

plot(timeTest,testPrediction);

grid on;

xlabel('Time');

ylabel('Plant Load (kW)');

title('ANN V5 - Actual vs Predicted Load');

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

title('ANN V5 Prediction Error');

%% Final message

fprintf('\n=============================================\n');
fprintf(' WORST ERROR INVESTIGATION COMPLETE\n');
fprintf('=============================================\n');

fprintf('\nWorst-error table saved to:\n');

fprintf('%s\n',outputFile);

fprintf('\n=============================================\n');