%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% ANN Dataset V5 Preparation
% Anomaly-aware + transition-aware + machine-aware forecasting

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' ANN DATA PREPARATION - DATASET V5\n');
fprintf('=============================================\n');

%% Project paths

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

inputFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'simulated', ...
    'industrial_electrical_dataset_v2.csv');

outputFolder = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed');

if ~exist(outputFolder,'dir')
    mkdir(outputFolder);
end

%% Load dataset

if ~isfile(inputFile)
    error('Dataset V2 was not found.');
end

data = readtable(inputFile);

fprintf('\nDataset V2 loaded successfully.\n');
fprintf('Original records: %d\n',height(data));

%% Sort by time

data = sortrows(data,'time');

%% Target: next 15-minute plant load

futureLoad = [data.activePower(2:end); NaN];

%% Recent load history

loadLag1 = [NaN; data.activePower(1:end-1)];

loadLag2 = [NaN; NaN; data.activePower(1:end-2)];

loadLag3 = [NaN; NaN; NaN; data.activePower(1:end-3)];

loadLag4 = [NaN; NaN; NaN; NaN; data.activePower(1:end-4)];

%% Load changes

loadChange1 = data.activePower - loadLag1;

loadChange2 = loadLag1 - loadLag2;

loadChange3 = loadLag2 - loadLag3;

%% Rolling load statistics

rollingMean4 = movmean(data.activePower,[3 0], ...
    'omitnan');

rollingStd4 = movstd(data.activePower,[3 0], ...
    'omitnan');

rollingMean8 = movmean(data.activePower,[7 0], ...
    'omitnan');

rollingStd8 = movstd(data.activePower,[7 0], ...
    'omitnan');

%% Transition indicators

largeLoadChange = ...
    abs(loadChange1) > 40;

loadRise = ...
    max(loadChange1,0);

loadDrop = ...
    max(-loadChange1,0);

%% Anomaly indicators

anomalyFlag = double(data.anomalyFlag);

motorOverloadFlag = ...
    double(data.anomalyType == "MOTOR_OVERLOAD_PATTERN");

compressorAbnormalFlag = ...
    double(data.anomalyType == "COMPRESSOR_ABNORMAL_PATTERN");

voltageAbnormalFlag = ...
    double(data.anomalyType == "VOLTAGE_ABNORMALITY");

suddenLoadFlag = ...
    double(data.anomalyType == "SUDDEN_LOAD_INCREASE");

%% Machine contribution ratios

totalMachineLoad = ...
    data.Motor_Line_1_kW ...
    + data.Motor_Line_2_kW ...
    + data.Compressor_1_kW ...
    + data.Pump_1_kW ...
    + data.HVAC_System_kW ...
    + data.Lighting_System_kW;

motor1Ratio = ...
    data.Motor_Line_1_kW ./ max(totalMachineLoad,1);

motor2Ratio = ...
    data.Motor_Line_2_kW ./ max(totalMachineLoad,1);

compressorRatio = ...
    data.Compressor_1_kW ./ max(totalMachineLoad,1);

pumpRatio = ...
    data.Pump_1_kW ./ max(totalMachineLoad,1);

hvacRatio = ...
    data.HVAC_System_kW ./ max(totalMachineLoad,1);

%% Time features

hourValue = data.hourValue;

hourSin = sin(2*pi*hourValue/24);

hourCos = cos(2*pi*hourValue/24);

daySin = sin(2*pi*data.dayOfYear/365);

dayCos = cos(2*pi*data.dayOfYear/365);

%% Operating schedule features

workingHour = double(data.isWorkingHour);

shift1 = double(data.isShift1);

shift2 = double(data.isShift2);

weekend = double(data.isWeekend);

%% Environmental and electrical features

temperature = data.temperature;

productionLoad = data.productionLoad;

powerFactor = data.powerFactor;

voltageImbalance = data.voltageImbalance;

