function prepare_ann_data_v5
%% ============================================================
% PREPARE ANN V5 DATASET
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
%
% V5 objective:
% - Preserve the verified ANN V4 47-feature baseline
% - Add advanced temporal/load-intelligence features
% - Create a clean V5 dataset
% - Keep chronological train/validation/test split
% - Do NOT modify ANN V4 files
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('             ANN V5 DATASET PREPARATION\n');
fprintf('============================================================\n\n');

%% ============================================================
% PROJECT PATHS
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

dataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'simulated', ...
    'industrial_electrical_dataset_v2.csv');

outputFolder = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed');

outputFile = fullfile( ...
    outputFolder, ...
    'ann_dataset_v5.mat');

if ~exist(outputFolder,'dir')
    mkdir(outputFolder);
end

%% ============================================================
% LOAD DATA
%% ============================================================

fprintf('Loading industrial dataset...\n');

if ~isfile(dataFile)
    error('Dataset not found:\n%s',dataFile);
end

data = readtable(dataFile);

data = sortrows(data,'time');

fprintf('Dataset loaded: %d records.\n',height(data));

%% ============================================================
% REQUIRED VARIABLES
%% ============================================================

requiredVariables = { ...
    'time', ...
    'activePower', ...
    'temperature', ...
    'productionLoad', ...
    'Motor_Line_1_kW', ...
    'Motor_Line_2_kW', ...
    'Compressor_1_kW', ...
    'Pump_1_kW', ...
    'HVAC_System_kW', ...
    'Lighting_System_kW', ...
    'powerFactor', ...
    'frequency', ...
    'voltageL1', ...
    'voltageL2', ...
    'voltageL3', ...
    'currentL1', ...
    'currentL2', ...
    'currentL3', ...
    'activeMachineCount'};

for i = 1:numel(requiredVariables)

    if ~ismember(requiredVariables{i},data.Properties.VariableNames)

        error( ...
            'Required variable "%s" not found in dataset.', ...
            requiredVariables{i});

    end

end

fprintf('[PASS] Required variables verified\n');

%% ============================================================
% MINIMUM RECORD CHECK
%% ============================================================

N = height(data);

if N < 100

    error('Dataset does not contain enough records.');

end

%% ============================================================
% BASE 47 FEATURES
%
% These are the exact verified V4 features.
%% ============================================================

fprintf('\nBuilding verified V4 baseline features...\n');

baseFeatures = zeros(N,47);

%% ------------------------------------------------------------
% Basic electrical / production features
%% ------------------------------------------------------------

baseFeatures(:,1) = data.temperature;
baseFeatures(:,2) = data.productionLoad;

baseFeatures(:,3) = data.Motor_Line_1_kW;
baseFeatures(:,4) = data.Motor_Line_2_kW;

baseFeatures(:,5) = data.Compressor_1_kW;
baseFeatures(:,6) = data.Pump_1_kW;

baseFeatures(:,7) = data.HVAC_System_kW;
baseFeatures(:,8) = data.Lighting_System_kW;

baseFeatures(:,9) = data.powerFactor;
baseFeatures(:,10) = data.frequency;

baseFeatures(:,11) = data.voltageL1;
baseFeatures(:,12) = data.voltageL2;
baseFeatures(:,13) = data.voltageL3;

baseFeatures(:,14) = data.currentL1;
baseFeatures(:,15) = data.currentL2;
baseFeatures(:,16) = data.currentL3;

baseFeatures(:,17) = data.activeMachineCount;

%% ------------------------------------------------------------
% Historical load features
%% ------------------------------------------------------------

activePower = data.activePower;

baseFeatures(:,18) = lagVector(activePower,1);
baseFeatures(:,19) = lagVector(activePower,2);
baseFeatures(:,20) = lagVector(activePower,3);
baseFeatures(:,21) = lagVector(activePower,4);
baseFeatures(:,22) = lagVector(activePower,8);
baseFeatures(:,23) = lagVector(activePower,16);

lag1 = baseFeatures(:,18);
lag2 = baseFeatures(:,19);
lag3 = baseFeatures(:,20);
lag4 = baseFeatures(:,21);

baseFeatures(:,24) = lag1-lag2;
baseFeatures(:,25) = lag1-lag3;
baseFeatures(:,26) = lag1-lag4;

%% ------------------------------------------------------------
% Recent statistics
%% ------------------------------------------------------------

