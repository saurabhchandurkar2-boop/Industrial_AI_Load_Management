function predictive_peak_management
%% ============================================================
% PREDICTIVE PEAK MANAGEMENT
% Industrial AI Load Management System - V5
%
% Purpose:
%   Analyze ANN V4 predictions and identify upcoming peak-load
%   conditions before they become critical.
%
% Output:
%   - Predictive peak analysis
%   - Peak risk classification
%   - Recommended operator action
%   - CSV/MAT results
%   - Prediction trend plot
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('          INDUSTRIAL AI PREDICTIVE PEAK MANAGEMENT\n');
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
    projectRoot,'results','predictive_peak');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

%% ============================================================
% LIMITS
%% ============================================================

WARNING_LIMIT = 450;
CRITICAL_LIMIT = 500;
RAPID_RISE_LIMIT = 30;

%% ============================================================
% CHECK FILES
%% ============================================================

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
%% ============================================================

fprintf('Loading ANN V4 model...\n');

modelData = load(modelFile);

net = modelData.net;
PS = modelData.PS;
YPS = modelData.YPS;

fprintf('ANN V4 loaded successfully.\n');
fprintf('47-feature architecture confirmed.\n\n');

%% ============================================================
% LOAD DATA
%% ============================================================

fprintf('Loading industrial dataset...\n');

data = readtable(dataFile);
data = sortrows(data,'time');

fprintf('Dataset loaded: %d records.\n\n',height(data));

%% ============================================================
% ANALYSIS RANGE
%% ============================================================

startIndex = 17;
endIndex = height(data);

analysisCount = endIndex - startIndex + 1;

%% ============================================================
% PREALLOCATE
%% ============================================================

timeResult = NaT(analysisCount,1);

currentLoadResult = zeros(analysisCount,1);
predictedLoadResult = zeros(analysisCount,1);
predictionChangeResult = zeros(analysisCount,1);

riskResult = strings(analysisCount,1);
actionResult = strings(analysisCount,1);

%% ============================================================
% PROCESS DATA
%% ============================================================

fprintf('============================================================\n');
fprintf('              PREDICTIVE ANALYSIS STARTED\n');
fprintf('============================================================\n\n');

resultCounter = 0;

for idx = startIndex:endIndex

    resultCounter = resultCounter + 1;

    %% --------------------------------------------------------
    % CURRENT PARAMETERS
    %% --------------------------------------------------------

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
    %% --------------------------------------------------------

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
    %% --------------------------------------------------------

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

    %% --------------------------------------------------------
    % EXACT 47 FEATURES
    %% --------------------------------------------------------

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
        error('Feature mismatch. Expected 47 features.');
    end

    %% --------------------------------------------------------
    % ANN PREDICTION
    %% --------------------------------------------------------

    XInputANN = XInput';

    XInputNorm = ...
        mapminmax('apply',XInputANN,PS);

    predictionNorm = net(XInputNorm);

    predictedLoad = ...
        mapminmax('reverse', ...
        predictionNorm,YPS);

    predictedLoad = predictedLoad(1);

    currentLoad = data.activePower(idx);

    predictionChange = ...
        predictedLoad-currentLoad;

    %% --------------------------------------------------------
    % RISK CLASSIFICATION
    %% --------------------------------------------------------

    if predictedLoad >= CRITICAL_LIMIT

        risk = "CRITICAL";

        action = ...
            "Immediate peak-load management required. Reduce or reschedule non-critical loads.";

    elseif predictedLoad >= WARNING_LIMIT

        risk = "WARNING";

        action = ...
            "Prepare peak shaving. Review non-critical machines and HVAC operation.";

    elseif predictionChange >= RAPID_RISE_LIMIT

        risk = "ADVISORY";

        action = ...
            "Rapid load increase detected. Monitor upcoming load conditions.";

    else

        risk = "NORMAL";

        action = ...
            "No immediate peak-load action required.";

    end

    %% --------------------------------------------------------
    % STORE
    %% --------------------------------------------------------

    timeResult(resultCounter) = currentTime;

    currentLoadResult(resultCounter) = currentLoad;

    predictedLoadResult(resultCounter) = predictedLoad;

    predictionChangeResult(resultCounter) = predictionChange;

    riskResult(resultCounter) = risk;

    actionResult(resultCounter) = action;

    %% --------------------------------------------------------
    % DISPLAY IMPORTANT EVENTS ONLY
    %% --------------------------------------------------------

    if risk ~= "NORMAL"

        fprintf('%s | Current: %.2f kW | Predicted: %.2f kW | Risk: %s\n', ...
            datestr(currentTime), ...
            currentLoad, ...
            predictedLoad, ...
            risk);

        fprintf('Action: %s\n\n',action);

    end

end

%% ============================================================
% CREATE RESULT TABLE
%% ============================================================

