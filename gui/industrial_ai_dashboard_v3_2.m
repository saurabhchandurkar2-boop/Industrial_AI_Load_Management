function industrial_ai_dashboard_v3_2
%% ============================================================
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% Dashboard V3.2 - Compact Scrollable Simulation Monitoring
% ANN V4 | 47 Features
%
% FIXES:
%   - Compact window
%   - Scrollable dashboard
%   - Stable graph without CLA/graphic deletion
%   - Data-tip/hover issue avoided
%   - START / PAUSE simulation
%   - NEXT 15 MIN
%   - ANN prediction
%   - Alarm monitoring
%   - Save prediction results
%
% V1, V2 and V3.1 remain untouched.
%% ============================================================

clc;

%% ============================================================
% PROJECT PATHS
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

modelFile = fullfile( ...
    projectRoot,'models','industrial_load_ann_v4.mat');

dataFile = fullfile( ...
    projectRoot,'data','simulated', ...
    'industrial_electrical_dataset_v2.csv');

resultFolder = fullfile(projectRoot,'results');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

%% ============================================================
% ALARM SETTINGS
%% ============================================================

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
%% ============================================================

if ~isfile(modelFile)
    error('ANN V4 model not found:\n%s',modelFile);
end

if ~isfile(dataFile)
    error('Industrial dataset not found:\n%s',dataFile);
end

%% ============================================================
% LOAD ANN MODEL
%% ============================================================

modelData = load(modelFile);

net = modelData.net;
PS = modelData.PS;
YPS = modelData.YPS;

%% ============================================================
% LOAD DATA
%% ============================================================

data = readtable(dataFile);
data = sortrows(data,'time');

if height(data) < 20
    error('Dataset does not contain enough rows.');
end

%% ============================================================
% SIMULATION VARIABLES
%% ============================================================

simIndex = 20;

isRunning = false;

simulationTimer = [];

lastPredictedLoad = NaN;
lastPredictionTime = NaT;
lastAlarmMessages = {};

%% ============================================================
% MAIN WINDOW
%
% Smaller window.
% The dashboard itself is larger and scrollable.
%% ============================================================

fig = uifigure( ...
    'Name','Industrial AI Load Management System - V3.2', ...
    'Position',[150 100 900 600], ...
    'Color',[0.94 0.94 0.94], ...
    'Resize','on', ...
    'CloseRequestFcn',@closeDashboard);

%% ============================================================
% SCROLLABLE MAIN PANEL
%% ============================================================

mainPanel = uipanel(fig, ...
    'Position',[5 5 890 590], ...
    'Scrollable','on', ...
    'AutoResizeChildren','off', ...
    'BackgroundColor',[0.94 0.94 0.94]);

% Content dimensions.
contentWidth = 860;
contentHeight = 1050;

%% ============================================================
% TITLE
%% ============================================================