baseFeatures(:,27) = movingMean(activePower,4);
baseFeatures(:,28) = movingMax(activePower,4);
baseFeatures(:,29) = movingMin(activePower,4);

%% ------------------------------------------------------------
% Equipment changes
%% ------------------------------------------------------------

baseFeatures(:,30) = differenceVector(data.Motor_Line_1_kW);
baseFeatures(:,31) = differenceVector(data.Motor_Line_2_kW);

baseFeatures(:,32) = differenceVector(data.Compressor_1_kW);
baseFeatures(:,33) = differenceVector(data.Pump_1_kW);

baseFeatures(:,34) = differenceVector(data.HVAC_System_kW);

baseFeatures(:,35) = differenceVector(data.productionLoad);

%% ------------------------------------------------------------
% Time features
%% ------------------------------------------------------------

timeData = data.time;

hourOfDay = hour(timeData) + minute(timeData)/60;

dayOfWeek = weekday(timeData);

HourSin = sin(2*pi*hourOfDay/24);
HourCos = cos(2*pi*hourOfDay/24);

DaySin = sin(2*pi*(dayOfWeek-1)/7);
DayCos = cos(2*pi*(dayOfWeek-1)/7);

IsWeekend = double( ...
    dayOfWeek == 1 | dayOfWeek == 7);

IsWorkingHour = double( ...
    hourOfDay >= 8 & ...
    hourOfDay < 18 & ...
    IsWeekend == 0);

IsShift1 = double( ...
    hourOfDay >= 6 & ...
    hourOfDay < 14 & ...
    IsWeekend == 0);

IsShift2 = double( ...
    hourOfDay >= 14 & ...
    hourOfDay < 22 & ...
    IsWeekend == 0);

IsNight = double( ...
    ~(IsShift1 == 1 | IsShift2 == 1));

baseFeatures(:,36) = HourSin;
baseFeatures(:,37) = HourCos;
baseFeatures(:,38) = DaySin;
baseFeatures(:,39) = DayCos;
baseFeatures(:,40) = IsWeekend;
baseFeatures(:,41) = IsWorkingHour;
baseFeatures(:,42) = IsShift1;
baseFeatures(:,43) = IsShift2;
baseFeatures(:,44) = IsNight;

%% ------------------------------------------------------------
% Shift transition
%% ------------------------------------------------------------

previousWorkingHour = zeros(N,1);

for i = 2:N

    previousDay = weekday(timeData(i-1));

    previousHour = ...
        hour(timeData(i-1)) + ...
        minute(timeData(i-1))/60;

    previousWorkingHour(i) = double( ...
        previousDay ~= 1 & ...
        previousDay ~= 7 & ...
        previousHour >= 8 & ...
        previousHour < 18);

end

baseFeatures(:,45) = ...
    double(IsWorkingHour ~= previousWorkingHour);

%% ------------------------------------------------------------
% Work-time indicators
%% ------------------------------------------------------------

minutesSinceWorkStart = zeros(N,1);
minutesToWorkStart = zeros(N,1);

workingMask = IsWorkingHour == 1;

minutesSinceWorkStart(workingMask) = ...
    (hourOfDay(workingMask)-8)*60;

beforeWorkMask = ...
    IsWorkingHour == 0 & ...
    IsWeekend == 0 & ...
    hourOfDay < 8;

minutesToWorkStart(beforeWorkMask) = ...
    (8-hourOfDay(beforeWorkMask))*60;

baseFeatures(:,46) = minutesSinceWorkStart;
baseFeatures(:,47) = minutesToWorkStart;

fprintf('[PASS] 47 verified baseline features created\n');

%% ============================================================
% V5 ADVANCED FEATURES
%% ============================================================

fprintf('\nBuilding advanced V5 features...\n');

%% ------------------------------------------------------------
% Feature 48
% 1-hour moving average
%% ------------------------------------------------------------

loadMean1Hour = movingMean(activePower,4);

%% ------------------------------------------------------------
% Feature 49
% 2-hour moving average
%% ------------------------------------------------------------

loadMean2Hour = movingMean(activePower,8);

%% ------------------------------------------------------------
% Feature 50
% 4-hour moving average
%% ------------------------------------------------------------

loadMean4Hour = movingMean(activePower,16);

%% ------------------------------------------------------------
% Feature 51
% 1-hour load standard deviation
%% ------------------------------------------------------------

