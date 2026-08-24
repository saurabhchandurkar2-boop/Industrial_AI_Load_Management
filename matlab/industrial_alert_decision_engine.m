function industrial_alert_decision_engine
%% ============================================================
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% INDUSTRIAL ALERT & DECISION ENGINE
%
% ANN V4 | 47 Features
% Converts AI predictions + electrical conditions into
% industrial alerts and recommended actions.
% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('       INDUSTRIAL AI LOAD MANAGEMENT SYSTEM\n');
fprintf('          ALERT & DECISION ENGINE\n');
fprintf('============================================================\n\n');

%% ============================================================
% PROJECT PATHS
% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

modelFile = fullfile( ...
    projectRoot,'models','industrial_load_ann_v4.mat');

dataFile = fullfile( ...
    projectRoot,'data','simulated', ...
    'industrial_electrical_dataset_v2.csv');

resultFolder = fullfile( ...
    projectRoot,'results','alert_decision');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

fprintf('Checking project files...\n');

if ~isfile(modelFile)
    error('ANN V4 model not found:\n%s',modelFile);
end

if ~isfile(dataFile)
    error('Industrial dataset not found:\n%s',dataFile);
end

fprintf('All required files found.\n\n');

%% ============================================================
% LOAD ANN V4
% ============================================================

fprintf('Loading ANN V4 model...\n');

modelData = load(modelFile);

if ~isfield(modelData,'net') || ...
   ~isfield(modelData,'PS') || ...
   ~isfield(modelData,'YPS')

    error('ANN V4 model must contain net, PS and YPS.');
end

net = modelData.net;
PS  = modelData.PS;
YPS = modelData.YPS;

fprintf('ANN V4 loaded successfully.\n');
fprintf('Feature architecture: 47 features.\n\n');

%% ============================================================
% LOAD DATASET
% ============================================================

fprintf('Loading industrial dataset...\n');

data = readtable(dataFile);
data = sortrows(data,'time');

fprintf('Dataset loaded successfully.\n');
fprintf('Total records: %d\n\n',height(data));

requiredVariables = { ...
    'time', ...
    'activePower', ...
    'temperature', ...
    'productionLoad', ...
    'powerFactor', ...
    'frequency', ...
    'voltageL1', ...
    'voltageL2', ...
    'voltageL3', ...
    'currentL1', ...
    'currentL2', ...
    'currentL3', ...
    'activeMachineCount', ...
    'Motor_Line_1_kW', ...
    'Motor_Line_2_kW', ...
    'Compressor_1_kW', ...
    'Pump_1_kW', ...
    'HVAC_System_kW', ...
    'Lighting_System_kW'};

for k = 1:numel(requiredVariables)

    if ~ismember(requiredVariables{k},data.Properties.VariableNames)

        error('Required variable missing: %s', ...
            requiredVariables{k});

    end

end

%% ============================================================
% DECISION LIMITS
% ============================================================

HIGH_LOAD_LIMIT       = 500;
WARNING_LOAD_LIMIT    = 450;
RAPID_INCREASE_LIMIT  = 30;

LOW_POWER_FACTOR      = 0.85;

LOW_FREQUENCY         = 49;
HIGH_FREQUENCY        = 51;

LOW_VOLTAGE           = 210;
HIGH_VOLTAGE          = 250;

AI_WARNING_LIMIT      = 450;
AI_CRITICAL_LIMIT     = 500;

%% ============================================================
% PROCESSING SETTINGS
% ============================================================

startIndex = 20;

% Process a practical sample window for decision analysis.
% This can later be changed to the complete dataset.

numberOfSamples = min(1000,height(data)-startIndex+1);

endIndex = startIndex + numberOfSamples - 1;

fprintf('============================================================\n');
fprintf('             DECISION ENGINE STARTED\n');
fprintf('============================================================\n\n');

fprintf('Processing records: %d to %d\n', ...
    startIndex,endIndex);

fprintf('Samples processed: %d\n\n',numberOfSamples);

%% ============================================================
% RESULT STORAGE
% ============================================================

resultTime = NaT(numberOfSamples,1);

currentLoadArray   = NaN(numberOfSamples,1);
predictedLoadArray = NaN(numberOfSamples,1);
loadChangeArray    = NaN(numberOfSamples,1);

powerFactorArray = NaN(numberOfSamples,1);
frequencyArray   = NaN(numberOfSamples,1);

