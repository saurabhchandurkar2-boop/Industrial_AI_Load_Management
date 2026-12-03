%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% ANN V3 Worst Error Investigation

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' ANN V3 WORST ERROR INVESTIGATION\n');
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
    error('ANN V3 model was not found.');
end

if ~isfile(dataFile)
    error('ANN V3 dataset was not found.');
end

if ~isfile(originalDataFile)
    error('Industrial Dataset V2 was not found.');
end

%% Load model and dataset

load(modelFile);
load(dataFile);

originalData = readtable(originalDataFile);

originalData = sortrows(originalData,'time');

fprintf('\nModel and prepared dataset loaded.\n');

%% Generate test predictions

YPredTest = net(XTest')';

predictionError = YTest - YPredTest;

absoluteError = abs(predictionError);

percentageError = ...
    absoluteError ./ max(abs(YTest),1e-6) * 100;

%% Sort errors

[sortedError,sortIndex] = ...
    sort(absoluteError,'descend');

numberToDisplay = min(10,length(sortIndex));

%% Display top 10 worst predictions

fprintf('\n=============================================\n');
fprintf(' TOP 10 WORST PREDICTIONS\n');
fprintf('=============================================\n');

fprintf('\nTime                 Actual(kW)     Predicted(kW)  Error(kW)      Error(%%)\n');

fprintf('--------------------------------------------------------------------------------\n');

for i = 1:numberToDisplay

    index = sortIndex(i);

    fprintf('%s     %10.2f     %12.2f     %10.2f     %10.2f\n', ...
        datestr(timeTest(index),'yyyy-mm-dd HH:MM'), ...
        YTest(index), ...
        YPredTest(index), ...
        predictionError(index), ...
        percentageError(index));

end

%% Maximum error

worstIndex = sortIndex(1);

fprintf('\n=============================================\n');
fprintf(' MAXIMUM ERROR ANALYSIS\n');
fprintf('=============================================\n');

fprintf('\nTime             : %s\n', ...
    datestr(timeTest(worstIndex),'yyyy-mm-dd HH:MM'));

fprintf('Actual Load      : %.2f kW\n', ...
    YTest(worstIndex));

fprintf('Predicted Load   : %.2f kW\n', ...
    YPredTest(worstIndex));

fprintf('Prediction Error : %.2f kW\n', ...
    predictionError(worstIndex));

fprintf('Absolute Error   : %.2f kW\n', ...
    absoluteError(worstIndex));

fprintf('Percentage Error : %.2f %%\n', ...
    percentageError(worstIndex));

%% Find corresponding original dataset record

[~,originalIndex] = ...
    min(abs(originalData.time-timeTest(worstIndex)));

%% Operating condition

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

%% Compare recent load history

fprintf('\n=============================================\n');
fprintf(' LOAD HISTORY AROUND MAXIMUM ERROR\n');
fprintf('=============================================\n');

historyIndex = max(1,originalIndex-4): ...
              min(height(originalData),originalIndex+1);

fprintf('\nTime                 Plant Load (kW)\n');
fprintf('--------------------------------------\n');

for i = historyIndex

    fprintf('%s     %10.2f\n', ...
        datestr(originalData.time(i),'yyyy-mm-dd HH:MM'), ...
        originalData.activePower(i));

end

%% Worst-error table

worstRows = sortIndex(1:numberToDisplay);

worstTable = table( ...
    timeTest(worstRows), ...
    YTest(worstRows), ...
    YPredTest(worstRows), ...
    predictionError(worstRows), ...
    percentageError(worstRows), ...
    'VariableNames', ...
    {'Time', ...
     'ActualLoad_kW', ...
     'PredictedLoad_kW', ...
     'Error_kW', ...
     'ErrorPercent'});

worstFile = fullfile( ...
    resultFolder, ...
    'ann_v3_worst_errors.csv');

writetable(worstTable,worstFile);

%% Plot worst errors

figure;

bar(absoluteError(sortIndex(1:numberToDisplay)));

grid on;

xlabel('Worst Prediction Rank');

ylabel('Absolute Error (kW)');

title('ANN V3 - Top 10 Worst Prediction Errors');

%% Final message

fprintf('\n=============================================\n');
fprintf(' WORST ERROR INVESTIGATION COMPLETE\n');
fprintf('=============================================\n');

fprintf('\nWorst-error table saved to:\n');

fprintf('%s\n',worstFile);

fprintf('\n=============================================\n');