loadStd1Hour = movingStd(activePower,4);

%% ------------------------------------------------------------
% Feature 52
% 2-hour load standard deviation
%% ------------------------------------------------------------

loadStd2Hour = movingStd(activePower,8);

%% ------------------------------------------------------------
% Feature 53
% Load volatility
%% ------------------------------------------------------------

loadVolatility = ...
    loadStd1Hour ./ max(loadMean1Hour,0.001);

%% ------------------------------------------------------------
% Feature 54
% Load acceleration
%% ------------------------------------------------------------

loadAcceleration = ...
    baseFeatures(:,24) - ...
    lagVector(baseFeatures(:,24),1);

%% ------------------------------------------------------------
% Feature 55
% Production-load relationship
%% ------------------------------------------------------------

productionLoadRatio = ...
    data.productionLoad ./ ...
    max(activePower,0.001);

%% ------------------------------------------------------------
% Feature 56
% Motor contribution
%% ------------------------------------------------------------

motorContribution = ...
    (data.Motor_Line_1_kW + ...
     data.Motor_Line_2_kW) ./ ...
    max(activePower,0.001);

%% ------------------------------------------------------------
% Feature 57
% HVAC contribution
%% ------------------------------------------------------------

hvacContribution = ...
    data.HVAC_System_kW ./ ...
    max(activePower,0.001);

%% ------------------------------------------------------------
% Feature 58
% Compressor contribution
%% ------------------------------------------------------------

compressorContribution = ...
    data.Compressor_1_kW ./ ...
    max(activePower,0.001);

%% ------------------------------------------------------------
% Feature 59
% Pump contribution
%% ------------------------------------------------------------

pumpContribution = ...
    data.Pump_1_kW ./ ...
    max(activePower,0.001);

%% ------------------------------------------------------------
% Feature 60
% Reactive-load indicator using power factor
%% ------------------------------------------------------------

reactiveLoadIndicator = ...
    sqrt(max(1-data.powerFactor.^2,0));

%% ------------------------------------------------------------
% Feature 61
% Voltage unbalance
%% ------------------------------------------------------------

meanVoltage = ...
    (data.voltageL1 + ...
     data.voltageL2 + ...
     data.voltageL3)/3;

voltageUnbalance = ...
    max([ ...
    abs(data.voltageL1-meanVoltage), ...
    abs(data.voltageL2-meanVoltage), ...
    abs(data.voltageL3-meanVoltage)],[],2) ...
    ./ max(meanVoltage,0.001);

%% ------------------------------------------------------------
% Feature 62
% Current unbalance
%% ------------------------------------------------------------

meanCurrent = ...
    (data.currentL1 + ...
     data.currentL2 + ...
     data.currentL3)/3;

currentUnbalance = ...
    max([ ...
    abs(data.currentL1-meanCurrent), ...
    abs(data.currentL2-meanCurrent), ...
    abs(data.currentL3-meanCurrent)],[],2) ...
    ./ max(meanCurrent,0.001);

%% ------------------------------------------------------------
% Feature 63
% Load-to-machine ratio
%% ------------------------------------------------------------

loadPerMachine = ...
    activePower ./ ...
    max(data.activeMachineCount,1);

%% ------------------------------------------------------------
% Feature 64
% Temperature-load interaction
%% ------------------------------------------------------------

temperatureLoadInteraction = ...
    data.temperature .* ...
    activePower;

%% ------------------------------------------------------------
% Feature 65
% Production change acceleration
%% ------------------------------------------------------------

productionChange = ...
    differenceVector(data.productionLoad);

productionAcceleration = ...
    productionChange - ...
    lagVector(productionChange,1);

%% ------------------------------------------------------------
% Feature 66
% Load deviation from 4-sample mean
%% ------------------------------------------------------------

loadDeviationMean = ...
    activePower-loadMean1Hour;

%% ------------------------------------------------------------
% Feature 67
% Load deviation from 16-sample mean
%% ------------------------------------------------------------

loadDeviation4Hour = ...
    activePower-loadMean4Hour;

%% ------------------------------------------------------------
% Feature 68
% Peak proximity
%% ------------------------------------------------------------

loadPeakReference = ...
    movingMax(activePower,16);

peakProximity = ...
    activePower ./ ...
    max(loadPeakReference,0.001);

%% ------------------------------------------------------------
% Feature 69
% Power factor deviation
%% ------------------------------------------------------------

