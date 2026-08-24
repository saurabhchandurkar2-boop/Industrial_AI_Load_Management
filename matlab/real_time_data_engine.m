function real_time_data_engine
%% ============================================================
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% REAL-TIME DATA ENGINE
%
% Purpose:
%   Simulates a real industrial data acquisition layer.
%
% Architecture:
%   Industrial Data
%        ↓
%   Real-Time Data Engine
%        ↓
%   Data Validation
%        ↓
%   ANN V4 Prediction
%        ↓
%   Predictive Monitoring
%
% This module is designed so that the simulated input can
% later be replaced by PLC / Modbus / IoT / energy-meter data.
% ============================================================

clc;
close all;

fprintf('\n');
fprintf('============================================================\n');
fprintf('       INDUSTRIAL AI LOAD MANAGEMENT SYSTEM\n');
fprintf('                 REAL-TIME DATA ENGINE\n');
fprintf('============================================================\n\n');

%% ============================================================
% PROJECT PATHS
% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

dataFile = fullfile( ...
    projectRoot,'data','simulated', ...
    'industrial_electrical_dataset_v2.csv');

modelFile = fullfile( ...
    projectRoot,'models', ...
    'industrial_load_ann_v4.mat');

resultFolder = fullfile( ...
    projectRoot,'results', ...
    'real_time');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

%% ============================================================
% REAL-TIME SETTINGS
% ============================================================

SAMPLE_INTERVAL_MINUTES = 15;

HIGH_LOAD_LIMIT = 500;
WARNING_LOAD_LIMIT = 450;

RAPID_INCREASE_LIMIT = 30;

LOW_POWER_FACTOR_LIMIT = 0.85;

LOW_FREQUENCY_LIMIT = 49;
HIGH_FREQUENCY_LIMIT = 51;

VOLTAGE_LOW_LIMIT = 210;
VOLTAGE_HIGH_LIMIT = 250;

%% ============================================================
% FILE CHECK
% ============================================================

fprintf('Checking project files...\n');

if ~isfile(dataFile)
    error('Industrial dataset not found:\n%s',dataFile);
end

if ~isfile(modelFile)
    error('ANN V4 model not found:\n%s',modelFile);
end

fprintf('All required files found.\n');

%% ============================================================
% LOAD DATA
% ============================================================

fprintf('\nLoading industrial dataset...\n');

data = readtable(dataFile);

data = sortrows(data,'time');

fprintf('Dataset loaded successfully.\n');
fprintf('Total records: %d\n',height(data));

%% ============================================================
% LOAD ANN V4
% ============================================================

fprintf('\nLoading ANN V4 model...\n');

modelData = load(modelFile);

net = modelData.net;
PS = modelData.PS;
YPS = modelData.YPS;

fprintf('ANN V4 loaded successfully.\n');
fprintf('Feature architecture: 47 features.\n');

%% ============================================================
% SELECT STARTING RECORD
% ============================================================

currentIndex = 20;

totalRecords = height(data);

%% ============================================================
% REAL-TIME RESULT STORAGE
% ============================================================

resultTime = NaT(0,1);

actualLoad = [];
predictedLoad = [];

powerFactorValues = [];
frequencyValues = [];

voltageL1Values = [];
voltageL2Values = [];
voltageL3Values = [];

alarmCount = [];

%% ============================================================
% START REAL-TIME PROCESSING
% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('              REAL-TIME PROCESSING STARTED\n');
fprintf('============================================================\n');

fprintf('\nSampling interval: %d minutes\n', ...
    SAMPLE_INTERVAL_MINUTES);

fprintf('Starting record: %d / %d\n', ...
    currentIndex,totalRecords);

%% ============================================================
% PROCESS SIMULATED REAL-TIME STREAM
%
% We process a limited number of records during this test.
% Later this section can be replaced by actual sensor input.
% ============================================================

TEST_RECORDS = min(20,totalRecords-currentIndex);

