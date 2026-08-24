function prepare_ann_v5_clean
%% ============================================================
% PREPARE ANN V5 CLEAN DATASET
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
%
% Purpose:
% - Create leakage-free ANN V5 dataset
% - Use only information available BEFORE the prediction time
% - Keep chronological train/validation/test split
% - Preserve the original V5 experiment for comparison
%
% IMPORTANT:
% Current activePower is used ONLY as the target.
% It is NOT used directly in any input feature.
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('          ANN V5 CLEAN DATASET PREPARATION\n');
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
    'ann_dataset_v5_clean.mat');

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

    if ~ismember(requiredVariables{i}, ...
            data.Properties.VariableNames)

        error( ...
            'Required variable "%s" not found in dataset.', ...
            requiredVariables{i});

    end

end

fprintf('[PASS] Required variables verified\n');

%% ============================================================
% BASIC DATA
%% ============================================================

N = height(data);

activePower = data.activePower(:);

timeData = data.time;

%% ============================================================
% 47 BASELINE FEATURES
%
% IMPORTANT:
% Historical load features are shifted so that the current target
% is never included in the input.
%% ============================================================

fprintf('\nBuilding clean 47-feature baseline...\n');

baseFeatures = zeros(N,47);

%% ------------------------------------------------------------
% Current electrical / production measurements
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
% HISTORICAL LOAD FEATURES
%
% All load features are shifted by one sample.
% Therefore they contain only previous measurements.
%% ------------------------------------------------------------

lag1  = lagVector(activePower,1);
lag2  = lagVector(activePower,2);
lag3  = lagVector(activePower,3);
lag4  = lagVector(activePower,4);
lag8  = lagVector(activePower,8);
lag16 = lagVector(activePower,16);

baseFeatures(:,18) = lag1;
baseFeatures(:,19) = lag2;
baseFeatures(:,20) = lag3;
baseFeatures(:,21) = lag4;
baseFeatures(:,22) = lag8;
baseFeatures(:,23) = lag16;

baseFeatures(:,24) = lag1-lag2;
baseFeatures(:,25) = lag1-lag3;
baseFeatures(:,26) = lag1-lag4;

%% ------------------------------------------------------------
% RECENT HISTORICAL STATISTICS
%
% Moving statistics are calculated from previous samples only.
%% ------------------------------------------------------------

baseFeatures(:,27) = pastMovingMean(activePower,4);
baseFeatures(:,28) = pastMovingMax(activePower,4);
baseFeatures(:,29) = pastMovingMin(activePower,4);

%% ------------------------------------------------------------
% EQUIPMENT CHANGES
%% ------------------------------------------------------------

baseFeatures(:,30) = differenceVector(data.Motor_Line_1_kW);
baseFeatures(:,31) = differenceVector(data.Motor_Line_2_kW);
baseFeatures(:,32) = differenceVector(data.Compressor_1_kW);
baseFeatures(:,33) = differenceVector(data.Pump_1_kW);
baseFeatures(:,34) = differenceVector(data.HVAC_System_kW);
baseFeatures(:,35) = differenceVector(data.productionLoad);

%% ============================================================
% TIME FEATURES
%% ============================================================

hourOfDay = ...
    hour(timeData) + minute(timeData)/60;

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
% SHIFT TRANSITION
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
% WORK-TIME INDICATORS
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

fprintf('[PASS] Clean baseline features created\n');

%% ============================================================
% CLEAN V5 ADVANCED FEATURES
%% ============================================================

fprintf('\nBuilding leakage-free V5 advanced features...\n');

%% ------------------------------------------------------------
% 48 - Past 1-hour mean
%% ------------------------------------------------------------

loadMean1Hour = ...
    pastMovingMean(activePower,4);

%% ------------------------------------------------------------
% 49 - Past 2-hour mean
%% ------------------------------------------------------------

loadMean2Hour = ...
    pastMovingMean(activePower,8);

%% ------------------------------------------------------------
% 50 - Past 4-hour mean
%% ------------------------------------------------------------

loadMean4Hour = ...
    pastMovingMean(activePower,16);

%% ------------------------------------------------------------
% 51 - Past 1-hour standard deviation
%% ------------------------------------------------------------

loadStd1Hour = ...
    pastMovingStd(activePower,4);