pfDeviation = ...
    data.powerFactor-mean(data.powerFactor);

%% ------------------------------------------------------------
% Feature 70
% Frequency deviation
%% ------------------------------------------------------------

frequencyDeviation = ...
    data.frequency-50;

%% ------------------------------------------------------------
% Feature 71
% Average phase voltage
%% ------------------------------------------------------------

averageVoltage = meanVoltage;

%% ------------------------------------------------------------
% Feature 72
% Average phase current
%% ------------------------------------------------------------

averageCurrent = meanCurrent;

%% ============================================================
% COMBINE V5 FEATURES
%% ============================================================

advancedFeatures = [ ...
    loadMean1Hour, ...
    loadMean2Hour, ...
    loadMean4Hour, ...
    loadStd1Hour, ...
    loadStd2Hour, ...
    loadVolatility, ...
    loadAcceleration, ...
    productionLoadRatio, ...
    motorContribution, ...
    hvacContribution, ...
    compressorContribution, ...
    pumpContribution, ...
    reactiveLoadIndicator, ...
    voltageUnbalance, ...
    currentUnbalance, ...
    loadPerMachine, ...
    temperatureLoadInteraction, ...
    productionAcceleration, ...
    loadDeviationMean, ...
    loadDeviation4Hour, ...
    peakProximity, ...
    pfDeviation, ...
    frequencyDeviation, ...
    averageVoltage, ...
    averageCurrent];

X = [baseFeatures,advancedFeatures];

featureCount = size(X,2);

fprintf('\n');
fprintf('============================================================\n');
fprintf('                    V5 FEATURE SUMMARY\n');
fprintf('============================================================\n');

fprintf('V4 baseline features : %d\n',size(baseFeatures,2));
fprintf('New V5 features      : %d\n',size(advancedFeatures,2));
fprintf('Total V5 features    : %d\n',featureCount);

%% ============================================================
% TARGET
%% ============================================================

Y = activePower;

%% ============================================================
% REMOVE INVALID INITIAL RECORDS
%
% Lag / moving features require historical records.
%% ============================================================

validRows = all(isfinite(X),2) & isfinite(Y);

X = X(validRows,:);
Y = Y(validRows);

timeClean = timeData(validRows);

fprintf('\nValid records after feature preparation: %d\n',size(X,1));

%% ============================================================
% CHRONOLOGICAL SPLIT
%
% Same approximate 70 / 15 / 15 structure as V4.
%% ============================================================

Nclean = size(X,1);

trainCount = floor(0.70*Nclean);

validationCount = floor(0.15*Nclean);

testCount = ...
    Nclean-trainCount-validationCount;

trainIndices = ...
    1:trainCount;

validationIndices = ...
    trainCount+1: ...
    trainCount+validationCount;

testIndices = ...
    trainCount+validationCount+1:Nclean;

%% ============================================================
% SPLIT DATA
%% ============================================================

XTrain = X(trainIndices,:)';
YTrain = Y(trainIndices)';

XValidation = X(validationIndices,:)';
YValidation = Y(validationIndices)';

XTest = X(testIndices,:)';
YTest = Y(testIndices)';

timeTrain = timeClean(trainIndices);
timeValidation = timeClean(validationIndices);
timeTest = timeClean(testIndices);

%% ============================================================
% FEATURE TABLE
%% ============================================================

featureNames = { ...
    'temperature'
    'productionLoad'
    'motor1'
    'motor2'
    'compressor'
    'pump'
    'hvac'
    'lighting'
    'powerFactor'
    'frequency'
    'voltageL1'
    'voltageL2'
    'voltageL3'
    'currentL1'
    'currentL2'
    'currentL3'
    'activeMachines'
    'lag1'
    'lag2'
    'lag3'
    'lag4'
    'lag8'
    'lag16'
    'ramp15'
    'ramp30'
    'ramp1hour'
    'recentMean'
    'recentMax'
    'recentMin'
    'motor1Change'
    'motor2Change'
    'compressorChange'
    'pumpChange'
    'hvacChange'
    'productionChange'
    'HourSin'
    'HourCos'
    'DaySin'
    'DayCos'
    'IsWeekend'
    'IsWorkingHour'
    'IsShift1'
    'IsShift2'
    'IsNight'
    'shiftTransition'
    'minutesSinceWorkStart'
    'minutesToWorkStart'
    'loadMean1Hour'
    'loadMean2Hour'
    'loadMean4Hour'
    'loadStd1Hour'
    'loadStd2Hour'
    'loadVolatility'
    'loadAcceleration'
    'productionLoadRatio'
    'motorContribution'
    'hvacContribution'
    'compressorContribution'
    'pumpContribution'
    'reactiveLoadIndicator'
    'voltageUnbalance'
    'currentUnbalance'
    'loadPerMachine'
    'temperatureLoadInteraction'
    'productionAcceleration'
    'loadDeviationMean'
    'loadDeviation4Hour'
    'peakProximity'
    'pfDeviation'
    'frequencyDeviation'
    'averageVoltage'
    'averageCurrent'};