for step = 1:TEST_RECORDS

    idx = currentIndex + step;

    fprintf('\n------------------------------------------------------------\n');
    fprintf('REAL-TIME SAMPLE %d / %d\n',step,TEST_RECORDS);
    fprintf('------------------------------------------------------------\n');

    %% ========================================================
    % ACQUIRE CURRENT DATA
    % ========================================================

    timestamp = data.time(idx);

    currentLoad = data.activePower(idx);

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

    %% ========================================================
    % DATA VALIDATION
    % ========================================================

    validData = true;

    numericValues = [ ...
        currentLoad ...
        temperature ...
        productionLoad ...
        motor1 ...
        motor2 ...
        compressor ...
        pump ...
        hvac ...
        lighting ...
        powerFactor ...
        frequency ...
        voltageL1 ...
        voltageL2 ...
        voltageL3 ...
        currentL1 ...
        currentL2 ...
        currentL3 ...
        activeMachines];

    if any(~isfinite(numericValues))

        validData = false;

        fprintf('DATA QUALITY: INVALID / NaN detected.\n');

    end

    if powerFactor < 0 || powerFactor > 1

        validData = false;

        fprintf('DATA QUALITY: Invalid power factor.\n');

    end

    if frequency < 40 || frequency > 60

        validData = false;

        fprintf('DATA QUALITY: Frequency outside expected range.\n');

    end

    if any([voltageL1 voltageL2 voltageL3] <= 0)

        validData = false;

        fprintf('DATA QUALITY: Invalid voltage detected.\n');

    end

    if currentLoad < 0

        validData = false;

        fprintf('DATA QUALITY: Negative load detected.\n');

    end

    if validData

        fprintf('DATA QUALITY: VALID\n');

    end

    %% ========================================================
    % DISPLAY LIVE MEASUREMENTS
    % ========================================================

    fprintf('\nTimestamp       : %s\n',char(timestamp));

    fprintf('Current Load    : %.2f kW\n',currentLoad);

    fprintf('Temperature     : %.2f deg C\n',temperature);

    fprintf('Production Load : %.2f kW\n',productionLoad);

    fprintf('Power Factor    : %.3f\n',powerFactor);

    fprintf('Frequency       : %.2f Hz\n',frequency);

    fprintf('Voltage L1      : %.2f V\n',voltageL1);

    fprintf('Voltage L2      : %.2f V\n',voltageL2);

    fprintf('Voltage L3      : %.2f V\n',voltageL3);

    fprintf('Active Machines : %d\n',activeMachines);

    %% ========================================================
    % PREDICTIVE ALARM CHECK
    % ========================================================

    alarms = {};

    if currentLoad >= HIGH_LOAD_LIMIT

        alarms{end+1} = ...
            sprintf('CRITICAL LOAD: %.2f kW',currentLoad);

    elseif currentLoad >= WARNING_LOAD_LIMIT

        alarms{end+1} = ...
            sprintf('WARNING LOAD: %.2f kW',currentLoad);

    end

    if powerFactor < LOW_POWER_FACTOR_LIMIT

        alarms{end+1} = ...
            sprintf('LOW POWER FACTOR: %.3f',powerFactor);

    end

    if frequency < LOW_FREQUENCY_LIMIT || ...
            frequency > HIGH_FREQUENCY_LIMIT

        alarms{end+1} = ...
            sprintf('FREQUENCY ABNORMAL: %.2f Hz',frequency);

    end

    if any([voltageL1 voltageL2 voltageL3] < ...
            VOLTAGE_LOW_LIMIT)

        alarms{end+1} = ...
            'LOW PHASE VOLTAGE';

    end

    if any([voltageL1 voltageL2 voltageL3] > ...
            VOLTAGE_HIGH_LIMIT)

        alarms{end+1} = ...
            'HIGH PHASE VOLTAGE';

    end

    %% ========================================================
    % LOAD RAMP DETECTION
    % ========================================================

    if idx > 1

        previousLoad = data.activePower(idx-1);

        loadRamp = currentLoad - previousLoad;

        fprintf('Load Change     : %+.2f kW\n',loadRamp);

        if loadRamp > RAPID_INCREASE_LIMIT

            alarms{end+1} = ...
                sprintf('RAPID LOAD RISE: +%.2f kW',loadRamp);

        end

    else

        loadRamp = 0;

    end

    %% ========================================================
    % ANN PREDICTION
    % ========================================================

    predictedLoadValue = NaN;

    if validData

        %% Historical values

        lag1 = data.activePower(idx-1);
        lag2 = data.activePower(idx-2);
        lag3 = data.activePower(idx-3);
        lag4 = data.activePower(idx-4);
        lag8 = data.activePower(idx-8);
        lag16 = data.activePower(idx-16);

        %% Load ramps

        ramp15 = lag1-lag2;

        ramp30 = lag1-lag3;

        ramp1hour = lag1-lag4;

        %% Recent statistics

        recentValues = data.activePower(idx-3:idx);

        recentMean = mean(recentValues);

        recentMax = max(recentValues);

        recentMin = min(recentValues);

        %% Machine changes

        motor1Change = ...
            data.Motor_Line_1_kW(idx) - ...
            data.Motor_Line_1_kW(idx-1);

        motor2Change = ...
            data.Motor_Line_2_kW(idx) - ...
            data.Motor_Line_2_kW(idx-1);

        compressorChange = ...
            data.Compressor_1_kW(idx) - ...
            data.Compressor_1_kW(idx-1);

        pumpChange = ...
            data.Pump_1_kW(idx) - ...
            data.Pump_1_kW(idx-1);

        hvacChange = ...
            data.HVAC_System_kW(idx) - ...
            data.HVAC_System_kW(idx-1);

        productionChange = ...
            data.productionLoad(idx) - ...
            data.productionLoad(idx-1);

        %% Time features

        currentTime = data.time(idx);

        hourOfDay = hour(currentTime) + ...
            minute(currentTime)/60;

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

        %% EXACT 47 FEATURES

        XInput = [ ...
            temperature ...
            productionLoad ...
            motor1 ...
            motor2 ...
            compressor ...
            pump ...
            hvac ...
            lighting ...
            powerFactor ...
            frequency ...
            voltageL1 ...
            voltageL2 ...
            voltageL3 ...
            currentL1 ...
            currentL2 ...
            currentL3 ...
            activeMachines ...
            lag1 ...
            lag2 ...
            lag3 ...
            lag4 ...
            lag8 ...
            lag16 ...
            ramp15 ...
            ramp30 ...
            ramp1hour ...
            recentMean ...
            recentMax ...
            recentMin ...
            motor1Change ...
            motor2Change ...
            compressorChange ...
            pumpChange ...
            hvacChange ...
            productionChange ...
            HourSin ...
            HourCos ...
            DaySin ...
            DayCos ...
            IsWeekend ...
            IsWorkingHour ...
            IsShift1 ...
            IsShift2 ...
            IsNight ...
            shiftTransition ...
            minutesSinceWorkStart ...
            minutesToWorkStart];

        if numel(XInput) ~= 47

            error( ...
                'ANN feature mismatch. Expected 47, received %d.', ...
                numel(XInput));

        end

        %% Normalize

        XInputNorm = ...
            mapminmax('apply',XInput',PS);

        %% ANN prediction

        predictionNorm = net(XInputNorm);

        predictedLoadValue = ...
            mapminmax('reverse', ...
            predictionNorm,YPS);

        predictedLoadValue = predictedLoadValue(1);

        fprintf('\nANN V4 PREDICTION: %.2f kW\n', ...
            predictedLoadValue);

        %% Predictive alarm

        if predictedLoadValue >= HIGH_LOAD_LIMIT

            alarms{end+1} = sprintf( ...
                'AI PREDICTIVE CRITICAL: %.2f kW', ...
                predictedLoadValue);

        elseif predictedLoadValue >= WARNING_LOAD_LIMIT

            alarms{end+1} = sprintf( ...
                'AI PREDICTIVE WARNING: %.2f kW', ...
                predictedLoadValue);

        end

    end

    %% ========================================================
    % ALARM SUMMARY
    % ========================================================

    if isempty(alarms)

        fprintf('SYSTEM STATUS   : NORMAL\n');
        currentAlarmCount = 0;

    else

        fprintf('SYSTEM STATUS   : ALARM\n');

        fprintf('\nACTIVE ALARMS:\n');

        for a = 1:numel(alarms)

            fprintf('  %d. %s\n',a,alarms{a});

        end

        currentAlarmCount = numel(alarms);

    end

    %% ========================================================
    % STORE SAMPLE
    % ========================================================

    resultTime(end+1,1) = timestamp;

    actualLoad(end+1,1) = currentLoad;

    predictedLoad(end+1,1) = predictedLoadValue;

    powerFactorValues(end+1,1) = powerFactor;

    frequencyValues(end+1,1) = frequency;

    voltageL1Values(end+1,1) = voltageL1;

    voltageL2Values(end+1,1) = voltageL2;

    voltageL3Values(end+1,1) = voltageL3;

    alarmCount(end+1,1) = currentAlarmCount;

end

%% ============================================================
% CREATE REAL-TIME LOG
% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('              REAL-TIME SESSION SUMMARY\n');
fprintf('============================================================\n');

validPredictions = isfinite(predictedLoad);

if any(validPredictions)

    predictionError = ...
        predictedLoad(validPredictions) - ...
        actualLoad(validPredictions);

    sessionMAE = mean(abs(predictionError));

    sessionRMSE = ...
        sqrt(mean(predictionError.^2));

    fprintf('Prediction Samples : %d\n', ...
        sum(validPredictions));

    fprintf('Session MAE        : %.3f kW\n',sessionMAE);

    fprintf('Session RMSE       : %.3f kW\n',sessionRMSE);

else

    sessionMAE = NaN;
    sessionRMSE = NaN;

    fprintf('No valid predictions generated.\n');

end

fprintf('Total Alarms       : %d\n', ...
    sum(alarmCount));

%% ============================================================
% CREATE RESULT TABLE
% ============================================================

realTimeTable = table( ...
    resultTime, ...
    actualLoad, ...
    predictedLoad, ...
    powerFactorValues, ...
    frequencyValues, ...
    voltageL1Values, ...
    voltageL2Values, ...
    voltageL3Values, ...
    alarmCount, ...
    'VariableNames',{ ...
    'Time', ...
    'ActualLoad_kW', ...
    'PredictedLoad_kW', ...
    'PowerFactor', ...
    'Frequency_Hz', ...
    'VoltageL1_V', ...
    'VoltageL2_V', ...
    'VoltageL3_V', ...
    'AlarmCount'});

%% ============================================================
% SAVE REAL-TIME DATA
% ============================================================

csvFile = fullfile( ...
    resultFolder,'real_time_session_log.csv');

matFile = fullfile( ...
    resultFolder,'real_time_session_results.mat');

writetable(realTimeTable,csvFile);

save(matFile, ...
    'realTimeTable', ...
    'sessionMAE', ...
    'sessionRMSE');

%% ============================================================
% GENERATE REAL-TIME GRAPH
% ============================================================

fig = figure( ...
    'Name','Real-Time Load Monitoring', ...
    'NumberTitle','off');

plot(resultTime,actualLoad, ...
    'LineWidth',1.5);

hold on;

plot(resultTime,predictedLoad, ...
    'LineWidth',1.5);

yline(HIGH_LOAD_LIMIT,'--', ...
    'Critical Limit');

yline(WARNING_LOAD_LIMIT,'--', ...
    'Warning Limit');

hold off;

grid on;

xlabel('Time');

ylabel('Load (kW)');

title('Real-Time Actual vs ANN V4 Predicted Load');

legend( ...
    'Actual Load', ...
    'ANN V4 Prediction', ...
    'Critical Limit', ...
    'Warning Limit', ...
    'Location','best');

graphFile = fullfile( ...
    resultFolder,'real_time_load_prediction.png');

saveas(fig,graphFile);

close(fig);

%% ============================================================
% FINAL OUTPUT
% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('           REAL-TIME DATA ENGINE COMPLETED\n');
fprintf('============================================================\n\n');

fprintf('Generated files:\n');

fprintf('1. real_time_session_log.csv\n');

fprintf('2. real_time_session_results.mat\n');

fprintf('3. real_time_load_prediction.png\n');

fprintf('\nResults folder:\n');

fprintf('%s\n',resultFolder);

fprintf('\n');
fprintf('The real-time engine is ready for future integration with:\n');
fprintf('- PLC\n');
fprintf('- Modbus energy meters\n');
fprintf('- IoT sensors\n');
fprintf('- ESP32 / industrial gateways\n');
fprintf('- Live SCADA data\n');

fprintf('\n============================================================\n');
fprintf('                  MODULE FINISHED\n');
fprintf('============================================================\n\n');

end