function industrial_ai_dashboard_v3_4
%% ============================================================
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% DASHBOARD V3.4 - INTEGRATED AI DECISION SUPPORT
%
% ANN V4 | 47 Features
% Real-Time Engine
% Alert & Decision Engine
%
% Compact Dashboard: 1000 x 650
% ============================================================

clc;

%% ============================================================
% PROJECT PATHS
% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

modelFile = fullfile( ...
    projectRoot,'models','industrial_load_ann_v4.mat');

dataFile = fullfile( ...
    projectRoot,'data','simulated', ...
    'industrial_electrical_dataset_v2.csv');

decisionFolder = fullfile( ...
    projectRoot,'results','alert_decision');

resultFolder = fullfile( ...
    projectRoot,'results','dashboard_v3_4');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

%% ============================================================
% LIMITS
% ============================================================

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

if ~isfile(modelFile)
    error('ANN V4 model not found:\n%s',modelFile);
end

if ~isfile(dataFile)
    error('Industrial dataset not found:\n%s',dataFile);
end

%% ============================================================
% LOAD MODEL
% ============================================================

modelData = load(modelFile);

net = modelData.net;
PS = modelData.PS;
YPS = modelData.YPS;

%% ============================================================
% LOAD DATA
% ============================================================

data = readtable(dataFile);
data = sortrows(data,'time');

if height(data) < 20
    error('Dataset does not contain enough rows.');
end

%% ============================================================
% LOAD DECISION RESULTS IF AVAILABLE
% ============================================================

decisionTable = table();

decisionFile = fullfile( ...
    decisionFolder,'alert_decision_log.csv');

if isfile(decisionFile)

    try

        decisionTable = readtable(decisionFile);

    catch

        decisionTable = table();

    end

end

%% ============================================================
% SIMULATION VARIABLES
% ============================================================

simIndex = 20;

isRunning = false;

simulationTimer = [];

lastPredictedLoad = NaN;

lastPredictionTime = NaT;

lastAlarmMessages = {};

lastDecision = "NORMAL";

lastRecommendation = "Continue normal operation.";

%% ============================================================
% MAIN WINDOW
% ============================================================

fig = uifigure( ...
    'Name','Industrial AI Load Management System - V3.4', ...
    'Position',[100 60 1000 650], ...
    'Color',[0.94 0.94 0.94], ...
    'Resize','on', ...
    'CloseRequestFcn',@closeDashboard);

%% ============================================================
% SCROLLABLE PANEL
% ============================================================

mainPanel = uipanel(fig, ...
    'Title','', ...
    'Position',[0 0 1000 650], ...
    'Scrollable','on');

CONTENT_HEIGHT = 920;

%% ============================================================
% TITLE
% ============================================================