featureTable = table( ...
    (1:featureCount)', ...
    featureNames, ...
    'VariableNames', ...
    {'FeatureNumber','FeatureName'});

%% ============================================================
% VALIDATION
%% ============================================================

if size(XTrain,1) ~= featureCount
    error('Training feature count mismatch.');
end

if size(XValidation,1) ~= featureCount
    error('Validation feature count mismatch.');
end

if size(XTest,1) ~= featureCount
    error('Testing feature count mismatch.');
end

if numel(YTrain) ~= size(XTrain,2)
    error('Training target size mismatch.');
end

if numel(YValidation) ~= size(XValidation,2)
    error('Validation target size mismatch.');
end

if numel(YTest) ~= size(XTest,2)
    error('Testing target size mismatch.');
end

fprintf('\n[PASS] V5 feature dimensions verified\n');
fprintf('[PASS] Chronological train/validation/test split verified\n');

%% ============================================================
% SAVE V5 DATASET
%% ============================================================

save( ...
    outputFile, ...
    'XTrain', ...
    'YTrain', ...
    'XValidation', ...
    'YValidation', ...
    'XTest', ...
    'YTest', ...
    'timeTrain', ...
    'timeValidation', ...
    'timeTest', ...
    'featureTable', ...
    'featureCount', ...
    '-v7.3');

%% ============================================================
% FINAL OUTPUT
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('          ANN V5 DATASET PREPARATION FINISHED\n');
fprintf('============================================================\n');

fprintf('\nGenerated file:\n');
fprintf('ann_dataset_v5.mat\n');

fprintf('\nLocation:\n');
fprintf('%s\n',outputFile);

fprintf('\nV5 features : %d\n',featureCount);

fprintf('Training    : %d records\n',size(XTrain,2));
fprintf('Validation  : %d records\n',size(XValidation,2));
fprintf('Testing     : %d records\n',size(XTest,2));

fprintf('\n============================================================\n');
fprintf('                  READY FOR ANN V5 TRAINING\n');
fprintf('============================================================\n\n');

end


%% ============================================================
% LOCAL FUNCTIONS
%% ============================================================

function output = lagVector(signal,lag)

signal = signal(:);

N = numel(signal);

output = zeros(N,1);

if lag < N

    output(lag+1:end) = ...
        signal(1:end-lag);

    output(1:lag) = ...
        signal(1);

else

    output(:) = signal(1);

end

end


function output = differenceVector(signal)

signal = signal(:);

output = zeros(size(signal));

output(2:end) = ...
    signal(2:end)-signal(1:end-1);

end


function output = movingMean(signal,windowSize)

signal = signal(:);

N = numel(signal);

output = zeros(N,1);

for i = 1:N

    startIndex = max(1,i-windowSize+1);

    values = signal(startIndex:i);

    output(i) = mean(values);

end

end


function output = movingMax(signal,windowSize)

signal = signal(:);

N = numel(signal);

output = zeros(N,1);

for i = 1:N

    startIndex = max(1,i-windowSize+1);

    values = signal(startIndex:i);

    output(i) = max(values);

end

end


function output = movingMin(signal,windowSize)

signal = signal(:);

N = numel(signal);

output = zeros(N,1);

for i = 1:N

    startIndex = max(1,i-windowSize+1);

    values = signal(startIndex:i);

    output(i) = min(values);

end

end


function output = movingStd(signal,windowSize)

signal = signal(:);

N = numel(signal);

output = zeros(N,1);

for i = 1:N

    startIndex = max(1,i-windowSize+1);

    values = signal(startIndex:i);

    if numel(values) > 1

        output(i) = std(values);

    else

        output(i) = 0;

    end

end

end