uilabel(mainPanel, ...
    'Text','INDUSTRIAL AI LOAD MANAGEMENT SYSTEM', ...
    'Position',[160 1005 540 25], ...
    'FontSize',17, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

uilabel(mainPanel, ...
    'Text','ANN V4 | 47-Feature AI Prediction | SIMULATION MODE', ...
    'Position',[200 980 460 18], ...
    'FontSize',9, ...
    'HorizontalAlignment','center');

%% ============================================================
% KPI CARDS
%% ============================================================

p1 = uipanel(mainPanel, ...
    'Title','CURRENT LOAD', ...
    'Position',[10 915 160 50]);

currentLoadLabel = uilabel(p1, ...
    'Text','--- kW', ...
    'Position',[5 5 150 22], ...
    'FontSize',15, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

p2 = uipanel(mainPanel, ...
    'Title','AI PREDICTED', ...
    'Position',[180 915 160 50]);

predictedLoadLabel = uilabel(p2, ...
    'Text','--- kW', ...
    'Position',[5 5 150 22], ...
    'FontSize',15, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

p3 = uipanel(mainPanel, ...
    'Title','CHANGE', ...
    'Position',[350 915 160 50]);

loadChangeLabel = uilabel(p3, ...
    'Text','--- kW', ...
    'Position',[5 5 150 22], ...
    'FontSize',15, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

p4 = uipanel(mainPanel, ...
    'Title','STATUS', ...
    'Position',[520 915 160 50]);

statusLabel = uilabel(p4, ...
    'Text','READY', ...
    'Position',[5 5 150 22], ...
    'FontSize',14, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

p5 = uipanel(mainPanel, ...
    'Title','ALARMS', ...
    'Position',[690 915 160 50]);

alarmCountLabel = uilabel(p5, ...
    'Text','0 ACTIVE', ...
    'Position',[5 5 150 22], ...
    'FontSize',14, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

%% ============================================================
% SIMULATION CONTROL
%% ============================================================

simulationPanel = uipanel(mainPanel, ...
    'Title','SIMULATION CONTROL', ...
    'Position',[10 850 840 55]);

simulationStatusLabel = uilabel(simulationPanel, ...
    'Text','SIMULATION STOPPED', ...
    'Position',[10 12 180 22], ...
    'FontWeight','bold');

simulationTimeLabel = uilabel(simulationPanel, ...
    'Text','Time: ---', ...
    'Position',[195 12 220 22], ...
    'FontWeight','bold');

simulationRecordLabel = uilabel(simulationPanel, ...
    'Text','Record: ---', ...
    'Position',[415 12 170 22], ...
    'FontWeight','bold');

simulationProgressLabel = uilabel(simulationPanel, ...
    'Text','Progress: 0%', ...
    'Position',[585 12 150 22], ...
    'FontWeight','bold');

%% ============================================================
% TREND GRAPH
%% ============================================================

trendPanel = uipanel(mainPanel, ...
    'Title','PLANT LOAD TREND', ...
    'Position',[10 625 520 210]);

ax = uiaxes(trendPanel, ...
    'Position',[10 10 500 175]);

title(ax,'Simulated Industrial Load');
xlabel(ax,'Time');
ylabel(ax,'Load (kW)');
grid(ax,'on');

% Disable interactive hover behavior.
try
    ax.Interactions = [];
catch
end

% Create graph objects ONCE.
trendLine = plot(ax,NaT,NaN, ...
    'LineWidth',1.5);

hold(ax,'on');

currentMarker = plot(ax,NaT,NaN, ...
    'o', ...
    'MarkerSize',7, ...
    'LineWidth',2);

predictionMarker = plot(ax,NaT,NaN, ...
    'x', ...
    'MarkerSize',9, ...
    'LineWidth',2);

hold(ax,'off');

%% ============================================================
% ALARM MONITOR
%% ============================================================

alarmPanel = uipanel(mainPanel, ...
    'Title','INDUSTRIAL ALARM MONITOR', ...
    'Position',[540 625 310 210]);

alarmText = uitextarea(alarmPanel, ...
    'Position',[8 8 294 175], ...
    'Editable','off', ...
    'FontSize',10, ...
    'Value',{ ...
    'SYSTEM READY'; ...
    'No active alarms.'});

%% ============================================================
% ELECTRICAL PARAMETERS
%% ============================================================

electricalPanel = uipanel(mainPanel, ...
    'Title','ELECTRICAL PARAMETERS', ...
    'Position',[10 445 270 160]);

uilabel(electricalPanel, ...
    'Text','Voltage L1:', ...
    'Position',[10 115 90 20]);

voltageL1Label = uilabel(electricalPanel, ...
    'Text','--- V', ...
    'Position',[105 115 150 20], ...
    'FontWeight','bold');

uilabel(electricalPanel, ...
    'Text','Voltage L2:', ...
    'Position',[10 85 90 20]);

voltageL2Label = uilabel(electricalPanel, ...
    'Text','--- V', ...
    'Position',[105 85 150 20], ...
    'FontWeight','bold');

uilabel(electricalPanel, ...
    'Text','Voltage L3:', ...
    'Position',[10 55 90 20]);

voltageL3Label = uilabel(electricalPanel, ...
    'Text','--- V', ...
    'Position',[105 55 150 20], ...
    'FontWeight','bold');

uilabel(electricalPanel, ...
    'Text','Frequency:', ...
    'Position',[10 25 90 20]);

frequencyLabel = uilabel(electricalPanel, ...
    'Text','--- Hz', ...
    'Position',[105 25 150 20], ...
    'FontWeight','bold');

%% ============================================================
% MACHINE MONITOR
%% ============================================================

machinePanel = uipanel(mainPanel, ...
    'Title','MACHINE LOADS', ...
    'Position',[295 445 270 160]);

uilabel(machinePanel, ...
    'Text','Motor 1:', ...
    'Position',[10 115 80 20]);

motor1Label = uilabel(machinePanel, ...
    'Text','--- kW', ...
    'Position',[90 115 70 20], ...
    'FontWeight','bold');

uilabel(machinePanel, ...
    'Text','Motor 2:', ...
    'Position',[145 115 70 20]);

motor2Label = uilabel(machinePanel, ...
    'Text','--- kW', ...
    'Position',[215 115 50 20], ...
    'FontWeight','bold');

uilabel(machinePanel, ...
    'Text','Compressor:', ...
    'Position',[10 80 80 20]);

compressorLabel = uilabel(machinePanel, ...
    'Text','--- kW', ...
    'Position',[90 80 70 20], ...
    'FontWeight','bold');

uilabel(machinePanel, ...
    'Text','Pump:', ...
    'Position',[145 80 70 20]);

pumpLabel = uilabel(machinePanel, ...
    'Text','--- kW', ...
    'Position',[215 80 50 20], ...
    'FontWeight','bold');

uilabel(machinePanel, ...
    'Text','HVAC:', ...
    'Position',[10 45 80 20]);

hvacLabel = uilabel(machinePanel, ...
    'Text','--- kW', ...
    'Position',[90 45 70 20], ...
    'FontWeight','bold');

uilabel(machinePanel, ...
    'Text','Lighting:', ...
    'Position',[145 45 70 20]);

lightingLabel = uilabel(machinePanel, ...
    'Text','--- kW', ...
    'Position',[215 45 50 20], ...
    'FontWeight','bold');

uilabel(machinePanel, ...
    'Text','Machines:', ...
    'Position',[10 15 80 20]);

machinesLabel = uilabel(machinePanel, ...
    'Text','---', ...
    'Position',[90 15 80 20], ...
    'FontWeight','bold');

%% ============================================================
% AI INFORMATION
%% ============================================================

aiPanel = uipanel(mainPanel, ...
    'Title','AI INFORMATION', ...
    'Position',[580 445 270 160]);

uilabel(aiPanel, ...
    'Text','Model:', ...
    'Position',[10 115 70 20]);

uilabel(aiPanel, ...
    'Text','ANN V4', ...
    'Position',[80 115 80 20], ...
    'FontWeight','bold');

uilabel(aiPanel, ...
    'Text','Features:', ...
    'Position',[160 115 65 20]);

uilabel(aiPanel, ...
    'Text','47', ...
    'Position',[225 115 30 20], ...
    'FontWeight','bold');

uilabel(aiPanel, ...
    'Text','Prediction Time:', ...
    'Position',[10 80 100 20]);

predictionTimeLabel = uilabel(aiPanel, ...
    'Text','---', ...
    'Position',[110 80 145 20], ...
    'FontWeight','bold');

uilabel(aiPanel, ...
    'Text','Deviation:', ...
    'Position',[10 45 100 20]);

predictionErrorLabel = uilabel(aiPanel, ...
    'Text','---', ...
    'Position',[110 45 145 20], ...
    'FontWeight','bold');

uilabel(aiPanel, ...
    'Text','Target:', ...
    'Position',[10 15 100 20]);

uilabel(aiPanel, ...
    'Text','Future Load (kW)', ...
    'Position',[110 15 145 20], ...
    'FontWeight','bold');

%% ============================================================
% CONTROL BUTTONS
%% ============================================================

uibutton(mainPanel, ...
    'push', ...
    'Text','START', ...
    'Position',[90 370 115 40], ...
    'FontSize',10, ...
    'FontWeight','bold', ...
    'ButtonPushedFcn',@startSimulation);

uibutton(mainPanel, ...
    'push', ...
    'Text','PAUSE', ...
    'Position',[215 370 115 40], ...
    'FontSize',10, ...
    'FontWeight','bold', ...
    'ButtonPushedFcn',@pauseSimulation);

uibutton(mainPanel, ...
    'push', ...
    'Text','NEXT 15 MIN', ...
    'Position',[340 370 125 40], ...
    'FontSize',10, ...
    'FontWeight','bold', ...
    'ButtonPushedFcn',@nextRecord);

uibutton(mainPanel, ...
    'push', ...
    'Text','SAVE RESULT', ...
    'Position',[475 370 125 40], ...
    'FontSize',10, ...
    'FontWeight','bold', ...
    'ButtonPushedFcn',@saveResult);

uibutton(mainPanel, ...
    'push', ...
    'Text','CLEAR ALARMS', ...
    'Position',[610 370 135 40], ...
    'FontSize',10, ...
    'ButtonPushedFcn',@clearAlarms);

%% ============================================================
% SYSTEM INFORMATION
%% ============================================================

infoPanel = uipanel(mainPanel, ...
    'Title','SYSTEM INFORMATION', ...
    'Position',[10 235 840 115]);

uilabel(infoPanel, ...
    'Text','Dataset:', ...
    'Position',[15 70 80 20], ...
    'FontWeight','bold');

uilabel(infoPanel, ...
    'Text','Industrial Electrical Dataset V2', ...
    'Position',[95 70 250 20]);

uilabel(infoPanel, ...
    'Text','Records:', ...
    'Position',[380 70 70 20], ...
    'FontWeight','bold');

recordInfoLabel = uilabel(infoPanel, ...
    'Text',sprintf('%d',height(data)), ...
    'Position',[450 70 100 20]);

uilabel(infoPanel, ...
    'Text','Sampling:', ...
    'Position',[15 35 80 20], ...
    'FontWeight','bold');

uilabel(infoPanel, ...
    'Text','15 minutes', ...
    'Position',[95 35 150 20]);

uilabel(infoPanel, ...
    'Text','AI Model:', ...
    'Position',[380 35 70 20], ...
    'FontWeight','bold');

uilabel(infoPanel, ...
    'Text','ANN V4 / 47 Features', ...
    'Position',[450 35 200 20]);

%% ============================================================
% BOTTOM NOTE
%% ============================================================

uilabel(mainPanel, ...
    'Text','Simulation uses historical dataset records to emulate live industrial monitoring.', ...
    'Position',[120 190 620 22], ...
    'HorizontalAlignment','center', ...
    'FontSize',9);

%% ============================================================
% INITIALIZATION
%% ============================================================

updateDashboard;

%% ============================================================
% UPDATE DASHBOARD
%% ============================================================

    function updateDashboard

        if simIndex < 1 || simIndex > height(data)
            return;
        end

        idx = simIndex;

        %% Electrical data

        currentLoadLabel.Text = ...
            sprintf('%.2f kW',data.activePower(idx));

        voltageL1Label.Text = ...
            sprintf('%.2f V',data.voltageL1(idx));

        voltageL2Label.Text = ...
            sprintf('%.2f V',data.voltageL2(idx));

        voltageL3Label.Text = ...
            sprintf('%.2f V',data.voltageL3(idx));

        frequencyLabel.Text = ...
            sprintf('%.2f Hz',data.frequency(idx));

        %% Machine data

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

        %% Simulation information

        simulationTimeLabel.Text = ...
            ['Time: ' char(data.time(idx))];

        simulationRecordLabel.Text = ...
            sprintf('Record: %d / %d',idx,height(data));

        progress = ...
            (idx-1)/(height(data)-1)*100;

        simulationProgressLabel.Text = ...
            sprintf('Progress: %.1f%%',progress);

        %% Reset prediction

        predictedLoadLabel.Text = '--- kW';
        loadChangeLabel.Text = '--- kW';
        predictionErrorLabel.Text = '---';

        statusLabel.Text = 'READY';

        lastPredictedLoad = NaN;
        lastPredictionTime = NaT;

        %% Stable graph update
        updateGraph;

        %% Alarm check
        checkAlarms;

    end

%% ============================================================
% UPDATE GRAPH
%
% IMPORTANT:
% No CLA.
% No deletion of graph objects.
% This prevents the MATLAB Linger/DataTip error.
%% ============================================================

    function updateGraph

        if ~isvalid(ax)
            return;
        end

        idx = simIndex;

        startIdx = max(1,idx-95);

        xData = data.time(startIdx:idx);
        yData = data.activePower(startIdx:idx);

        trendLine.XData = xData;
        trendLine.YData = yData;

        if ~isnan(lastPredictedLoad)

            currentTime = data.time(idx);
            currentLoad = data.activePower(idx);

            currentMarker.XData = currentTime;
            currentMarker.YData = currentLoad;

            predictionMarker.XData = currentTime;
            predictionMarker.YData = lastPredictedLoad;

        else

            currentMarker.XData = NaT;
            currentMarker.YData = NaN;

            predictionMarker.XData = NaT;
            predictionMarker.YData = NaN;

        end

        grid(ax,'on');

        drawnow limitrate;

    end

%% ============================================================
% START SIMULATION
%% ============================================================

    function startSimulation(~,~)

        if isRunning
            return;
        end

        if simIndex >= height(data)

            uialert(fig, ...
                'Dataset has reached the end. Restart the dashboard to simulate again.', ...
                'Simulation Complete');

            return;

        end

        isRunning = true;

        simulationStatusLabel.Text = ...
            'SIMULATION RUNNING';

        simulationTimer = timer( ...
            'ExecutionMode','fixedRate', ...
            'Period',1, ...
            'BusyMode','drop', ...
            'TimerFcn',@simulationStep);

        start(simulationTimer);

    end

%% ============================================================
% PAUSE SIMULATION
%% ============================================================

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
%% ============================================================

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
% NEXT 15 MINUTES
%% ============================================================

    function nextRecord(~,~)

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
%% ============================================================

    function runPredictionInternal

        idx = simIndex;

        if idx < 17
            return;
        end

        %% Current conditions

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

        %% Historical loads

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

        %% Statistics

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

        %% Feature validation

        if numel(XInput) ~= 47

            uialert(fig, ...
                'Feature count mismatch. Expected 47.', ...
                'Feature Error');

            return;

        end

        %% NORMALIZATION

        XInputANN = XInput';

        XInputNorm = ...
            mapminmax('apply',XInputANN,PS);

        %% ANN

        predictionNorm = net(XInputNorm);

        predictedLoad = ...
            mapminmax('reverse', ...
            predictionNorm,YPS);

        predictedLoad = predictedLoad(1);

        currentLoad = data.activePower(idx);

        loadChange = ...
            predictedLoad-currentLoad;

        %% STORE

        lastPredictedLoad = predictedLoad;
        lastPredictionTime = currentTime;

        %% DISPLAY

        predictedLoadLabel.Text = ...
            sprintf('%.2f kW',predictedLoad);

        loadChangeLabel.Text = ...
            sprintf('%+.2f kW',loadChange);

        deviation = ...
            abs(loadChange) / ...
            max(abs(currentLoad),0.001) * 100;

        predictionErrorLabel.Text = ...
            sprintf('%.1f%% deviation',deviation);

        predictionTimeLabel.Text = ...
            char(currentTime);

        %% STATUS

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

        %% Stable graph update

        updateGraph;

        %% Alarm check

        checkAlarms;

    end

%% ============================================================
% ALARM CHECK
%% ============================================================

    function checkAlarms

        idx = simIndex;

        currentLoad = data.activePower(idx);
        powerFactor = data.powerFactor(idx);
        frequency = data.frequency(idx);

        voltageL1 = data.voltageL1(idx);
        voltageL2 = data.voltageL2(idx);
        voltageL3 = data.voltageL3(idx);

        alarms = {};

        %% Load

        if currentLoad >= HIGH_LOAD_LIMIT

            alarms{end+1} = ...
                sprintf('CRITICAL: Load %.1f kW',currentLoad);

        elseif currentLoad >= WARNING_LOAD_LIMIT

            alarms{end+1} = ...
                sprintf('WARNING: Load %.1f kW',currentLoad);

        end

        %% Power factor

        if powerFactor < LOW_POWER_FACTOR_LIMIT

            alarms{end+1} = ...
                sprintf('WARNING: PF %.3f',powerFactor);

        end

        %% Frequency

        if frequency < LOW_FREQUENCY_LIMIT || ...
                frequency > HIGH_FREQUENCY_LIMIT

            alarms{end+1} = ...
                sprintf('WARNING: Frequency %.2f Hz',frequency);

        end

        %% Voltage

        voltages = ...
            [voltageL1 voltageL2 voltageL3];

        if any(voltages < VOLTAGE_LOW_LIMIT)

            alarms{end+1} = ...
                'WARNING: Low phase voltage';

        end

        if any(voltages > VOLTAGE_HIGH_LIMIT)

            alarms{end+1} = ...
                'WARNING: High phase voltage';

        end

        %% AI prediction

        if ~isnan(lastPredictedLoad)

            loadChange = ...
                lastPredictedLoad-currentLoad;

            if lastPredictedLoad >= HIGH_LOAD_LIMIT

                alarms{end+1} = ...
                    sprintf( ...
                    'AI CRITICAL: %.1f kW predicted', ...
                    lastPredictedLoad);

            elseif lastPredictedLoad >= WARNING_LOAD_LIMIT

                alarms{end+1} = ...
                    sprintf( ...
                    'AI WARNING: %.1f kW predicted', ...
                    lastPredictedLoad);

            end

            if loadChange > RAPID_INCREASE_LIMIT

                alarms{end+1} = ...
                    sprintf( ...
                    'AI ALERT: +%.1f kW rise', ...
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
%% ============================================================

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
%% ============================================================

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
            numel(lastAlarmMessages), ...
            'VariableNames', ...
            {'Time', ...
             'CurrentLoad_kW', ...
             'PredictedLoad_kW', ...
             'ExpectedChange_kW', ...
             'SystemStatus', ...
             'AlarmCount'});

        fileName = fullfile( ...
            resultFolder, ...
            'dashboard_prediction_history.csv');

        if isfile(fileName)

            writetable( ...
                resultTable, ...
                fileName, ...
                'WriteMode','append');

        else

            writetable( ...
                resultTable, ...
                fileName);

        end

        uialert(fig, ...
            'Prediction result saved successfully.', ...
            'Result Saved');

    end

%% ============================================================
% CLOSE DASHBOARD
%% ============================================================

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

        delete(fig);

    end

end