currentImbalance = data.currentImbalance;

THD_V = data.THD_V;

THD_I = data.THD_I;

activeMachineCount = data.activeMachineCount;

%% Create feature matrix

X = [ ...
    data.activePower, ...
    loadLag1, ...
    loadLag2, ...
    loadLag3, ...
    loadLag4, ...
    loadChange1, ...
    loadChange2, ...
    loadChange3, ...
    rollingMean4, ...
    rollingStd4, ...
    rollingMean8, ...
    rollingStd8, ...
    loadRise, ...
    loadDrop, ...
    largeLoadChange, ...
    temperature, ...
    productionLoad, ...
    hourSin, ...
    hourCos, ...
    daySin, ...
    dayCos, ...
    workingHour, ...
    shift1, ...
    shift2, ...
    weekend, ...
    powerFactor, ...
    voltageImbalance, ...
    currentImbalance, ...
    THD_V, ...
    THD_I, ...
    activeMachineCount, ...
    anomalyFlag, ...
    motorOverloadFlag, ...
    compressorAbnormalFlag, ...
    voltageAbnormalFlag, ...
    suddenLoadFlag, ...
    motor1Ratio, ...
    motor2Ratio, ...
    compressorRatio, ...
    pumpRatio, ...
    hvacRatio];

Y = futureLoad;

%% Remove invalid rows

validRows = ...
    all(isfinite(X),2) & isfinite(Y);

X = X(validRows,:);

Y = Y(validRows);

validTime = data.time(validRows);

fprintf('\nRecords after preparation: %d\n',length(Y));

%% Chronological split

N = length(Y);

trainEnd = floor(0.70*N);

validationEnd = ...
    trainEnd + floor(0.15*N);

XTrain = X(1:trainEnd,:);

YTrain = Y(1:trainEnd);

XValidation = ...
    X(trainEnd+1:validationEnd,:);

YValidation = ...
    Y(trainEnd+1:validationEnd);

XTest = ...
    X(validationEnd+1:end,:);

YTest = ...
    Y(validationEnd+1:end);

timeTrain = ...
    validTime(1:trainEnd);

timeValidation = ...
    validTime(trainEnd+1:validationEnd);

timeTest = ...
    validTime(validationEnd+1:end);

%% Display split

fprintf('\n=============================================\n');
fprintf(' V5 DATASET SPLIT\n');
fprintf('=============================================\n');

fprintf('\nTraining records   : %d\n',length(YTrain));

fprintf('Validation records: %d\n',length(YValidation));

fprintf('Testing records    : %d\n',length(YTest));

fprintf('\nTraining percentage   : %.2f %%\n', ...
    100*length(YTrain)/N);

fprintf('Validation percentage : %.2f %%\n', ...
    100*length(YValidation)/N);

fprintf('Testing percentage    : %.2f %%\n', ...
    100*length(YTest)/N);

%% Feature count

fprintf('\n=============================================\n');
fprintf(' V5 FEATURE INFORMATION\n');
fprintf('=============================================\n');

fprintf('\nFeatures: %d\n',size(X,2));

fprintf('Target: Future Plant Load (kW)\n');

%% Save dataset

outputFile = fullfile( ...
    outputFolder, ...
    'ann_dataset_v5.mat');

save(outputFile, ...
    'XTrain', ...
    'YTrain', ...
    'XValidation', ...
    'YValidation', ...
    'XTest', ...
    'YTest', ...
    'timeTrain', ...
    'timeValidation', ...
    'timeTest');

fprintf('\n=============================================\n');
fprintf(' ANN V5 DATA PREPARATION COMPLETE\n');
fprintf('=============================================\n');

fprintf('\nPrepared dataset saved to:\n');

fprintf('%s\n',outputFile);

fprintf('\n=============================================\n');
fprintf(' READY FOR ANN V5 TRAINING\n');
fprintf('=============================================\n');