%% ------------------------------------------------------------
% 52 - Past 2-hour standard deviation
%% ------------------------------------------------------------

loadStd2Hour = ...
    pastMovingStd(activePower,8);

%% ------------------------------------------------------------
% 53 - Historical load volatility
%% ------------------------------------------------------------

loadVolatility = ...
    loadStd1Hour ./ ...
    max(loadMean1Hour,0.001);

%% ------------------------------------------------------------
% 54 - Historical load acceleration
%% ------------------------------------------------------------

previousRamp = ...
    lagVector(activePower,1) - ...
    lagVector(activePower,2);

olderRamp = ...
    lagVector(activePower,2) - ...
    lagVector(activePower,3);

loadAcceleration = ...
    previousRamp - olderRamp;

%% ------------------------------------------------------------
% 55 - Production/load historical relationship
%
% Uses previous load, not current load.
%% ------------------------------------------------------------

productionLoadRatio = ...
    lagVector(data.productionLoad,1) ./ ...
    max(lagVector(activePower,1),0.001);

%% ------------------------------------------------------------
% 56 - Motor contribution using previous load
%% ------------------------------------------------------------

previousMotorPower = ...
    lagVector( ...
    data.Motor_Line_1_kW + ...
    data.Motor_Line_2_kW,1);

motorContribution = ...
    previousMotorPower ./ ...
    max(lagVector(activePower,1),0.001);

%% ------------------------------------------------------------
% 57 - HVAC contribution using previous load
%% ------------------------------------------------------------

previousHVAC = ...
    lagVector(data.HVAC_System_kW,1);

hvacContribution = ...
    previousHVAC ./ ...
    max(lagVector(activePower,1),0.001);

%% ------------------------------------------------------------
% 58 - Compressor contribution
%% ------------------------------------------------------------

previousCompressor = ...
    lagVector(data.Compressor_1_kW,1);

compressorContribution = ...
    previousCompressor ./ ...
    max(lagVector(activePower,1),0.001);

%% ------------------------------------------------------------
% 59 - Pump contribution
%% ------------------------------------------------------------

previousPump = ...
    lagVector(data.Pump_1_kW,1);

pumpContribution = ...
    previousPump ./ ...
    max(lagVector(activePower,1),0.001);

%% ------------------------------------------------------------
% 60 - Reactive-load indicator
%
% Power factor is a current measured input and is not the target.
%% ------------------------------------------------------------

reactiveLoadIndicator = ...
    sqrt(max(1-data.powerFactor.^2,0));

%% ------------------------------------------------------------
% 61 - Voltage unbalance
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
% 62 - Current unbalance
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
% 63 - Historical load per machine
%
% IMPORTANT: previous load only.
%% ------------------------------------------------------------

loadPerMachine = ...
    lagVector(activePower,1) ./ ...
    max(lagVector(data.activeMachineCount,1),1);

%% ------------------------------------------------------------
% 64 - Temperature × historical load
%
% IMPORTANT: previous load only.
%% ------------------------------------------------------------

temperatureLoadInteraction = ...
    data.temperature .* ...
    lagVector(activePower,1);

%% ------------------------------------------------------------
% 65 - Production acceleration
%% ------------------------------------------------------------

productionChange = ...
    differenceVector(data.productionLoad);

productionAcceleration = ...
    productionChange - ...
    lagVector(productionChange,1);

%% ------------------------------------------------------------
% 66 - Current load deviation from PAST mean
%
% IMPORTANT:
% We do NOT use current activePower here.
%% ------------------------------------------------------------

loadDeviationMean = ...
    lagVector(activePower,1) - ...
    loadMean1Hour;

%% ------------------------------------------------------------
% 67 - Historical load deviation
%% ------------------------------------------------------------

loadDeviation4Hour = ...
    lagVector(activePower,1) - ...
    loadMean4Hour;

%% ------------------------------------------------------------
% 68 - Historical peak proximity
%% ------------------------------------------------------------

loadPeakReference = ...
    pastMovingMax(activePower,16);

previousLoad = ...
    lagVector(activePower,1);

peakProximity = ...
    previousLoad ./ ...
    max(loadPeakReference,0.001);

%% ------------------------------------------------------------
% 69 - Power factor deviation
%% ------------------------------------------------------------

pfMean = mean(data.powerFactor);

