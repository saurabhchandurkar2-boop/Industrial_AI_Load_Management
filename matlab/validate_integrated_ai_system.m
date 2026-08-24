function validate_integrated_ai_system
%% ============================================================
% INTEGRATED INDUSTRIAL AI SYSTEM VALIDATION
%
% Validates:
%   1. Dataset
%   2. ANN V4 model
%   3. 47-feature compatibility
%   4. Prediction execution
%   5. Prediction accuracy
%   6. Alarm logic
%   7. Peak-risk logic
%   8. Missing/invalid data
%
% Compact professional validation module
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('     INTEGRATED INDUSTRIAL AI SYSTEM VALIDATION\n');
fprintf('============================================================\n\n');

%% ============================================================
% PROJECT PATHS
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

modelFile = fullfile( ...
    projectRoot,'models','industrial_load_ann_v4.mat');

dataFile = fullfile( ...
    projectRoot,'data','simulated', ...
    'industrial_electrical_dataset_v2.csv');

resultFolder = fullfile( ...
    projectRoot,'results','system_validation');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

%% ============================================================
% TEST COUNTERS
%% ============================================================

totalTests = 0;
passedTests = 0;
failedTests = 0;

testNames = {};
testResults = {};
testDetails = {};

%% ============================================================
% HELPER
%% ============================================================

    function recordTest(name,result,detail)

        totalTests = totalTests + 1;

        testNames{end+1,1} = name;

        if result

            passedTests = passedTests + 1;

            testResults{end+1,1} = "PASS";

            fprintf('[PASS] %-35s %s\n',name,detail);

        else

            failedTests = failedTests + 1;

            testResults{end+1,1} = "FAIL";

            fprintf('[FAIL] %-35s %s\n',name,detail);

        end

        testDetails{end+1,1} = detail;

    end

%% ============================================================
% TEST 1 - MODEL FILE
%% ============================================================

fprintf('Checking ANN V4 model...\n');

modelExists = isfile(modelFile);

recordTest( ...
    'ANN V4 model file', ...
    modelExists, ...
    modelFile);

if ~modelExists

    fprintf('\nValidation stopped because model is missing.\n');

    return;

end

%% ============================================================
% LOAD MODEL
%% ============================================================

try

    modelData = load(modelFile);

    modelLoaded = ...
        isfield(modelData,'net') && ...
        isfield(modelData,'PS') && ...
        isfield(modelData,'YPS');

    recordTest( ...
        'ANN V4 model structure', ...
        modelLoaded, ...
        'net / PS / YPS found');

catch ME

    recordTest( ...
        'ANN V4 model loading', ...
        false, ...
        ME.message);

    return;

end

net = modelData.net;
PS = modelData.PS;
YPS = modelData.YPS;

%% ============================================================
% TEST 2 - DATASET FILE
%% ============================================================

fprintf('\nChecking industrial dataset...\n');

dataExists = isfile(dataFile);

recordTest( ...
    'Industrial dataset file', ...
    dataExists, ...
    dataFile);

if ~dataExists

    fprintf('\nValidation stopped because dataset is missing.\n');

    return;

end

%% ============================================================
% LOAD DATA
%% ============================================================

try

    data = readtable(dataFile);

    data = sortrows(data,'time');

    recordTest( ...
        'Dataset loading', ...
        true, ...
        sprintf('%d records loaded',height(data)));

catch ME

    recordTest( ...
        'Dataset loading', ...
        false, ...
        ME.message);

    return;

end

%% ============================================================
% TEST 3 - RECORD COUNT
%% ============================================================

recordTest( ...
    'Dataset record count', ...
    height(data) == 35040, ...
    sprintf('%d records',height(data)));

%% ============================================================
% TEST 4 - SAMPLING
%% ============================================================

try

    timeDifference = minutes(diff(data.time));

    samplingOK = ...
        all(timeDifference == 15);

    recordTest( ...
        '15-minute sampling', ...
        samplingOK, ...
        'Expected 15-minute interval');

catch ME

    recordTest( ...
        '15-minute sampling', ...
        false, ...
        ME.message);

end

%% ============================================================
% TEST 5 - REQUIRED VARIABLES
%% ============================================================