resultTable = table( ...
    timeResult, ...
    currentLoadResult, ...
    predictedLoadResult, ...
    predictionChangeResult, ...
    riskResult, ...
    actionResult, ...
    'VariableNames', ...
    {'Time', ...
     'CurrentLoad_kW', ...
     'PredictedLoad_kW', ...
     'PredictionChange_kW', ...
     'PeakRisk', ...
     'RecommendedAction'});

%% ============================================================
% STATISTICS
%% ============================================================

criticalCount = sum(riskResult == "CRITICAL");
warningCount = sum(riskResult == "WARNING");
advisoryCount = sum(riskResult == "ADVISORY");
normalCount = sum(riskResult == "NORMAL");

[maxPredictedLoad,maxIndex] = max(predictedLoadResult);

peakTime = timeResult(maxIndex);

%% ============================================================
% DISPLAY SUMMARY
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('              PREDICTIVE PEAK SUMMARY\n');
fprintf('============================================================\n');

fprintf('\nTotal analysed records : %d\n',analysisCount);

fprintf('Normal conditions      : %d\n',normalCount);
fprintf('Advisory conditions    : %d\n',advisoryCount);
fprintf('Warning conditions     : %d\n',warningCount);
fprintf('Critical conditions    : %d\n',criticalCount);

fprintf('\nHighest predicted load : %.2f kW\n',maxPredictedLoad);
fprintf('Predicted peak time    : %s\n',datestr(peakTime));

fprintf('\n');

if maxPredictedLoad >= CRITICAL_LIMIT

    fprintf('OVERALL STATUS : CRITICAL PEAK RISK\n');
    fprintf('Recommendation : Immediate peak-load management required.\n');

elseif maxPredictedLoad >= WARNING_LIMIT

    fprintf('OVERALL STATUS : WARNING\n');
    fprintf('Recommendation : Prepare peak shaving and load scheduling.\n');

else

    fprintf('OVERALL STATUS : NORMAL\n');
    fprintf('Recommendation : Continue normal monitoring.\n');

end

%% ============================================================
% SAVE CSV
%% ============================================================

csvFile = fullfile( ...
    resultFolder, ...
    'predictive_peak_analysis.csv');

writetable(resultTable,csvFile);

%% ============================================================
% SAVE SUMMARY
%% ============================================================

summaryTable = table( ...
    analysisCount, ...
    normalCount, ...
    advisoryCount, ...
    warningCount, ...
    criticalCount, ...
    maxPredictedLoad, ...
    peakTime, ...
    'VariableNames', ...
    {'AnalysedRecords', ...
     'NormalCount', ...
     'AdvisoryCount', ...
     'WarningCount', ...
     'CriticalCount', ...
     'MaximumPredictedLoad_kW', ...
     'PredictedPeakTime'});

summaryFile = fullfile( ...
    resultFolder, ...
    'predictive_peak_summary.csv');

writetable(summaryTable,summaryFile);

%% ============================================================
% SAVE MAT FILE
%% ============================================================

matFile = fullfile( ...
    resultFolder, ...
    'predictive_peak_results.mat');

save(matFile, ...
    'resultTable', ...
    'summaryTable');

%% ============================================================
% PLOT
%% ============================================================

figure( ...
    'Name','AI Predictive Peak Management', ...
    'NumberTitle','off', ...
    'Position',[200 150 1000 550], ...
    'Color','w');

plot(timeResult,currentLoadResult, ...
    'LineWidth',1.2);

hold on;

plot(timeResult,predictedLoadResult, ...
    'LineWidth',1.2);

yline(WARNING_LIMIT,'--','Warning Limit');

yline(CRITICAL_LIMIT,'--','Critical Limit');

grid on;

xlabel('Time');

ylabel('Load (kW)');

title('Current vs ANN V4 Predicted Load');

legend( ...
    'Current Load', ...
    'ANN V4 Prediction', ...
    'Warning Limit', ...
    'Critical Limit', ...
    'Location','best');

hold off;

plotFile = fullfile( ...
    resultFolder, ...
    'predictive_peak_analysis.png');

exportgraphics(gcf,plotFile,'Resolution',150);

%% ============================================================
% FINAL OUTPUT
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('        PREDICTIVE PEAK MANAGEMENT COMPLETED\n');
fprintf('============================================================\n');

fprintf('\nGenerated files:\n');

fprintf('1. predictive_peak_analysis.csv\n');
fprintf('2. predictive_peak_summary.csv\n');
fprintf('3. predictive_peak_results.mat\n');
fprintf('4. predictive_peak_analysis.png\n');

fprintf('\nResults folder:\n%s\n',resultFolder);

fprintf('\n');
fprintf('============================================================\n');
fprintf('                  MODULE FINISHED\n');
fprintf('============================================================\n');

end