%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% ANN V2 - Worst Prediction Error Investigation

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' ANN V2 WORST ERROR INVESTIGATION\n');
fprintf('=============================================\n');

%% Project paths

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

modelFile = fullfile( ...
    projectRoot, ...
    'models', ...
    'industrial_load_ann_v2.mat');

dataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v2.mat');

originalDataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'simulated', ...
    'industrial_electrical_dataset_v2.csv');

%% Check files

if ~isfile(modelFile)
    error('ANN V2 model was not found.');
end

if ~isfile(dataFile)
    error('ANN V2 prepared dataset was not found.');
end

if ~isfile(originalDataFile)
    error('Original V2 dataset was not found.');
end

%% Load model and prepared data

load(modelFile);
load(dataFile);

fprintf('\nModel and prepared dataset loaded.\n');

%% Generate test predictions

YPredTest = net(XTest')';

predictionError = YTest - YPredTest;

absoluteError = abs(predictionError);

percentageError = ...
    absoluteError ./ max(abs(YTest),1e-6) * 100;

%% Load original V2 dataset

originalData = readtable(originalDataFile);

originalData = sortrows(originalData,'time');

%% Find worst errors

[sortedErrors, sortedIndex] = ...
    sort(absoluteError,'descend');

numberToDisplay = min(10,length(sortedIndex));

worstIndex = sortedIndex(1:numberToDisplay);

%% Display worst predictions

fprintf('\n=============================================\n');
fprintf(' TOP %d WORST PREDICTIONS\n',numberToDisplay);
fprintf('=============================================\n');

fprintf('\n');

fprintf('%-20s %-14s %-14s %-14s %-12s\n', ...
    'Time', ...
    'Actual(kW)', ...
    'Predicted(kW)', ...
    'Error(kW)', ...
    'Error(%)');

fprintf('%s\n',repmat('-',1,80));

for i = 1:numberToDisplay

    index = worstIndex(i);

    fprintf('%-20s %-14.2f %-14.2f %-14.2f %-12.2f\n', ...
        datestr(timeTest(index),'yyyy-mm-dd HH:MM'), ...
        YTest(index), ...
        YPredTest(index), ...
        predictionError(index), ...
        percentageError(index));

end

%% Find maximum error

maxErrorIndex = worstIndex(1);

maxErrorTime = timeTest(maxErrorIndex);

fprintf('\n=============================================\n');
fprintf(' MAXIMUM ERROR ANALYSIS\n');
fprintf('=============================================\n');

fprintf('\nTime             : %s\n', ...
    datestr(maxErrorTime,'yyyy-mm-dd HH:MM'));

fprintf('Actual Load      : %.2f kW\n', ...
    YTest(maxErrorIndex));

fprintf('Predicted Load   : %.2f kW\n', ...
    YPredTest(maxErrorIndex));

fprintf('Prediction Error : %.2f kW\n', ...
    predictionError(maxErrorIndex));

fprintf('Absolute Error   : %.2f kW\n', ...
    absoluteError(maxErrorIndex));

fprintf('Percentage Error : %.2f %%\n', ...
    percentageError(maxErrorIndex));

%% Find corresponding original dataset row

originalIndex = ...
    find(originalData.time == maxErrorTime,1);

if ~isempty(originalIndex)

    fprintf('\n=============================================\n');
    fprintf(' OPERATING CONDITION AT MAXIMUM ERROR\n');
    fprintf('=============================================\n');

    fprintf('\nTemperature       : %.2f °C\n', ...
        originalData.temperature(originalIndex));

    fprintf('Production Load   : %.2f %%\n', ...
        originalData.productionLoad(originalIndex));

    fprintf('Motor Line 1      : %.2f kW\n', ...
        originalData.Motor_Line_1_kW(originalIndex));

    fprintf('Motor Line 2      : %.2f kW\n', ...
        originalData.Motor_Line_2_kW(originalIndex));

    fprintf('Compressor        : %.2f kW\n', ...
        originalData.Compressor_1_kW(originalIndex));

    fprintf('Pump              : %.2f kW\n', ...
        originalData.Pump_1_kW(originalIndex));

    fprintf('HVAC              : %.2f kW\n', ...
        originalData.HVAC_System_kW(originalIndex));

    fprintf('Lighting          : %.2f kW\n', ...
        originalData.Lighting_System_kW(originalIndex));

    fprintf('Power Factor      : %.3f\n', ...
        originalData.powerFactor(originalIndex));

    fprintf('Voltage L1        : %.2f V\n', ...
        originalData.voltageL1(originalIndex));

    fprintf('Voltage L2        : %.2f V\n', ...
        originalData.voltageL2(originalIndex));

    fprintf('Voltage L3        : %.2f V\n', ...
        originalData.voltageL3(originalIndex));

    fprintf('Active Machines   : %d\n', ...
        originalData.activeMachineCount(originalIndex));

    fprintf('Anomaly Flag      : %d\n', ...
        originalData.anomalyFlag(originalIndex));

    fprintf('Anomaly Type      : %s\n', ...
        string(originalData.anomalyType(originalIndex)));

end

%% Create worst-error table

worstErrorTable = table( ...
    timeTest(worstIndex), ...
    YTest(worstIndex), ...
    YPredTest(worstIndex), ...
    predictionError(worstIndex), ...
    percentageError(worstIndex), ...
    'VariableNames', ...
    {'Time', ...
     'ActualLoad_kW', ...
     'PredictedLoad_kW', ...
     'Error_kW', ...
     'ErrorPercent'});

%% Save worst-error table

outputFile = fullfile( ...
    projectRoot, ...
    'results', ...
    'ann_v2_worst_errors.csv');

writetable(worstErrorTable,outputFile);

fprintf('\n=============================================\n');
fprintf(' WORST ERROR ANALYSIS COMPLETE\n');
fprintf('=============================================\n');

fprintf('\nWorst-error table saved to:\n');

fprintf('%s\n',outputFile);