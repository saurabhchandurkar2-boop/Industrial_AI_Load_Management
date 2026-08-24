%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% ANN V4 Worst Error Investigation
% Transition-aware error analysis

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' ANN V4 WORST ERROR INVESTIGATION\n');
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

%% Load model and dataset

if ~isfile(modelFile)
    error('ANN V4 model was not found.');
end

if ~isfile(dataFile)
    error('ANN V4 dataset was not found.');
end

load(modelFile);
load(dataFile);

fprintf('\nModel and prepared dataset loaded.\n');

%% Test predictions

XTestANN = XTest';

YPredTest = net(XTestANN)';

%% Errors

predictionError = ...
    YTest - YPredTest;

absoluteError = ...
    abs(predictionError);

percentageError = ...
    absoluteError ./ max(abs(YTest),1e-6)*100;

%% Top 10 worst predictions

[sortedError,sortedIndex] = ...
    sort(absoluteError,'descend');

numberToDisplay = ...
    min(10,length(sortedIndex));

fprintf('\n=============================================\n');
fprintf(' TOP 10 WORST PREDICTIONS\n');
fprintf('=============================================\n');

fprintf('\nTime                 Actual(kW)     Predicted(kW)  Error(kW)      Error(%%)\n');

fprintf('--------------------------------------------------------------------------------\n');

for i = 1:numberToDisplay

    index = sortedIndex(i);

    fprintf('%s     %10.2f       %10.2f       %10.2f       %10.2f\n', ...
        datestr(timeTest(index),'yyyy-mm-dd HH:MM'), ...
        YTest(index), ...
        YPredTest(index), ...
        predictionError(index), ...
        percentageError(index));

end

%% Maximum error

worstIndex = sortedIndex(1);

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

%% Load original dataset

datasetFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'simulated', ...
    'industrial_electrical_dataset_v2.csv');

data = readtable(datasetFile);

%% Match timestamp

worstTime = timeTest(worstIndex);

rowIndex = ...
    find(data.time == worstTime,1);

if isempty(rowIndex)

    % V4 target is next 15-minute load.
    % Therefore use the row immediately before target time.

    previousIndex = ...
        find(data.time < worstTime,1,'last');

    rowIndex = previousIndex;

end

%% Operating condition

fprintf('\n=============================================\n');
fprintf(' OPERATING CONDITION AT MAXIMUM ERROR\n');
fprintf('=============================================\n');

fprintf('\nTemperature       : %.2f °C\n', ...
    data.temperature(rowIndex));

fprintf('Production Load   : %.2f %%\n', ...
    data.productionLoad(rowIndex));

fprintf('Motor Line 1      : %.2f kW\n', ...
    data.Motor_Line_1_kW(rowIndex));

fprintf('Motor Line 2      : %.2f kW\n', ...
    data.Motor_Line_2_kW(rowIndex));

fprintf('Compressor        : %.2f kW\n', ...
    data.Compressor_1_kW(rowIndex));

fprintf('Pump              : %.2f kW\n', ...
    data.Pump_1_kW(rowIndex));

fprintf('HVAC              : %.2f kW\n', ...
    data.HVAC_System_kW(rowIndex));

fprintf('Lighting          : %.2f kW\n', ...
    data.Lighting_System_kW(rowIndex));

fprintf('Power Factor      : %.3f\n', ...
    data.powerFactor(rowIndex));

fprintf('Voltage L1        : %.2f V\n', ...
    data.voltageL1(rowIndex));

fprintf('Voltage L2        : %.2f V\n', ...
    data.voltageL2(rowIndex));

fprintf('Voltage L3        : %.2f V\n', ...
    data.voltageL3(rowIndex));

fprintf('Active Machines   : %d\n', ...
    data.activeMachineCount(rowIndex));

fprintf('Anomaly Flag      : %d\n', ...
    data.anomalyFlag(rowIndex));

fprintf('Anomaly Type      : %s\n', ...
    string(data.anomalyType(rowIndex)));

%% Transition information

fprintf('\n=============================================\n');
fprintf(' TRANSITION INFORMATION\n');
fprintf('=============================================\n');

if rowIndex > 1

    previousLoad = ...
        data.activePower(rowIndex-1);

    currentLoad = ...
        data.activePower(rowIndex);

    loadChange = ...
        currentLoad-previousLoad;

    fprintf('\nPrevious Load     : %.2f kW\n', ...
        previousLoad);

    fprintf('Current Load      : %.2f kW\n', ...
        currentLoad);

    fprintf('Load Change       : %.2f kW\n', ...
        loadChange);

end

%% Load history

fprintf('\n=============================================\n');
fprintf(' LOAD HISTORY AROUND MAXIMUM ERROR\n');
fprintf('=============================================\n');

fprintf('\nTime                 Plant Load (kW)\n');

fprintf('--------------------------------------\n');

historyStart = max(1,rowIndex-4);

historyEnd = min(height(data),rowIndex+4);

for i = historyStart:historyEnd

    fprintf('%s         %10.2f\n', ...
        datestr(data.time(i),'yyyy-mm-dd HH:MM'), ...
        data.activePower(i));

end

%% Create worst-error table

worstCount = min(20,length(sortedIndex));

worstIndices = sortedIndex(1:worstCount);

worstTable = table( ...
    timeTest(worstIndices), ...
    YTest(worstIndices), ...
    YPredTest(worstIndices), ...
    predictionError(worstIndices), ...
    percentageError(worstIndices), ...
    'VariableNames', ...
    {'Time', ...
     'ActualLoad_kW', ...
     'PredictedLoad_kW', ...
     'Error_kW', ...
     'ErrorPercent'});

worstFile = fullfile( ...
    resultFolder, ...
    'ann_v4_worst_errors.csv');

writetable(worstTable,worstFile);

%% Plot worst errors

figure;

bar(absoluteError(sortedIndex(1:numberToDisplay)));

grid on;

xlabel('Worst Prediction Rank');

ylabel('Absolute Error (kW)');

title('ANN V4 - Top 10 Prediction Errors');

%% Plot actual vs predicted

figure;

plot(timeTest,YTest);

hold on;

plot(timeTest,YPredTest);

grid on;

xlabel('Time');

ylabel('Plant Load (kW)');

title('ANN V4 - Actual vs Predicted');

legend( ...
    'Actual Load', ...
    'Predicted Load', ...
    'Location','best');

%% Final message

fprintf('\n=============================================\n');
fprintf(' WORST ERROR INVESTIGATION COMPLETE\n');
fprintf('=============================================\n');

fprintf('\nWorst-error table saved to:\n');

fprintf('%s\n',worstFile);

fprintf('\n=============================================\n');