uilabel(mainPanel, ...
    'Text','INDUSTRIAL AI LOAD MANAGEMENT SYSTEM', ...
    'Position',[230 865 540 25], ...
    'FontSize',17, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

uilabel(mainPanel, ...
    'Text','ANN V4 | 47-Feature AI Prediction | INTEGRATED DECISION SUPPORT', ...
    'Position',[220 845 560 18], ...
    'FontSize',9, ...
    'HorizontalAlignment','center');

%% ============================================================
% KPI CARDS
% ============================================================

p1 = uipanel(mainPanel, ...
    'Title','CURRENT LOAD', ...
    'Position',[20 785 180 50]);

currentLoadLabel = uilabel(p1, ...
    'Text','--- kW', ...
    'Position',[5 5 170 22], ...
    'FontSize',16, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

p2 = uipanel(mainPanel, ...
    'Title','AI PREDICTED', ...
    'Position',[210 785 180 50]);

predictedLoadLabel = uilabel(p2, ...
    'Text','--- kW', ...
    'Position',[5 5 170 22], ...
    'FontSize',16, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

p3 = uipanel(mainPanel, ...
    'Title','CHANGE', ...
    'Position',[400 785 180 50]);

loadChangeLabel = uilabel(p3, ...
    'Text','--- kW', ...
    'Position',[5 5 170 22], ...
    'FontSize',16, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

p4 = uipanel(mainPanel, ...
    'Title','STATUS', ...
    'Position',[590 785 180 50]);

statusLabel = uilabel(p4, ...
    'Text','READY', ...
    'Position',[5 5 170 22], ...
    'FontSize',15, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

p5 = uipanel(mainPanel, ...
    'Title','ALARMS', ...
    'Position',[780 785 200 50]);

alarmCountLabel = uilabel(p5, ...
    'Text','0 ACTIVE', ...
    'Position',[5 5 190 22], ...
    'FontSize',15, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

%% ============================================================
% SIMULATION CONTROL
% ============================================================

simulationPanel = uipanel(mainPanel, ...
    'Title','SIMULATION CONTROL', ...
    'Position',[20 725 960 50]);

simulationStatusLabel = uilabel(simulationPanel, ...
    'Text','SIMULATION STOPPED', ...
    'Position',[10 8 180 22], ...
    'FontWeight','bold');

simulationTimeLabel = uilabel(simulationPanel, ...
    'Text','Time: ---', ...
    'Position',[200 8 230 22], ...
    'FontWeight','bold');

simulationRecordLabel = uilabel(simulationPanel, ...
    'Text','Record: ---', ...
    'Position',[440 8 170 22], ...
    'FontWeight','bold');

simulationProgressLabel = uilabel(simulationPanel, ...
    'Text','Progress: 0%', ...
    'Position',[620 8 150 22], ...
    'FontWeight','bold');

%% ============================================================
% LOAD TREND GRAPH
% ============================================================

trendPanel = uipanel(mainPanel, ...
    'Title','PLANT LOAD TREND', ...
    'Position',[20 515 590 200]);

ax = uiaxes(trendPanel, ...
    'Position',[10 10 570 165]);

title(ax,'Industrial Load and AI Prediction');
xlabel(ax,'Time');
ylabel(ax,'Load (kW)');
grid(ax,'on');

%% ============================================================
% ALERT MONITOR
% ============================================================

alarmPanel = uipanel(mainPanel, ...
    'Title','INDUSTRIAL ALERT MONITOR', ...
    'Position',[625 515 355 200]);

alarmText = uitextarea(alarmPanel, ...
    'Position',[8 8 339 165], ...
    'Editable','off', ...
    'FontSize',10, ...
    'Value',{ ...
    'SYSTEM READY'; ...
    'No active alarms.'});

%% ============================================================
% ELECTRICAL PARAMETERS
% ============================================================

electricalPanel = uipanel(mainPanel, ...
    'Title','ELECTRICAL PARAMETERS', ...
    'Position',[20 350 285 150]);

uilabel(electricalPanel, ...
    'Text','Voltage L1:', ...
    'Position',[10 110 90 20]);

voltageL1Label = uilabel(electricalPanel, ...
    'Text','--- V', ...
    'Position',[105 110 160 20], ...
    'FontWeight','bold');

uilabel(electricalPanel, ...
    'Text','Voltage L2:', ...
    'Position',[10 80 90 20]);

voltageL2Label = uilabel(electricalPanel, ...
    'Text','--- V', ...
    'Position',[105 80 160 20], ...
    'FontWeight','bold');

uilabel(electricalPanel, ...
    'Text','Voltage L3:', ...
    'Position',[10 50 90 20]);

voltageL3Label = uilabel(electricalPanel, ...
    'Text','--- V', ...
    'Position',[105 50 160 20], ...
    'FontWeight','bold');

uilabel(electricalPanel, ...
    'Text','Frequency:', ...
    'Position',[10 20 90 20]);

frequencyLabel = uilabel(electricalPanel, ...
    'Text','--- Hz', ...
    'Position',[105 20 160 20], ...
    'FontWeight','bold');

%% ============================================================
% MACHINE MONITOR
% ============================================================

machinePanel = uipanel(mainPanel, ...
    'Title','MACHINE LOADS', ...
    'Position',[320 350 285 150]);

uilabel(machinePanel, ...
    'Text','Motor 1:', ...
    'Position',[10 110 80 20]);

motor1Label = uilabel(machinePanel, ...
    'Text','--- kW', ...
    'Position',[90 110 80 20], ...
    'FontWeight','bold');

uilabel(machinePanel, ...
    'Text','Motor 2:', ...
    'Position',[150 110 80 20]);

motor2Label = uilabel(machinePanel, ...
    'Text','--- kW', ...
    'Position',[225 110 55 20], ...
    'FontWeight','bold');

uilabel(machinePanel, ...
    'Text','Compressor:', ...
    'Position',[10 75 80 20]);

compressorLabel = uilabel(machinePanel, ...
    'Text','--- kW', ...
    'Position',[90 75 80 20], ...
    'FontWeight','bold');

uilabel(machinePanel, ...
    'Text','Pump:', ...
    'Position',[150 75 80 20]);

pumpLabel = uilabel(machinePanel, ...
    'Text','--- kW', ...
    'Position',[225 75 55 20], ...
    'FontWeight','bold');

uilabel(machinePanel, ...
    'Text','HVAC:', ...
    'Position',[10 40 80 20]);

hvacLabel = uilabel(machinePanel, ...
    'Text','--- kW', ...
    'Position',[90 40 80 20], ...
    'FontWeight','bold');

uilabel(machinePanel, ...
    'Text','Lighting:', ...
    'Position',[150 40 80 20]);

lightingLabel = uilabel(machinePanel, ...
    'Text','--- kW', ...
    'Position',[225 40 55 20], ...
    'FontWeight','bold');

uilabel(machinePanel, ...
    'Text','Machines:', ...
    'Position',[10 10 80 20]);

machinesLabel = uilabel(machinePanel, ...
    'Text','---', ...
    'Position',[90 10 80 20], ...
    'FontWeight','bold');

%% ============================================================
% AI INFORMATION
% ============================================================

aiPanel = uipanel(mainPanel, ...
    'Title','AI INFORMATION', ...
    'Position',[620 350 360 150]);

uilabel(aiPanel, ...
    'Text','Model:', ...
    'Position',[10 110 80 20]);

uilabel(aiPanel, ...
    'Text','ANN V4', ...
    'Position',[90 110 100 20], ...
    'FontWeight','bold');

uilabel(aiPanel, ...
    'Text','Features:', ...
    'Position',[200 110 70 20]);

uilabel(aiPanel, ...
    'Text','47', ...
    'Position',[275 110 60 20], ...
    'FontWeight','bold');

uilabel(aiPanel, ...
    'Text','Prediction Time:', ...
    'Position',[10 75 100 20]);

predictionTimeLabel = uilabel(aiPanel, ...
    'Text','---', ...
    'Position',[115 75 220 20], ...
    'FontWeight','bold');

uilabel(aiPanel, ...
    'Text','Deviation:', ...
    'Position',[10 40 100 20]);

predictionErrorLabel = uilabel(aiPanel, ...
    'Text','---', ...
    'Position',[115 40 220 20], ...
    'FontWeight','bold');

uilabel(aiPanel, ...
    'Text','Decision:', ...
    'Position',[10 10 100 20]);

decisionLabel = uilabel(aiPanel, ...
    'Text','NORMAL', ...
    'Position',[115 10 220 20], ...
    'FontWeight','bold');

%% ============================================================
% DECISION SUPPORT PANEL
% ============================================================

decisionPanel = uipanel(mainPanel, ...
    'Title','AI DECISION SUPPORT', ...
    'Position',[20 115 960 145]);

uilabel(decisionPanel, ...
    'Text','SYSTEM DECISION:', ...
    'Position',[20 105 130 20], ...
    'FontWeight','bold');

decisionMainLabel = uilabel(decisionPanel, ...
    'Text','CONTINUE NORMAL OPERATION', ...
    'Position',[155 105 760 20], ...
    'FontWeight','bold');

uilabel(decisionPanel, ...
    'Text','RECOMMENDED ACTION:', ...
    'Position',[20 70 140 20], ...
    'FontWeight','bold');

recommendationLabel = uilabel(decisionPanel, ...
    'Text','Continue normal operation.', ...
    'Position',[165 70 750 20]);

uilabel(decisionPanel, ...
    'Text','PRIMARY ALERT:', ...
    'Position',[20 35 120 20], ...
    'FontWeight','bold');

primaryAlertLabel = uilabel(decisionPanel, ...
    'Text','NONE', ...
    'Position',[145 35 770 20]);

uilabel(decisionPanel, ...
    'Text','ENGINE:', ...
    'Position',[20 5 100 20], ...
    'FontWeight','bold');

engineLabel = uilabel(decisionPanel, ...
    'Text','ANN V4 + ALERT & DECISION ENGINE', ...
    'Position',[120 5 500 20]);

%% ============================================================
% CONTROL BUTTONS
% ============================================================

uibutton(mainPanel, ...
    'push', ...
    'Text','START', ...
    'Position',[160 55 120 40], ...
    'FontSize',11, ...
    'FontWeight','bold', ...
    'ButtonPushedFcn',@startSimulation);

uibutton(mainPanel, ...
    'push', ...
    'Text','PAUSE', ...
    'Position',[290 55 120 40], ...
    'FontSize',11, ...
    'FontWeight','bold', ...
    'ButtonPushedFcn',@pauseSimulation);

uibutton(mainPanel, ...
    'push', ...
    'Text','NEXT 15 MIN', ...
    'Position',[420 55 130 40], ...
    'FontSize',11, ...
    'FontWeight','bold', ...
    'ButtonPushedFcn',@nextRecord);

uibutton(mainPanel, ...
    'push', ...
    'Text','SAVE RESULT', ...
    'Position',[560 55 130 40], ...
    'FontSize',11, ...
    'FontWeight','bold', ...
    'ButtonPushedFcn',@saveResult);

uibutton(mainPanel, ...
    'push', ...
    'Text','CLEAR ALARMS', ...
    'Position',[700 55 140 40], ...
    'FontSize',11, ...
    'FontWeight','bold', ...
    'ButtonPushedFcn',@clearAlarms);

%% ============================================================
% INITIALIZATION
% ============================================================

updateDashboard;

%% ============================================================
% UPDATE DASHBOARD
% ============================================================

    function updateDashboard

        if ~isvalid(fig)
            return;
        end

        idx = simIndex;

        %% Current load

        currentLoad = data.activePower(idx);

        currentLoadLabel.Text = ...
            sprintf('%.2f kW',currentLoad);

        %% Electrical

        voltageL1Label.Text = ...
            sprintf('%.2f V',data.voltageL1(idx));

        voltageL2Label.Text = ...
            sprintf('%.2f V',data.voltageL2(idx));

        voltageL3Label.Text = ...
            sprintf('%.2f V',data.voltageL3(idx));

        frequencyLabel.Text = ...
            sprintf('%.2f Hz',data.frequency(idx));

        %% Machines

        motor1Label.Text = ...
            sprintf('%.2f kW',data.Motor_Line_1_kW(idx));

        motor2Label.Text = ...
            sprintf('%.2f kW',data.Motor_Line_2_kW(idx));

        compressorLabel.Text = ...
            sprintf('%.2f kW',data.Compressor_1_kW(idx));

        pumpLabel.Text = ...
            sprintf('%.2f kW',data.Pump_1_kW(idx));

        hvacLabel.Text = ...
            sprintf('%.2f kW',data.HVAC_System_kW(idx));

        lightingLabel.Text = ...
            sprintf('%.2f kW',data.Lighting_System_kW(idx));

        machinesLabel.Text = ...
            sprintf('%d',data.activeMachineCount(idx));

        %% Time

        currentTime = data.time(idx);

        predictionTimeLabel.Text = ...
            char(currentTime);

        simulationTimeLabel.Text = ...
            ['Time: ' char(currentTime)];

        simulationRecordLabel.Text = ...
            sprintf('Record: %d / %d',idx,height(data));

        progress = ...
            (idx-1)/(height(data)-1)*100;

        simulationProgressLabel.Text = ...
            sprintf('Progress: %.1f%%',progress);

        %% Graph

        updateGraph(idx);

        %% Decision information from saved engine

        updateDecisionInformation(idx);

        %% Alarm check

        checkAlarms;

    end

%% ============================================================
% GRAPH UPDATE
% ============================================================

    function updateGraph(idx)

        if ~isvalid(ax)
            return;
        end

        startIdx = max(1,idx-95);

        try

            cla(ax);

            plot(ax, ...
                data.time(startIdx:idx), ...
                data.activePower(startIdx:idx), ...
                'LineWidth',1.5);

            hold(ax,'on');

            if ~isnan(lastPredictedLoad)

                plot(ax, ...
                    data.time(idx), ...
                    lastPredictedLoad, ...
                    'x', ...
                    'MarkerSize',8, ...
                    'LineWidth',2);

            end

            hold(ax,'off');

            grid(ax,'on');

        catch

            % Prevent graphics interaction errors from
            % interrupting dashboard operation.

        end

    end

%% ============================================================
% DECISION INFORMATION
% ============================================================

    function updateDecisionInformation(idx)

        if isempty(decisionTable)
            return;
        end

        if ~ismember('Time',decisionTable.Properties.VariableNames)
            return;
        end

        try

            currentTime = data.time(idx);

            [~,closestIndex] = min( ...
                abs(decisionTable.Time-currentTime));

            if isempty(closestIndex)
                return;
            end

            if ismember('SystemStatus', ...
                    decisionTable.Properties.VariableNames)

                lastDecision = string( ...
                    decisionTable.SystemStatus(closestIndex));

                decisionLabel.Text = char(lastDecision);

                decisionMainLabel.Text = ...
                    getDecisionText(lastDecision);

            end

            if ismember('Decision', ...
                    decisionTable.Properties.VariableNames)

                decisionMainLabel.Text = ...
                    char(string( ...
                    decisionTable.Decision(closestIndex)));

            end

            if ismember('PrimaryAlert', ...
                    decisionTable.Properties.VariableNames)

                primaryAlertLabel.Text = ...
                    char(string( ...
                    decisionTable.PrimaryAlert(closestIndex)));

            end

            lastRecommendation = ...
                getRecommendation(lastDecision);

            recommendationLabel.Text = ...
                lastRecommendation;

        catch

            % Keep dashboard running if result table
            % contains incompatible data.

        end

    end

%% ============================================================
% DECISION TEXT
% ============================================================

    function txt = getDecisionText(status)

        switch upper(string(status))

            case "CRITICAL"

                txt = 'IMMEDIATE LOAD MANAGEMENT REQUIRED';

            case "ALARM"

                txt = 'INVESTIGATE ACTIVE ALARMS';

            case "WARNING"

                txt = 'MONITOR AND PREPARE PREVENTIVE ACTION';

            otherwise

                txt = 'CONTINUE NORMAL OPERATION';

        end

    end

%% ============================================================
% RECOMMENDATION
% ============================================================

    function txt = getRecommendation(status)

        switch upper(string(status))

            case "CRITICAL"

                txt = ...
                    'Reduce or reschedule non-critical loads immediately.';

            case "ALARM"

                txt = ...
                    'Investigate electrical and load-related alarms.';

            case "WARNING"

                txt = ...
                    'Monitor predicted load and prepare preventive action.';

            otherwise

                txt = ...
                    'Continue normal operation and monitoring.';

        end

    end

%% ============================================================
% START SIMULATION
% ============================================================

    function startSimulation(~,~)

        if isRunning
            return;
        end

        if simIndex >= height(data)

            simIndex = 20;

            updateDashboard;

        end

        isRunning = true;

        simulationStatusLabel.Text = ...
            'SIMULATION RUNNING';

        simulationTimer = timer( ...
            'ExecutionMode','fixedRate', ...
            'Period',1, ...
            'TimerFcn',@simulationStep);

        start(simulationTimer);

    end

%% ============================================================
% PAUSE
% ============================================================

    function pauseSimulation(~,~)

        isRunning = false;

        simulationStatusLabel.Text = ...
            'SIMULATION PAUSED';

        if ~isempty(simulationTimer)

            try

                if isvalid(simulationTimer)

                    stop(simulationTimer);
                    delete(simulationTimer);

                end

            catch

            end

            simulationTimer = [];

        end

    end

%% ============================================================
% SIMULATION STEP
% ============================================================

    function simulationStep(~,~)

        if ~isRunning
            return;
        end

        if simIndex >= height(data)

            pauseSimulation;

            simulationStatusLabel.Text = ...
                'SIMULATION COMPLETE';

            return;

        end

        simIndex = simIndex + 1;

        updateDashboard;

        runPredictionInternal;

    end

%% ============================================================
% NEXT RECORD
% ============================================================

    function nextRecord(~,~)

        if isRunning
            return;
        end

        if simIndex >= height(data)

            uialert(fig, ...
                'End of dataset reached.', ...
                'Simulation Complete');

            return;

        end

        simIndex = simIndex + 1;

        updateDashboard;

        runPredictionInternal;

    end

%% ============================================================
% ANN PREDICTION
% ============================================================

    function runPredictionInternal

        idx = simIndex;

        %% Current data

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

        %% Historical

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

        %% 47 FEATURES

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

            uialert(fig, ...
                'Feature count mismatch. Expected 47.', ...
                'Feature Error');

            return;

        end

        %% ANN

        XNorm = mapminmax('apply',XInput',PS);

        predictionNorm = net(XNorm);

        predictedLoad = mapminmax( ...
            'reverse',predictionNorm,YPS);

        predictedLoad = predictedLoad(1);

        currentLoad = data.activePower(idx);

        loadChange = ...
            predictedLoad-currentLoad;

        %% Store

        lastPredictedLoad = predictedLoad;
        lastPredictionTime = currentTime;

        %% Display

        predictedLoadLabel.Text = ...
            sprintf('%.2f kW',predictedLoad);

        loadChangeLabel.Text = ...
            sprintf('%+.2f kW',loadChange);

        deviation = ...
            abs(loadChange)/max(abs(currentLoad),0.001)*100;

        predictionErrorLabel.Text = ...
            sprintf('%.1f%% deviation',deviation);

        predictionTimeLabel.Text = ...
            char(currentTime);

        %% Status

        if predictedLoad >= HIGH_LOAD_LIMIT

            statusLabel.Text = 'CRITICAL';

        elseif predictedLoad >= WARNING_LOAD_LIMIT

            statusLabel.Text = 'WARNING';

        elseif loadChange > RAPID_INCREASE_LIMIT

            statusLabel.Text = 'RAPID RISE';

        elseif loadChange < -RAPID_INCREASE_LIMIT

            statusLabel.Text = 'DECREASING';

        else

            statusLabel.Text = 'NORMAL';

        end

        %% Graph

        updateGraph(idx);

        %% Alarms

        checkAlarms;

    end

%% ============================================================
% ALARM CHECK
% ============================================================

    function checkAlarms

        idx = simIndex;

        currentLoad = data.activePower(idx);

        powerFactor = data.powerFactor(idx);

        frequency = data.frequency(idx);

        voltages = [ ...
            data.voltageL1(idx), ...
            data.voltageL2(idx), ...
            data.voltageL3(idx)];

        alarms = {};

        %% Load

        if currentLoad >= HIGH_LOAD_LIMIT

            alarms{end+1} = ...
                sprintf('CRITICAL: Load %.1f kW', ...
                currentLoad);

        elseif currentLoad >= WARNING_LOAD_LIMIT

            alarms{end+1} = ...
                sprintf('WARNING: Load %.1f kW', ...
                currentLoad);

        end

        %% Power factor

        if powerFactor < LOW_POWER_FACTOR_LIMIT

            alarms{end+1} = ...
                sprintf('WARNING: PF %.3f', ...
                powerFactor);

        end

        %% Frequency

        if frequency < LOW_FREQUENCY_LIMIT || ...
                frequency > HIGH_FREQUENCY_LIMIT

            alarms{end+1} = ...
                sprintf('WARNING: Frequency %.2f Hz', ...
                frequency);

        end

        %% Voltage

        if any(voltages < VOLTAGE_LOW_LIMIT)

            alarms{end+1} = ...
                'WARNING: Low phase voltage';

        end

        if any(voltages > VOLTAGE_HIGH_LIMIT)

            alarms{end+1} = ...
                'WARNING: High phase voltage';

        end

        %% AI

        if ~isnan(lastPredictedLoad)

            if lastPredictedLoad >= HIGH_LOAD_LIMIT

                alarms{end+1} = ...
                    sprintf('AI CRITICAL: %.1f kW predicted', ...
                    lastPredictedLoad);

            elseif lastPredictedLoad >= WARNING_LOAD_LIMIT

                alarms{end+1} = ...
                    sprintf('AI WARNING: %.1f kW predicted', ...
                    lastPredictedLoad);

            end

            loadChange = ...
                lastPredictedLoad-currentLoad;

            if loadChange > RAPID_INCREASE_LIMIT

                alarms{end+1} = ...
                    sprintf('AI ALERT: +%.1f kW rise', ...
                    loadChange);

            end

        end

        %% Display

        if isempty(alarms)

            alarmText.Value = { ...
                'SYSTEM NORMAL'; ...
                'No active alarms.'};

            alarmCountLabel.Text = ...
                '0 ACTIVE';

        else

            alarmText.Value = alarms;

            alarmCountLabel.Text = ...
                sprintf('%d ACTIVE',numel(alarms));

        end

        lastAlarmMessages = alarms;

    end

%% ============================================================
% CLEAR ALARMS
% ============================================================

    function clearAlarms(~,~)

        alarmText.Value = { ...
            'ALARMS ACKNOWLEDGED'; ...
            'Monitoring remains active.'};

        alarmCountLabel.Text = ...
            '0 ACTIVE';

        lastAlarmMessages = {};

    end

%% ============================================================
% SAVE RESULT
% ============================================================

    function saveResult(~,~)

        if isnan(lastPredictedLoad)

            uialert(fig, ...
                'Run AI Prediction first.', ...
                'No Prediction');

            return;

        end

        idx = simIndex;

        currentLoad = data.activePower(idx);

        predictedLoad = lastPredictedLoad;

        loadChange = ...
            predictedLoad-currentLoad;

        resultTime = data.time(idx);

        resultTable = table( ...
            resultTime, ...
            currentLoad, ...
            predictedLoad, ...
            loadChange, ...
            string(statusLabel.Text), ...
            string(decisionLabel.Text), ...
            string(primaryAlertLabel.Text), ...
            string(recommendationLabel.Text), ...
            numel(lastAlarmMessages), ...
            'VariableNames',{ ...
            'Time', ...
            'CurrentLoad_kW', ...
            'PredictedLoad_kW', ...
            'ExpectedChange_kW', ...
            'SystemStatus', ...
            'Decision', ...
            'PrimaryAlert', ...
            'RecommendedAction', ...
            'AlarmCount'});

        fileName = fullfile( ...
            resultFolder, ...
            'dashboard_prediction_history.csv');

        if isfile(fileName)

            writetable(resultTable, ...
                fileName, ...
                'WriteMode','append');

        else

            writetable(resultTable,fileName);

        end

        uialert(fig, ...
            'Prediction and decision result saved successfully.', ...
            'Result Saved');

    end

%% ============================================================
% CLOSE
% ============================================================

    function closeDashboard(~,~)

        if ~isempty(simulationTimer)

            try

                if isvalid(simulationTimer)

                    stop(simulationTimer);
                    delete(simulationTimer);

                end

            catch

            end

        end

        try
            delete(fig);
        catch
        end

    end

end