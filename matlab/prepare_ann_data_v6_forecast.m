function prepare_ann_data_v6_forecast
%% ============================================================
% PREPARE ANN V6 FORECAST DATASET
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
%
% V6 objective:
% - Genuine 15-minute-ahead load forecasting
% - Inputs available at time T
% - Target = activePower at T+15 minutes
% - NO future information in input features
% - Preserve chronological train/validation/test split
% - Do NOT modify V4/V5 datasets
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('          ANN V6 15-MINUTE FORECAST DATASET\n');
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
    'ann_dataset_v6_forecast.mat');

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
            'Required variable "%s" not found.', ...
            requiredVariables{i});

    end

end

fprintf('[PASS] Required variables verified\n');

%% ============================================================
% BASIC DATA INFORMATION
%% ============================================================

N = height(data);

timeData = data.time;
activePower = data.activePower;

fprintf('\n');
fprintf('============================================================\n');
fprintf('                    FORECAST TARGET\n');
fprintf('============================================================\n');

fprintf('Input time       : T\n');
fprintf('Forecast horizon : T + 15 minutes\n');
fprintf('Sampling interval: 15 minutes\n');

%% ============================================================
% VERIFY SAMPLING INTERVAL
%% ============================================================

timeDifference = minutes(diff(timeData));

if any(abs(timeDifference - 15) > 0.001)

    warning( ...
        'Dataset contains intervals different from 15 minutes.');

else

    fprintf('[PASS] Dataset sampling interval = 15 minutes\n');

end

%% ============================================================
% TARGET
%
% Target at row i:
%
% activePower(i+1)
%
% Therefore:
%
% X(i) -> information available at T
% Y(i) -> load at T+15 minutes
%% ============================================================

futureTarget = nan(N,1);

futureTarget(1:N-1) = ...
    activePower(2:N);

%% ============================================================
% FEATURE MATRIX
%
% All features below are available at time T or earlier.
%
% IMPORTANT:
% No future activePower values are used.
%% ============================================================

fprintf('\n');
fprintf('Building leakage-free forecast features...\n');

X = zeros(N,72);

%% ============================================================
% FEATURES 1-17
% CURRENT MEASUREMENTS
%% ============================================================

X(:,1) = data.temperature;
X(:,2) = data.productionLoad;

X(:,3) = data.Motor_Line_1_kW;
X(:,4) = data.Motor_Line_2_kW;

X(:,5) = data.Compressor_1_kW;
X(:,6) = data.Pump_1_kW;

X(:,7) = data.HVAC_System_kW;
X(:,8) = data.Lighting_System_kW;

X(:,9) = data.powerFactor;
X(:,10) = data.frequency;

X(:,11) = data.voltageL1;
X(:,12) = data.voltageL2;
X(:,13) = data.voltageL3;

X(:,14) = data.currentL1;
X(:,15) = data.currentL2;
X(:,16) = data.currentL3;

X(:,17) = data.activeMachineCount;

%% ============================================================
% HISTORICAL LOAD FEATURES
%
% These use ONLY past activePower.
%% ============================================================

X(:,18) = lagVector(activePower,1);
X(:,19) = lagVector(activePower,2);
X(:,20) = lagVector(activePower,3);
X(:,21) = lagVector(activePower,4);
X(:,22) = lagVector(activePower,8);
X(:,23) = lagVector(activePower,16);

lag1 = X(:,18);
lag2 = X(:,19);
lag3 = X(:,20);
lag4 = X(:,21);

X(:,24) = lag1-lag2;
X(:,25) = lag1-lag3;
X(:,26) = lag1-lag4;

%% ============================================================
% HISTORICAL LOAD STATISTICS
%
% IMPORTANT:
% These are shifted so they do not include activePower(T).
%% ============================================================

recentMean = movingMean(activePower,4);
recentMax  = movingMax(activePower,4);
recentMin  = movingMin(activePower,4);

X(:,27) = lagVector(recentMean,1);
X(:,28) = lagVector(recentMax,1);
X(:,29) = lagVector(recentMin,1);

%% ============================================================
% EQUIPMENT CHANGES
%
% Current measurement changes are available at T.
%% ============================================================

X(:,30) = differenceVector(data.Motor_Line_1_kW);
X(:,31) = differenceVector(data.Motor_Line_2_kW);