voltageL1Array = NaN(numberOfSamples,1);
voltageL2Array = NaN(numberOfSamples,1);
voltageL3Array = NaN(numberOfSamples,1);

alarmCountArray = zeros(numberOfSamples,1);

statusArray = strings(numberOfSamples,1);

primaryAlertArray = strings(numberOfSamples,1);

decisionArray = strings(numberOfSamples,1);

%% ============================================================
% PROCESS DATA
% ============================================================

for n = 1:numberOfSamples

    idx = startIndex + n - 1;

    currentTime = data.time(idx);

    currentLoad = data.activePower(idx);

    %% --------------------------------------------------------
    % CURRENT ELECTRICAL CONDITIONS
    % --------------------------------------------------------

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

    %% --------------------------------------------------------
    % HISTORICAL FEATURES
    % --------------------------------------------------------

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
    recentMax  = max(recentValues);
    recentMin  = min(recentValues);

    %% --------------------------------------------------------
    % MACHINE CHANGES
    % --------------------------------------------------------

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

    %% --------------------------------------------------------
    % TIME FEATURES
    % --------------------------------------------------------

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

    %% --------------------------------------------------------
    % EXACT 47 FEATURES
    % --------------------------------------------------------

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

    if numel(XInput) ~= 47

        error('47-feature architecture mismatch.');

    end

    %% --------------------------------------------------------
    % ANN PREDICTION
    % --------------------------------------------------------

    XNorm = mapminmax('apply',XInput',PS);

    predictionNorm = net(XNorm);

    predictedLoad = mapminmax( ...
        'reverse',predictionNorm,YPS);

    predictedLoad = predictedLoad(1);

    loadChange = predictedLoad-currentLoad;

    %% --------------------------------------------------------
    % ALERT COLLECTION
    % --------------------------------------------------------

    alerts = {};
    recommendations = {};

    %% Current load

    if currentLoad >= HIGH_LOAD_LIMIT

        alerts{end+1} = sprintf( ...
            'CRITICAL LOAD: %.2f kW',currentLoad);

        recommendations{end+1} = ...
            'Immediately reduce or reschedule non-critical loads.';

    elseif currentLoad >= WARNING_LOAD_LIMIT

        alerts{end+1} = sprintf( ...
            'WARNING LOAD: %.2f kW',currentLoad);

        recommendations{end+1} = ...
            'Prepare peak-load management actions.';

    end

    %% Rapid load increase

    if loadChange > RAPID_INCREASE_LIMIT

        alerts{end+1} = sprintf( ...
            'RAPID LOAD RISE: +%.2f kW',loadChange);

        recommendations{end+1} = ...
            'Check recently activated machines and large loads.';

    end

    %% AI predicted load

    if predictedLoad >= AI_CRITICAL_LIMIT

        alerts{end+1} = sprintf( ...
            'AI CRITICAL PREDICTION: %.2f kW', ...
            predictedLoad);

        recommendations{end+1} = ...
            'Pre-emptively schedule peak shaving or load shifting.';

    elseif predictedLoad >= AI_WARNING_LIMIT

        alerts{end+1} = sprintf( ...
            'AI PREDICTIVE WARNING: %.2f kW', ...
            predictedLoad);

        recommendations{end+1} = ...
            'Monitor upcoming load and prepare corrective action.';

    end

    %% Power factor

    if powerFactor < LOW_POWER_FACTOR

        alerts{end+1} = sprintf( ...
            'LOW POWER FACTOR: %.3f',powerFactor);

        recommendations{end+1} = ...
            'Inspect reactive power compensation and capacitor bank operation.';

    end

    %% Frequency

    if frequency < LOW_FREQUENCY || ...
            frequency > HIGH_FREQUENCY

        alerts{end+1} = sprintf( ...
            'FREQUENCY ABNORMAL: %.2f Hz',frequency);

        recommendations{end+1} = ...
            'Inspect supply frequency and grid/machine operating conditions.';

    end

    %% Voltage

    voltages = [voltageL1 voltageL2 voltageL3];

    if any(voltages < LOW_VOLTAGE)

        alerts{end+1} = ...
            'LOW PHASE VOLTAGE';

        recommendations{end+1} = ...
            'Inspect incoming supply and phase voltage balance.';

    end

    if any(voltages > HIGH_VOLTAGE)

        alerts{end+1} = ...
            'HIGH PHASE VOLTAGE';

        recommendations{end+1} = ...
            'Inspect voltage regulation and electrical supply conditions.';

    end

    %% Machine optimization

    machineLoads = [ ...
        motor1 motor2 compressor ...
        pump hvac lighting];

    machineNames = { ...
        'Motor Line 1', ...
        'Motor Line 2', ...
        'Compressor', ...
        'Pump', ...
        'HVAC', ...
        'Lighting'};

    [largestMachineLoad,largestMachineIndex] = ...
        max(machineLoads);

    if largestMachineLoad > 60

        recommendations{end+1} = sprintf( ...
            'Review %s because current load is %.2f kW.', ...
            machineNames{largestMachineIndex}, ...
            largestMachineLoad);

    end

    %% --------------------------------------------------------
    % DETERMINE SYSTEM STATUS
    % --------------------------------------------------------

    if currentLoad >= HIGH_LOAD_LIMIT || ...
            predictedLoad >= AI_CRITICAL_LIMIT

        systemStatus = "CRITICAL";

    elseif ~isempty(alerts)

        systemStatus = "ALARM";

    elseif predictedLoad >= AI_WARNING_LIMIT

        systemStatus = "WARNING";

    else

        systemStatus = "NORMAL";

    end

    %% --------------------------------------------------------
    % DETERMINE PRIMARY ALERT
    % --------------------------------------------------------

    if isempty(alerts)

        primaryAlert = "NONE";

    else

        primaryAlert = string(alerts{1});

    end

    %% --------------------------------------------------------
    % DECISION
    % --------------------------------------------------------

    if systemStatus == "CRITICAL"

        decision = ...
            "IMMEDIATE LOAD MANAGEMENT REQUIRED";

    elseif systemStatus == "ALARM"

        decision = ...
            "INVESTIGATE ACTIVE ALARMS";

    elseif systemStatus == "WARNING"

        decision = ...
            "MONITOR AND PREPARE PREVENTIVE ACTION";

    else

        decision = ...
            "CONTINUE NORMAL OPERATION";

    end

    %% --------------------------------------------------------
    % STORE RESULTS
    % --------------------------------------------------------

    resultTime(n) = currentTime;

    currentLoadArray(n) = currentLoad;

    predictedLoadArray(n) = predictedLoad;

    loadChangeArray(n) = loadChange;

    powerFactorArray(n) = powerFactor;

    frequencyArray(n) = frequency;

    voltageL1Array(n) = voltageL1;
    voltageL2Array(n) = voltageL2;
    voltageL3Array(n) = voltageL3;

    alarmCountArray(n) = numel(alerts);

    statusArray(n) = systemStatus;

    primaryAlertArray(n) = primaryAlert;

    decisionArray(n) = decision;

    %% --------------------------------------------------------
    % DISPLAY IMPORTANT EVENTS
    % --------------------------------------------------------

    if ~isempty(alerts) || ...
            systemStatus ~= "NORMAL"

        fprintf('\n');
        fprintf('------------------------------------------------------------\n');
        fprintf('DECISION EVENT %d / %d\n',n,numberOfSamples);
        fprintf('------------------------------------------------------------\n');

        fprintf('Time            : %s\n', ...
            char(currentTime));

        fprintf('Current Load    : %.2f kW\n', ...
            currentLoad);

        fprintf('AI Prediction   : %.2f kW\n', ...
            predictedLoad);

        fprintf('Load Difference : %+.2f kW\n', ...
            loadChange);

        fprintf('Power Factor    : %.3f\n', ...
            powerFactor);

        fprintf('System Status   : %s\n', ...
            systemStatus);

        if isempty(alerts)

            fprintf('Alerts          : NONE\n');

        else

            fprintf('ACTIVE ALERTS:\n');

            for a = 1:numel(alerts)

                fprintf('  %d. %s\n', ...
                    a,alerts{a});

            end

        end

        fprintf('DECISION        : %s\n', ...
            decision);

        if ~isempty(recommendations)

            fprintf('RECOMMENDATIONS:\n');

            for r = 1:numel(recommendations)

                fprintf('  %d. %s\n', ...
                    r,recommendations{r});

            end

        end

    end

end

%% ============================================================
% CREATE RESULT TABLE
% ============================================================

resultTable = table( ...
    resultTime, ...
    currentLoadArray, ...
    predictedLoadArray, ...
    loadChangeArray, ...
    powerFactorArray, ...
    frequencyArray, ...
    voltageL1Array, ...
    voltageL2Array, ...
    voltageL3Array, ...
    alarmCountArray, ...
    statusArray, ...
    primaryAlertArray, ...
    decisionArray, ...
    'VariableNames',{ ...
    'Time', ...
    'CurrentLoad_kW', ...
    'PredictedLoad_kW', ...
    'LoadDifference_kW', ...
    'PowerFactor', ...
    'Frequency_Hz', ...
    'VoltageL1_V', ...
    'VoltageL2_V', ...
    'VoltageL3_V', ...
    'AlarmCount', ...
    'SystemStatus', ...
    'PrimaryAlert', ...
    'Decision'});

%% ============================================================
% SAVE CSV
% ============================================================

csvFile = fullfile( ...
    resultFolder, ...
    'alert_decision_log.csv');

writetable(resultTable,csvFile);

%% ============================================================
% SUMMARY
% ============================================================

totalAlerts = sum(alarmCountArray);

criticalCount = sum(statusArray == "CRITICAL");
alarmCount = sum(statusArray == "ALARM");
warningCount = sum(statusArray == "WARNING");
normalCount = sum(statusArray == "NORMAL");

MAE = mean(abs( ...
    predictedLoadArray-currentLoadArray));

RMSE = sqrt(mean( ...
    (predictedLoadArray-currentLoadArray).^2));

%% ============================================================
% SUMMARY TABLE
% ============================================================

summaryMetric = { ...
    'Samples Processed'; ...
    'Total Alerts'; ...
    'Critical Events'; ...
    'Alarm Events'; ...
    'Warning Events'; ...
    'Normal Events'; ...
    'Prediction MAE (kW)'; ...
    'Prediction RMSE (kW)'};

summaryValue = [ ...
    numberOfSamples; ...
    totalAlerts; ...
    criticalCount; ...
    alarmCount; ...
    warningCount; ...
    normalCount; ...
    MAE; ...
    RMSE];

summaryTable = table( ...
    summaryMetric, ...
    summaryValue, ...
    'VariableNames', ...
    {'Metric','Value'});

summaryFile = fullfile( ...
    resultFolder, ...
    'alert_summary.csv');

writetable(summaryTable,summaryFile);

%% ============================================================
% SAVE MAT FILE
% ============================================================

matFile = fullfile( ...
    resultFolder, ...
    'alert_decision_results.mat');

save(matFile, ...
    'resultTable', ...
    'summaryTable', ...
    'MAE', ...
    'RMSE');

%% ============================================================
% ALERT STATISTICS GRAPH
% ============================================================

figure('Name', ...
    'Industrial AI Alert Statistics', ...
    'NumberTitle','off');

bar([ ...
    criticalCount ...
    alarmCount ...
    warningCount ...
    normalCount]);

set(gca, ...
    'XTick',1:4, ...
    'XTickLabel', ...
    {'Critical','Alarm','Warning','Normal'});

ylabel('Number of Samples');

title('Industrial AI Decision Status Statistics');

grid on;

saveas(gcf,fullfile( ...
    resultFolder, ...
    'decision_statistics.png'));

close(gcf);

%% ============================================================
% FINAL OUTPUT
% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('             DECISION ENGINE SUMMARY\n');
fprintf('============================================================\n');

fprintf('Samples Processed : %d\n',numberOfSamples);

fprintf('Total Alerts      : %d\n',totalAlerts);

fprintf('Critical Events   : %d\n',criticalCount);

fprintf('Alarm Events      : %d\n',alarmCount);

fprintf('Warning Events    : %d\n',warningCount);

fprintf('Normal Events     : %d\n',normalCount);

fprintf('Prediction MAE    : %.3f kW\n',MAE);

fprintf('Prediction RMSE   : %.3f kW\n',RMSE);

fprintf('\n');
fprintf('============================================================\n');
fprintf('        INDUSTRIAL ALERT & DECISION ENGINE COMPLETED\n');
fprintf('============================================================\n\n');

fprintf('Generated files:\n');

fprintf('1. alert_decision_log.csv\n');
fprintf('2. alert_summary.csv\n');
fprintf('3. decision_statistics.png\n');
fprintf('4. alert_decision_results.mat\n\n');

fprintf('Results folder:\n');
fprintf('%s\n\n',resultFolder);

fprintf('============================================================\n');
fprintf('                 MODULE FINISHED\n');
fprintf('============================================================\n');

end