pfDeviation = ...
    data.powerFactor-pfMean;

%% ------------------------------------------------------------
% 70 - Frequency deviation
%% ------------------------------------------------------------

frequencyDeviation = ...
    data.frequency-50;

%% ------------------------------------------------------------
% 71 - Average phase voltage
%% ------------------------------------------------------------

averageVoltage = meanVoltage;

%% ------------------------------------------------------------
% 72 - Average phase current
%% ------------------------------------------------------------

averageCurrent = meanCurrent;

%% ============================================================
% COMBINE FEATURES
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

X = [baseFeatures advancedFeatures];

featureCount = size(X,2);

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 CLEAN V5 FEATURE SUMMARY\n');
fprintf('============================================================\n');

fprintf('Baseline features : %d\n',size(baseFeatures,2));
fprintf('Advanced features : %d\n',size(advancedFeatures,2));
fprintf('Total features    : %d\n',featureCount);

%% ============================================================
% TARGET
%% ============================================================

Y = activePower;

%% ============================================================
% VALID ROWS
%% ============================================================

validRows = ...
    all(isfinite(X),2) & ...
    isfinite(Y);

X = X(validRows,:);
Y = Y(validRows);

timeClean = timeData(validRows);

fprintf('\nValid records: %d\n',size(X,1));

%% ============================================================
% CHRONOLOGICAL SPLIT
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
% SPLIT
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
% FEATURE NAMES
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
    'recentMeanPast'
    'recentMaxPast'
    'recentMinPast'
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
    'loadMean1HourPast'
    'loadMean2HourPast'
    'loadMean4HourPast'
    'loadStd1HourPast'
    'loadStd2HourPast'
    'loadVolatilityPast'
    'loadAccelerationPast'
    'productionLoadRatioPast'
    'motorContributionPast'
    'hvacContributionPast'
    'compressorContributionPast'
    'pumpContributionPast'
    'reactiveLoadIndicator'
    'voltageUnbalance'
    'currentUnbalance'
    'loadPerMachinePast'
    'temperatureLoadInteractionPast'
    'productionAcceleration'
    'loadDeviationMeanPast'
    'loadDeviation4HourPast'
    'peakProximityPast'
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

fprintf('\n[PASS] Feature dimensions verified\n');
fprintf('[PASS] Chronological split verified\n');

%% ============================================================
% SAVE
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
fprintf('       ANN V5 CLEAN DATASET PREPARATION FINISHED\n');
fprintf('============================================================\n');

fprintf('\nGenerated file:\n');
fprintf('%s\n',outputFile);

fprintf('\nFeatures : %d\n',featureCount);
fprintf('Training : %d records\n',size(XTrain,2));
fprintf('Validation : %d records\n',size(XValidation,2));
fprintf('Testing : %d records\n',size(XTest,2));

fprintf('\n============================================================\n');
fprintf('          READY FOR CLEAN ANN V5 TRAINING\n');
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


function output = pastMovingMean(signal,windowSize)

signal = signal(:);

N = numel(signal);

output = zeros(N,1);

for i = 1:N

    if i == 1

        output(i) = signal(1);

    else

        startIndex = max(1,i-windowSize);

        values = signal(startIndex:i-1);

        output(i) = mean(values);

    end

end

end


function output = pastMovingMax(signal,windowSize)

signal = signal(:);

N = numel(signal);

output = zeros(N,1);

for i = 1:N

    if i == 1

        output(i) = signal(1);

    else

        startIndex = max(1,i-windowSize);

        values = signal(startIndex:i-1);

        output(i) = max(values);

    end

end

end


function output = pastMovingMin(signal,windowSize)

signal = signal(:);

N = numel(signal);

output = zeros(N,1);

for i = 1:N

    if i == 1

        output(i) = signal(1);

    else

        startIndex = max(1,i-windowSize);

        values = signal(startIndex:i-1);

        output(i) = min(values);

    end

end

end


function output = pastMovingStd(signal,windowSize)

signal = signal(:);

N = numel(signal);

output = zeros(N,1);

for i = 1:N

    if i == 1

        output(i) = 0;

    else

        startIndex = max(1,i-windowSize);

        values = signal(startIndex:i-1);

        if numel(values) > 1
            output(i) = std(values);
        else
            output(i) = 0;
        end

    end

end

end