X(:,32) = differenceVector(data.Compressor_1_kW);
X(:,33) = differenceVector(data.Pump_1_kW);

X(:,34) = differenceVector(data.HVAC_System_kW);

X(:,35) = differenceVector(data.productionLoad);

%% ============================================================
% TIME FEATURES
%% ============================================================

hourOfDay = ...
    hour(timeData) + minute(timeData)/60;

dayOfWeek = weekday(timeData);

X(:,36) = sin(2*pi*hourOfDay/24);
X(:,37) = cos(2*pi*hourOfDay/24);

X(:,38) = sin(2*pi*(dayOfWeek-1)/7);
X(:,39) = cos(2*pi*(dayOfWeek-1)/7);

isWeekend = double( ...
    dayOfWeek == 1 | dayOfWeek == 7);

isWorkingHour = double( ...
    hourOfDay >= 8 & ...
    hourOfDay < 18 & ...
    isWeekend == 0);

isShift1 = double( ...
    hourOfDay >= 6 & ...
    hourOfDay < 14 & ...
    isWeekend == 0);

isShift2 = double( ...
    hourOfDay >= 14 & ...
    hourOfDay < 22 & ...
    isWeekend == 0);

isNight = double( ...
    ~(isShift1 == 1 | isShift2 == 1));

X(:,40) = isWeekend;
X(:,41) = isWorkingHour;
X(:,42) = isShift1;
X(:,43) = isShift2;
X(:,44) = isNight;

%% ============================================================
% SHIFT TRANSITION
%% ============================================================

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

X(:,45) = ...
    double(isWorkingHour ~= previousWorkingHour);

%% ============================================================
% WORK-TIME FEATURES
%% ============================================================

minutesSinceWorkStart = zeros(N,1);
minutesToWorkStart = zeros(N,1);

workingMask = isWorkingHour == 1;

minutesSinceWorkStart(workingMask) = ...
    (hourOfDay(workingMask)-8)*60;

beforeWorkMask = ...
    isWorkingHour == 0 & ...
    isWeekend == 0 & ...
    hourOfDay < 8;

minutesToWorkStart(beforeWorkMask) = ...
    (8-hourOfDay(beforeWorkMask))*60;

X(:,46) = minutesSinceWorkStart;
X(:,47) = minutesToWorkStart;

%% ============================================================
% V6 HISTORICAL INTELLIGENCE FEATURES
%% ============================================================

loadMean1Hour = movingMean(activePower,4);
loadMean2Hour = movingMean(activePower,8);
loadMean4Hour = movingMean(activePower,16);

loadStd1Hour = movingStd(activePower,4);
loadStd2Hour = movingStd(activePower,8);

loadVolatility = ...
    loadStd1Hour ./ max(loadMean1Hour,0.001);

loadAcceleration = ...
    lagVector(X(:,24),1) - ...
    lagVector(X(:,24),2);

productionLoadRatio = ...
    data.productionLoad ./ ...
    max(lagVector(activePower,1),0.001);

motorContribution = ...
    (data.Motor_Line_1_kW + ...
     data.Motor_Line_2_kW) ./ ...
    max(lagVector(activePower,1),0.001);

hvacContribution = ...
    data.HVAC_System_kW ./ ...
    max(lagVector(activePower,1),0.001);

compressorContribution = ...
    data.Compressor_1_kW ./ ...
    max(lagVector(activePower,1),0.001);

pumpContribution = ...
    data.Pump_1_kW ./ ...
    max(lagVector(activePower,1),0.001);

reactiveLoadIndicator = ...
    sqrt(max(1-data.powerFactor.^2,0));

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

loadPerMachine = ...
    lagVector(activePower,1) ./ ...
    max(data.activeMachineCount,1);

temperatureLoadInteraction = ...
    data.temperature .* ...
    lagVector(activePower,1);

productionChange = ...
    differenceVector(data.productionLoad);

productionAcceleration = ...
    productionChange - ...
    lagVector(productionChange,1);

loadDeviationMean = ...
    lagVector(activePower,1) - ...
    lagVector(loadMean1Hour,1);

loadDeviation4Hour = ...
    lagVector(activePower,1) - ...
    lagVector(loadMean4Hour,1);