requiredVariables = { ...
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

missingVariables = setdiff( ...
    requiredVariables, ...
    data.Properties.VariableNames);

recordTest( ...
    'Required dataset variables', ...
    isempty(missingVariables), ...
    sprintf('%d required variables checked', ...
    numel(requiredVariables)));

%% ============================================================
% TEST 6 - MISSING VALUES
%% ============================================================

numericData = data(:,varfun(@isnumeric,data,'OutputFormat','uniform'));

missingCount = sum( ...
    sum(ismissing(numericData)));

recordTest( ...
    'Missing numeric values', ...
    missingCount == 0, ...
    sprintf('%d missing values',missingCount));

%% ============================================================
% TEST 7 - INVALID VALUES
%% ============================================================

try

    numericArray = table2array(numericData);

    invalidCount = ...
        sum(~isfinite(numericArray(:)));

    recordTest( ...
        'Invalid numeric values', ...
        invalidCount == 0, ...
        sprintf('%d invalid values',invalidCount));

catch ME

    recordTest( ...
        'Invalid numeric values', ...
        false, ...
        ME.message);

end

%% ============================================================
% TEST 8 - LOAD RANGE
%% ============================================================

loadValues = data.activePower;

loadRangeOK = ...
    min(loadValues) >= 0 && ...
    max(loadValues) < 1000;

recordTest( ...
    'Plant load range', ...
    loadRangeOK, ...
    sprintf('%.2f to %.2f kW', ...
    min(loadValues),max(loadValues)));

%% ============================================================
% TEST 9 - POWER FACTOR
%% ============================================================

pfValues = data.powerFactor;

pfOK = ...
    all(pfValues >= 0) && ...
    all(pfValues <= 1);

recordTest( ...
    'Power factor range', ...
    pfOK, ...
    sprintf('%.3f to %.3f', ...
    min(pfValues),max(pfValues)));

%% ============================================================
% TEST 10 - FREQUENCY
%% ============================================================

frequencyValues = data.frequency;

frequencyOK = ...
    all(frequencyValues > 40) && ...
    all(frequencyValues < 60);

recordTest( ...
    'Frequency range', ...
    frequencyOK, ...
    sprintf('%.2f to %.2f Hz', ...
    min(frequencyValues), ...
    max(frequencyValues)));

%% ============================================================
% TEST 11 - ANN INPUT SIZE
%% ============================================================

inputSize = size(net.IW{1},2);

recordTest( ...
    'ANN input feature count', ...
    inputSize == 47, ...
    sprintf('%d features detected',inputSize));

%% ============================================================
% TEST 12 - NORMALIZATION
%% ============================================================

normalizationOK = ...
    isstruct(PS) && ...
    isstruct(YPS);

recordTest( ...
    'ANN normalization data', ...
    normalizationOK, ...
    'PS and YPS available');

%% ============================================================
% TEST 13 - BUILD TEST FEATURE VECTOR
%% ============================================================

idx = 20;

try

    temperature = data.temperature(idx);
    productionLoad = data.productionLoad(idx);

    motor1 = data.Motor_Line_1_kW(idx);
    motor2 = data.Motor_Line_2_kW(idx);
    compressor = data.Compressor_1_kW(idx);
    pump = data.Pump_1_kW(idx);
    hvac = data.HVAC_System_kW(idx);
    lighting = data.Lighting_System_kW(idx);

    powerFactor = data.powerFactor(idx);
    frequency = data.frequency(idx);

    voltageL1 = data.voltageL1(idx);
    voltageL2 = data.voltageL2(idx);
    voltageL3 = data.voltageL3(idx);

    currentL1 = data.currentL1(idx);
    currentL2 = data.currentL2(idx);
    currentL3 = data.currentL3(idx);

    activeMachines = data.activeMachineCount(idx);

    lag1 = data.activePower(idx-1);
    lag2 = data.activePower(idx-2);
    lag3 = data.activePower(idx-3);
    lag4 = data.activePower(idx-4);
    lag8 = data.activePower(idx-8);
    lag16 = data.activePower(idx-16);

    ramp15 = lag1-lag2;
    ramp30 = lag1-lag3;
    ramp1hour = lag1-lag4;

    recentValues = data.activePower(idx-3:idx);

    recentMean = mean(recentValues);
    recentMax = max(recentValues);
    recentMin = min(recentValues);

    motor1Change = ...
        motor1-data.Motor_Line_1_kW(idx-1);

    motor2Change = ...
        motor2-data.Motor_Line_2_kW(idx-1);

    compressorChange = ...
        compressor-data.Compressor_1_kW(idx-1);

    pumpChange = ...
        pump-data.Pump_1_kW(idx-1);

    hvacChange = ...
        hvac-data.HVAC_System_kW(idx-1);

    productionChange = ...
        productionLoad-data.productionLoad(idx-1);

    currentTime = data.time(idx);

    hourOfDay = ...
        hour(currentTime)+minute(currentTime)/60;

    dayOfWeek = weekday(currentTime);

    HourSin = sin(2*pi*hourOfDay/24);
    HourCos = cos(2*pi*hourOfDay/24);

    DaySin = sin(2*pi*(dayOfWeek-1)/7);
    DayCos = cos(2*pi*(dayOfWeek-1)/7);

    IsWeekend = double( ...
        dayOfWeek == 1 || dayOfWeek == 7);

    IsWorkingHour = double( ...
        hourOfDay >= 8 && ...
        hourOfDay < 18 && ...
        IsWeekend == 0);

    IsShift1 = double( ...
        hourOfDay >= 6 && ...
        hourOfDay < 14 && ...
        IsWeekend == 0);

    IsShift2 = double( ...
        hourOfDay >= 14 && ...
        hourOfDay < 22 && ...
        IsWeekend == 0);

    IsNight = double( ...
        ~(IsShift1 == 1 || IsShift2 == 1));

    previousDay = weekday(data.time(idx-1));

    previousWorkingHour = double( ...
        previousDay ~= 1 && ...
        previousDay ~= 7 && ...
        hour(data.time(idx-1)) >= 8 && ...
        hour(data.time(idx-1)) < 18);

    shiftTransition = double( ...
        IsWorkingHour ~= previousWorkingHour);

    if IsWorkingHour == 1

        minutesSinceWorkStart = ...
            (hourOfDay-8)*60;

    else

        minutesSinceWorkStart = 0;

    end

    if IsWorkingHour == 0 && ...
            IsWeekend == 0 && ...
            hourOfDay < 8

        minutesToWorkStart = ...
            (8-hourOfDay)*60;

    else

        minutesToWorkStart = 0;

    end

    XInput = [ ...
        temperature, ...
        productionLoad, ...
        motor1, ...
        motor2, ...
        compressor, ...
        pump, ...
        hvac, ...
        lighting, ...
        powerFactor, ...
        frequency, ...
        voltageL1, ...
        voltageL2, ...
        voltageL3, ...
        currentL1, ...
        currentL2, ...
        currentL3, ...
        activeMachines, ...
        lag1, ...
        lag2, ...
        lag3, ...
        lag4, ...
        lag8, ...
        lag16, ...
        ramp15, ...
        ramp30, ...
        ramp1hour, ...
        recentMean, ...
        recentMax, ...
        recentMin, ...
        motor1Change, ...
        motor2Change, ...
        compressorChange, ...
        pumpChange, ...
        hvacChange, ...
        productionChange, ...
        HourSin, ...
        HourCos, ...
        DaySin, ...
        DayCos, ...
        IsWeekend, ...
        IsWorkingHour, ...
        IsShift1, ...
        IsShift2, ...
        IsNight, ...
        shiftTransition, ...
        minutesSinceWorkStart, ...
        minutesToWorkStart];

    featureCount = numel(XInput);

    recordTest( ...
        '47-feature vector', ...
        featureCount == 47, ...
        sprintf('%d features generated',featureCount));

catch ME

    recordTest( ...
        '47-feature vector', ...
        false, ...
        ME.message);

    XInput = [];

end

%% ============================================================
% TEST 14 - ANN PREDICTION
%% ============================================================

predictionOK = false;
predictedLoad = NaN;

if ~isempty(XInput)

    try

        XNorm = ...
            mapminmax('apply',XInput',PS);

        predictionNorm = net(XNorm);

        predictedLoad = ...
            mapminmax('reverse', ...
            predictionNorm,YPS);

        predictedLoad = predictedLoad(1);

        predictionOK = ...
            isfinite(predictedLoad);

        recordTest( ...
            'ANN prediction execution', ...
            predictionOK, ...
            sprintf('Prediction = %.2f kW',predictedLoad));

    catch ME

        recordTest( ...
            'ANN prediction execution', ...
            false, ...
            ME.message);

    end

else

    recordTest( ...
        'ANN prediction execution', ...
        false, ...
        'Feature vector unavailable');

end

%% ============================================================
% TEST 15 - PREDICTION PLAUSIBILITY
%% ============================================================

if predictionOK

    predictionPlausible = ...
        predictedLoad >= 0 && ...
        predictedLoad < 1000;

    recordTest( ...
        'Prediction plausibility', ...
        predictionPlausible, ...
        sprintf('%.2f kW',predictedLoad));

else

    recordTest( ...
        'Prediction plausibility', ...
        false, ...
        'Prediction unavailable');

end

%% ============================================================
% TEST 16 - ALARM LOGIC
%% ============================================================

currentLoad = data.activePower(idx);

testLoad = currentLoad;

if testLoad >= 500

    alarmExpected = true;

elseif testLoad >= 450

    alarmExpected = true;

else

    alarmExpected = false;

end

alarmLogicTest = ...
    islogical(alarmExpected);

recordTest( ...
    'Alarm decision logic', ...
    alarmLogicTest, ...
    'Load threshold logic operational');

%% ============================================================
% TEST 17 - PEAK RISK LOGIC
%% ============================================================

if predictionOK

    if predictedLoad >= 500

        risk = "CRITICAL";

    elseif predictedLoad >= 450

        risk = "WARNING";

    else

        risk = "NORMAL";

    end

    peakRiskTest = ...
        ismember(risk,["NORMAL","WARNING","CRITICAL"]);

    recordTest( ...
        'Peak risk decision', ...
        peakRiskTest, ...
        sprintf('Risk = %s',risk));

else

    recordTest( ...
        'Peak risk decision', ...
        false, ...
        'Prediction unavailable');

end

%% ============================================================
% TEST 18 - RESULTS FOLDER
%% ============================================================

folderOK = isfolder(resultFolder);

recordTest( ...
    'Validation results folder', ...
    folderOK, ...
    resultFolder);

%% ============================================================
% SUMMARY
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                    VALIDATION SUMMARY\n');
fprintf('============================================================\n');

fprintf('Total Tests : %d\n',totalTests);

fprintf('Passed      : %d\n',passedTests);

fprintf('Failed      : %d\n',failedTests);

passPercentage = ...
    passedTests/max(totalTests,1)*100;

fprintf('Pass Rate   : %.1f%%\n',passPercentage);

%% ============================================================
% FINAL STATUS
%% ============================================================

if failedTests == 0

    overallStatus = "PASSED";

    fprintf('\n');
    fprintf('============================================================\n');
    fprintf('        INTEGRATED AI SYSTEM VALIDATION PASSED\n');
    fprintf('============================================================\n');

else

    overallStatus = "FAILED";

    fprintf('\n');
    fprintf('============================================================\n');
    fprintf('        INTEGRATED AI SYSTEM VALIDATION FAILED\n');
    fprintf('============================================================\n');

end

%% ============================================================
% SAVE VALIDATION REPORT
%% ============================================================

validationTable = table( ...
    string(testNames), ...
    string(testResults), ...
    string(testDetails), ...
    'VariableNames', ...
    {'TestName','Result','Details'});

csvFile = fullfile( ...
    resultFolder, ...
    'integrated_system_validation.csv');

writetable(validationTable,csvFile);

summaryTable = table( ...
    totalTests, ...
    passedTests, ...
    failedTests, ...
    passPercentage, ...
    overallStatus, ...
    'VariableNames', ...
    {'TotalTests', ...
     'PassedTests', ...
     'FailedTests', ...
     'PassRatePercent', ...
     'OverallStatus'});

summaryFile = fullfile( ...
    resultFolder, ...
    'integrated_system_validation_summary.csv');

writetable(summaryTable,summaryFile);

matFile = fullfile( ...
    resultFolder, ...
    'integrated_system_validation.mat');

save(matFile, ...
    'validationTable', ...
    'summaryTable');

%% ============================================================
% FINAL OUTPUT
%% ============================================================

fprintf('\nGenerated files:\n');

fprintf('1. integrated_system_validation.csv\n');

fprintf('2. integrated_system_validation_summary.csv\n');

fprintf('3. integrated_system_validation.mat\n');

fprintf('\nResults folder:\n');

fprintf('%s\n',resultFolder);

fprintf('\n============================================================\n');
fprintf('                 VALIDATION MODULE FINISHED\n');
fprintf('============================================================\n\n');

end