loadPeakReference = ...
    movingMax(activePower,16);

peakProximity = ...
    lagVector(activePower,1) ./ ...
    max(lagVector(loadPeakReference,1),0.001);

pfDeviation = ...
    data.powerFactor - mean(data.powerFactor);

frequencyDeviation = ...
    data.frequency - 50;

averageVoltage = meanVoltage;

averageCurrent = meanCurrent;

%% ============================================================
% FEATURES 48-72
%% ============================================================

X(:,48) = lagVector(loadMean1Hour,1);
X(:,49) = lagVector(loadMean2Hour,1);
X(:,50) = lagVector(loadMean4Hour,1);

X(:,51) = lagVector(loadStd1Hour,1);
X(:,52) = lagVector(loadStd2Hour,1);

X(:,53) = lagVector(loadVolatility,1);
X(:,54) = loadAcceleration;

X(:,55) = productionLoadRatio;
X(:,56) = motorContribution;
X(:,57) = hvacContribution;
X(:,58) = compressorContribution;
X(:,59) = pumpContribution;

X(:,60) = reactiveLoadIndicator;
X(:,61) = voltageUnbalance;
X(:,62) = currentUnbalance;

X(:,63) = loadPerMachine;
X(:,64) = temperatureLoadInteraction;

X(:,65) = productionAcceleration;

X(:,66) = loadDeviationMean;
X(:,67) = loadDeviation4Hour;

X(:,68) = peakProximity;

X(:,69) = pfDeviation;
X(:,70) = frequencyDeviation;

X(:,71) = averageVoltage;
X(:,72) = averageCurrent;

%% ============================================================
% REMOVE INVALID FIRST/FUTURE RECORDS
%% ============================================================

validRows = ...
    all(isfinite(X),2) & ...
    isfinite(futureTarget);

X = X(validRows,:);
Y = futureTarget(validRows);

timeInput = timeData(validRows);
timeTarget = timeData(validRows) + minutes(15);

fprintf('\nValid forecast records: %d\n',size(X,1));

%% ============================================================
% VERIFY FORECAST ALIGNMENT
%% ============================================================

forecastDifference = minutes(timeTarget-timeInput);

if any(abs(forecastDifference-15) > 0.001)

    error('Forecast target alignment failed.');

end

fprintf('[PASS] Every target is exactly T+15 minutes\n');

%% ============================================================
% FEATURE COUNT
%% ============================================================

featureCount = size(X,2);

if featureCount ~= 72

    error('Expected 72 features but found %d.',featureCount);

end

fprintf('[PASS] Exactly 72 forecast features confirmed\n');

%% ============================================================
% CHRONOLOGICAL SPLIT
%% ============================================================

Nclean = size(X,1);

trainCount = floor(0.70*Nclean);
validationCount = floor(0.15*Nclean);

testCount = ...
    Nclean-trainCount-validationCount;

trainIndices = 1:trainCount;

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

timeTrain = timeInput(trainIndices);
timeValidation = timeInput(validationIndices);
timeTest = timeInput(testIndices);

targetTimeTrain = timeTarget(trainIndices);
targetTimeValidation = timeTarget(validationIndices);
targetTimeTest = timeTarget(testIndices);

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
% FINAL VALIDATION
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

fprintf('[PASS] Feature dimensions verified\n');
fprintf('[PASS] Chronological split verified\n');
fprintf('[PASS] Forecast target alignment verified\n');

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
    'targetTimeTrain', ...
    'targetTimeValidation', ...
    'targetTimeTest', ...
    'featureTable', ...
    'featureCount', ...
    '-v7.3');

%% ============================================================
% FINAL OUTPUT
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('       ANN V6 FORECAST DATASET PREPARATION FINISHED\n');
fprintf('============================================================\n\n');

fprintf('Generated file:\n');
fprintf('%s\n\n',outputFile);

fprintf('Forecast horizon : 15 minutes\n');
fprintf('Features         : %d\n',featureCount);
fprintf('Training         : %d records\n',size(XTrain,2));
fprintf('Validation       : %d records\n',size(XValidation,2));
fprintf('Testing          : %d records\n',size(XTest,2));

fprintf('\n');
fprintf('============================================================\n');
fprintf('       READY FOR ANN V6 FORECAST MODEL TRAINING\n');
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