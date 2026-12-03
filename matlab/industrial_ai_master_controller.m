function industrial_ai_master_controller
%% ============================================================
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% MASTER CONTROLLER
%
% Hybrid V6 forecaster | 72 FEATURES
% Dashboard V5
% Alert Decision Engine
% Predictive Peak Management V2
%
% Professional compact UI
% ============================================================

clc;

%% ============================================================
% PROJECT PATHS
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

modelFile = fullfile( ...
    projectRoot,'models','industrial_load_hybrid_v6.mat');

dataFile = fullfile( ...
    projectRoot,'data','simulated', ...
    'industrial_electrical_dataset_v2.csv');

alertFolder = fullfile( ...
    projectRoot,'results','alert_decision');

peakFolder = fullfile( ...
    projectRoot,'results','predictive_peak_v2');

masterFolder = fullfile( ...
    projectRoot,'results','master_controller');

if ~exist(masterFolder,'dir')
    mkdir(masterFolder);
end

%% ============================================================
% CHECK FILES
%% ============================================================

if ~isfile(modelFile)

    error('Hybrid V6 model not found. Run train_hybrid_v6 first:\n%s',modelFile);

end

if ~isfile(dataFile)

    error('Industrial dataset not found:\n%s',dataFile);

end

%% ============================================================
% LOAD ANN
%% ============================================================

fprintf('============================================================\n');
fprintf('       INDUSTRIAL AI MASTER CONTROLLER\n');
fprintf('============================================================\n');

fprintf('Loading Hybrid V6 model...\n');

modelData = load(modelFile);

hybridModel = modelData.model;

fprintf('Hybrid V6 loaded successfully.\n');

%% ============================================================
% LOAD DATA
%% ============================================================

fprintf('Loading industrial dataset...\n');

data = readtable(dataFile);

data = sortrows(data,'time');

fprintf('Dataset loaded: %d records.\n',height(data));

fprintf('Building 72 forecast features...\n');
Xall = build_v6_features(data);

%% ============================================================
% LIMITS
%% ============================================================

WARNING_LOAD_LIMIT = 450;
CRITICAL_LOAD_LIMIT = 500;
RAPID_RISE_LIMIT = 30;

LOW_POWER_FACTOR_LIMIT = 0.85;
LOW_FREQUENCY_LIMIT = 49;
HIGH_FREQUENCY_LIMIT = 51;

VOLTAGE_LOW_LIMIT = 210;
VOLTAGE_HIGH_LIMIT = 250;

%% ============================================================
% VARIABLES
%% ============================================================

simIndex = 20;

isRunning = false;

simulationTimer = [];

lastPrediction = NaN;

lastRisk = "NORMAL";

lastAlarmCount = 0;

%% ============================================================
% MAIN WINDOW
%% ============================================================

fig = uifigure( ...
    'Name','Industrial AI Master Controller', ...
    'Position',[150 80 1000 650], ...
    'Color',[0.94 0.94 0.94], ...
    'Resize','on', ...
    'CloseRequestFcn',@closeDashboard);

%% ============================================================
% MAIN PANEL
%% ============================================================

mainPanel = uipanel(fig, ...
    'Position',[0 0 1000 650], ...
    'BorderType','none');

%% ============================================================
% HEADER
%% ============================================================

uilabel(mainPanel, ...
    'Text','INDUSTRIAL AI MASTER CONTROLLER', ...
    'Position',[220 610 560 28], ...
    'FontSize',18, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

uilabel(mainPanel, ...
    'Text','HYBRID V6  |  LOAD PREDICTION  |  ALARM ANALYSIS  |  PEAK MANAGEMENT', ...
    'Position',[200 590 600 18], ...
    'FontSize',9, ...
    'HorizontalAlignment','center');

%% ============================================================
% SYSTEM KPI CARDS
%% ============================================================

p1 = uipanel(mainPanel, ...
    'Title','CURRENT LOAD', ...
    'Position',[20 530 180 50]);

currentLoadLabel = uilabel(p1, ...
    'Text','--- kW', ...
    'Position',[5 5 170 22], ...
    'FontSize',15, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

p2 = uipanel(mainPanel, ...
    'Title','AI PREDICTION', ...
    'Position',[210 530 180 50]);

predictionLabel = uilabel(p2, ...
    'Text','--- kW', ...
    'Position',[5 5 170 22], ...
    'FontSize',15, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

p3 = uipanel(mainPanel, ...
    'Title','SYSTEM STATUS', ...
    'Position',[400 530 180 50]);

statusLabel = uilabel(p3, ...
    'Text','READY', ...
    'Position',[5 5 170 22], ...
    'FontSize',14, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

p4 = uipanel(mainPanel, ...
    'Title','ACTIVE ALARMS', ...
    'Position',[590 530 180 50]);

alarmLabel = uilabel(p4, ...
    'Text','0', ...
    'Position',[5 5 170 22], ...
    'FontSize',14, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

p5 = uipanel(mainPanel, ...
    'Title','PEAK RISK', ...
    'Position',[780 530 200 50]);

peakRiskLabel = uilabel(p5, ...
    'Text','NORMAL', ...
    'Position',[5 5 190 22], ...
    'FontSize',14, ...
    'FontWeight','bold', ...
    'HorizontalAlignment','center');

%% ============================================================
% LOAD TREND
%% ============================================================

trendPanel = uipanel(mainPanel, ...
    'Title','INDUSTRIAL LOAD TREND', ...
    'Position',[20 300 590 215]);

ax = uiaxes(trendPanel, ...
    'Position',[10 10 570 175]);

title(ax,'Plant Load');

xlabel(ax,'Time');

ylabel(ax,'Load (kW)');

grid(ax,'on');

%% ============================================================
% SYSTEM MONITOR
%% ============================================================

monitorPanel = uipanel(mainPanel, ...
    'Title','AI SYSTEM MONITOR', ...
    'Position',[625 300 355 215]);

uilabel(monitorPanel, ...
    'Text','ANN Model:', ...
    'Position',[15 170 100 20]);

uilabel(monitorPanel, ...
    'Text','Hybrid V6', ...
    'Position',[120 170 180 20], ...
    'FontWeight','bold');

uilabel(monitorPanel, ...
    'Text','Features:', ...
    'Position',[15 140 100 20]);

uilabel(monitorPanel, ...
    'Text','72', ...
    'Position',[120 140 180 20], ...
    'FontWeight','bold');

uilabel(monitorPanel, ...
    'Text','Dataset:', ...
    'Position',[15 110 100 20]);

uilabel(monitorPanel, ...
    'Text','35,040 records', ...
    'Position',[120 110 180 20], ...
    'FontWeight','bold');

uilabel(monitorPanel, ...
    'Text','Sampling:', ...
    'Position',[15 80 100 20]);

uilabel(monitorPanel, ...
    'Text','15 minutes', ...
    'Position',[120 80 180 20], ...
    'FontWeight','bold');

uilabel(monitorPanel, ...
    'Text','Record:', ...
    'Position',[15 50 100 20]);

recordLabel = uilabel(monitorPanel, ...
    'Text','---', ...
    'Position',[120 50 180 20], ...
    'FontWeight','bold');

uilabel(monitorPanel, ...
    'Text','Time:', ...
    'Position',[15 20 100 20]);

timeLabel = uilabel(monitorPanel, ...
    'Text','---', ...
    'Position',[120 20 220 20], ...
    'FontWeight','bold');

%% ============================================================
% MODULE STATUS
%% ============================================================

modulePanel = uipanel(mainPanel, ...
    'Title','MODULE STATUS', ...
    'Position',[20 155 285 130]);

uilabel(modulePanel, ...
    'Text','ANN Prediction:', ...
    'Position',[10 90 130 20]);

annStatusLabel = uilabel(modulePanel, ...
    'Text','READY', ...
    'Position',[150 90 110 20], ...
    'FontWeight','bold');

uilabel(modulePanel, ...
    'Text','Alert Engine:', ...
    'Position',[10 62 130 20]);

alertStatusLabel = uilabel(modulePanel, ...
    'Text','READY', ...
    'Position',[150 62 110 20], ...
    'FontWeight','bold');

uilabel(modulePanel, ...
    'Text','Peak Management:', ...
    'Position',[10 34 130 20]);

peakStatusLabel = uilabel(modulePanel, ...
    'Text','READY', ...
    'Position',[150 34 110 20], ...
    'FontWeight','bold');

uilabel(modulePanel, ...
    'Text','Integration:', ...
    'Position',[10 6 130 20]);

integrationStatusLabel = uilabel(modulePanel, ...
    'Text','READY', ...
    'Position',[150 6 110 20], ...
    'FontWeight','bold');

%% ============================================================
% DECISION PANEL
%% ============================================================

decisionPanel = uipanel(mainPanel, ...
    'Title','AI DECISION SUPPORT', ...
    'Position',[320 155 285 130]);

uilabel(decisionPanel, ...
    'Text','Load Change:', ...
    'Position',[10 90 100 20]);

changeLabel = uilabel(decisionPanel, ...
    'Text','--- kW', ...
    'Position',[115 90 150 20], ...
    'FontWeight','bold');

uilabel(decisionPanel, ...
    'Text','Risk:', ...
    'Position',[10 62 100 20]);

decisionRiskLabel = uilabel(decisionPanel, ...
    'Text','NORMAL', ...
    'Position',[115 62 150 20], ...
    'FontWeight','bold');

uilabel(decisionPanel, ...
    'Text','Action:', ...
    'Position',[10 34 100 20]);

actionLabel = uilabel(decisionPanel, ...
    'Text','Monitor', ...
    'Position',[115 34 160 20], ...
    'FontWeight','bold');

uilabel(decisionPanel, ...
    'Text','Confidence:', ...
    'Position',[10 6 100 20]);

confidenceLabel = uilabel(decisionPanel, ...
    'Text','AI Active', ...
    'Position',[115 6 150 20], ...
    'FontWeight','bold');

%% ============================================================
% CONTROL PANEL
%% ============================================================

controlPanel = uipanel(mainPanel, ...
    'Title','MASTER CONTROL', ...
    'Position',[620 155 360 130]);

simulationStatusLabel = uilabel(controlPanel, ...
    'Text','SYSTEM STOPPED', ...
    'Position',[15 90 200 20], ...
    'FontWeight','bold');

progressLabel = uilabel(controlPanel, ...
    'Text','Progress: 0%', ...
    'Position',[215 90 130 20], ...
    'FontWeight','bold');

uibutton(controlPanel, ...
    'push', ...
    'Text','START', ...
    'Position',[15 50 100 30], ...
    'FontSize',10, ...
    'FontWeight','bold', ...
    'ButtonPushedFcn',@startSystem);

uibutton(controlPanel, ...
    'push', ...
    'Text','PAUSE', ...
    'Position',[125 50 100 30], ...
    'FontSize',10, ...
    'FontWeight','bold', ...
    'ButtonPushedFcn',@pauseSystem);

uibutton(controlPanel, ...
    'push', ...
    'Text','NEXT 15 MIN', ...
    'Position',[235 50 110 30], ...
    'FontSize',9, ...
    'FontWeight','bold', ...
    'ButtonPushedFcn',@nextRecord);

uibutton(controlPanel, ...
    'push', ...
    'Text','SAVE RESULT', ...
    'Position',[15 12 100 30], ...
    'FontSize',9, ...
    'FontWeight','bold', ...
    'ButtonPushedFcn',@saveResult);

uibutton(controlPanel, ...
    'push', ...
    'Text','RESET', ...
    'Position',[125 12 100 30], ...
    'FontSize',9, ...
    'FontWeight','bold', ...
    'ButtonPushedFcn',@resetSystem);

%% ============================================================
% FOOTER
%% ============================================================

uilabel(mainPanel, ...
    'Text','Industrial AI Load Management System  |  Master Controller  |  Hybrid V6  |  72 Features', ...
    'Position',[170 20 660 20], ...
    'FontSize',8, ...
    'HorizontalAlignment','center');

%% ============================================================
% INITIALIZE
%% ============================================================

updateSystem;

%% ============================================================
% UPDATE SYSTEM
%% ============================================================

    function updateSystem

        idx = simIndex;

        currentLoad = data.activePower(idx);

        currentLoadLabel.Text = ...
            sprintf('%.2f kW',currentLoad);

        recordLabel.Text = ...
            sprintf('%d / %d',idx,height(data));

        timeLabel.Text = ...
            char(data.time(idx));

        progress = ...
            (idx-1)/(height(data)-1)*100;

        progressLabel.Text = ...
            sprintf('Progress: %.1f%%',progress);

        predictionLabel.Text = '--- kW';

        changeLabel.Text = '--- kW';

        statusLabel.Text = 'READY';

        alarmLabel.Text = '0';

        peakRiskLabel.Text = 'NORMAL';

        decisionRiskLabel.Text = 'NORMAL';

        actionLabel.Text = 'Monitor';

        annStatusLabel.Text = 'READY';

        alertStatusLabel.Text = 'READY';

        peakStatusLabel.Text = 'READY';

        integrationStatusLabel.Text = 'READY';

        startIdx = max(1,idx-95);

        cla(ax);

        plot(ax, ...
            data.time(startIdx:idx), ...
            data.activePower(startIdx:idx), ...
            'LineWidth',1.5);

        hold(ax,'on');

        yline(ax,WARNING_LOAD_LIMIT,'--','Warning');

        yline(ax,CRITICAL_LOAD_LIMIT,'--','Critical');

        hold(ax,'off');

        grid(ax,'on');

    end

%% ============================================================
% START
%% ============================================================

    function startSystem(~,~)

        if isRunning
            return;
        end

        isRunning = true;

        simulationStatusLabel.Text = ...
            'SYSTEM RUNNING';

        simulationTimer = timer( ...
            'ExecutionMode','fixedRate', ...
            'Period',1, ...
            'TimerFcn',@simulationStep);

        start(simulationTimer);

    end

%% ============================================================
% PAUSE
%% ============================================================

    function pauseSystem(~,~)

        isRunning = false;

        simulationStatusLabel.Text = ...
            'SYSTEM PAUSED';

        stopTimer;

    end

%% ============================================================
% SIMULATION STEP
%% ============================================================

    function simulationStep(~,~)

        if ~isRunning
            return;
        end

        if simIndex >= height(data)

            isRunning = false;

            simulationStatusLabel.Text = ...
                'SYSTEM COMPLETE';

            stopTimer;

            return;

        end

        simIndex = simIndex + 1;

        updateSystem;

        runIntegratedAnalysis;

    end

%% ============================================================
% NEXT RECORD
%% ============================================================

    function nextRecord(~,~)

        if isRunning
            return;
        end

        if simIndex >= height(data)

            uialert(fig, ...
                'End of dataset reached.', ...
                'Dataset Complete');

            return;

        end

        simIndex = simIndex + 1;

        updateSystem;

        runIntegratedAnalysis;

    end

%% ============================================================
% INTEGRATED AI ANALYSIS
%% ============================================================

    function runIntegratedAnalysis

        idx = simIndex;

        if idx < 17
            return;
        end

        %% ====================================================
        % CURRENT DATA
        %% ====================================================

        currentLoad = data.activePower(idx);

        powerFactor = data.powerFactor(idx);

        frequency = data.frequency(idx);

        voltages = [ ...
            data.voltageL1(idx), ...
            data.voltageL2(idx), ...
            data.voltageL3(idx)];

        %% ====================================================
        % HYBRID V6 FORECAST (load at T + 15 min)
        %% ====================================================

        currentTime = data.time(idx);

        [predictedLoad,peakAlert] = predict_hybrid_v6( ...
            Xall(idx,:), currentTime + minutes(15), hybridModel);

        lastPrediction = predictedLoad;

        %% ====================================================
        % LOAD CHANGE
        %% ====================================================

        loadChange = ...
            predictedLoad-currentLoad;

        %% ====================================================
        % ALARM ENGINE
        %% ====================================================

        alarms = {};

        if currentLoad >= CRITICAL_LOAD_LIMIT

            alarms{end+1} = ...
                'CRITICAL LOAD';

        elseif currentLoad >= WARNING_LOAD_LIMIT

            alarms{end+1} = ...
                'HIGH LOAD';

        end

        if powerFactor < LOW_POWER_FACTOR_LIMIT

            alarms{end+1} = ...
                'LOW POWER FACTOR';

        end

        if frequency < LOW_FREQUENCY_LIMIT || ...
                frequency > HIGH_FREQUENCY_LIMIT

            alarms{end+1} = ...
                'FREQUENCY OUT OF RANGE';

        end

        if any(voltages < VOLTAGE_LOW_LIMIT)

            alarms{end+1} = ...
                'LOW VOLTAGE';

        end

        if any(voltages > VOLTAGE_HIGH_LIMIT)

            alarms{end+1} = ...
                'HIGH VOLTAGE';

        end

        if predictedLoad >= CRITICAL_LOAD_LIMIT

            alarms{end+1} = ...
                'AI PREDICTED CRITICAL LOAD';

        elseif predictedLoad >= WARNING_LOAD_LIMIT

            alarms{end+1} = ...
                'AI PREDICTED HIGH LOAD';

        end

        if loadChange > RAPID_RISE_LIMIT

            alarms{end+1} = ...
                'AI RAPID LOAD RISE';

        end

        if peakAlert

            alarms{end+1} = ...
                'AI PEAK ALERT';

        end

        %% ====================================================
        % DECISION ENGINE
        %% ====================================================

        if predictedLoad >= CRITICAL_LOAD_LIMIT

            risk = "CRITICAL";

            action = "Immediate load management";

        elseif predictedLoad >= WARNING_LOAD_LIMIT

            risk = "WARNING";

            action = "Prepare peak shaving";

        elseif peakAlert

            risk = "ADVISORY";

            action = "Peak expected - prepare";

        elseif loadChange > RAPID_RISE_LIMIT

            risk = "ADVISORY";

            action = "Monitor rapid rise";

        else

            risk = "NORMAL";

            action = "Normal operation";

        end

        lastRisk = risk;

        lastAlarmCount = numel(alarms);

        %% ====================================================
        % DISPLAY
        %% ====================================================

        predictionLabel.Text = ...
            sprintf('%.2f kW',predictedLoad);

        changeLabel.Text = ...
            sprintf('%+.2f kW',loadChange);

        statusLabel.Text = char(risk);

        alarmLabel.Text = ...
            sprintf('%d',numel(alarms));

        peakRiskLabel.Text = char(risk);

        decisionRiskLabel.Text = char(risk);

        actionLabel.Text = action;

        annStatusLabel.Text = 'ACTIVE';

        alertStatusLabel.Text = ...
            sprintf('%d alarm(s)',numel(alarms));

        peakStatusLabel.Text = char(risk);

        integrationStatusLabel.Text = 'ACTIVE';

        %% ====================================================
        % GRAPH
        %% ====================================================

        startIdx = max(1,idx-95);

        cla(ax);

        plot(ax, ...
            data.time(startIdx:idx), ...
            data.activePower(startIdx:idx), ...
            'LineWidth',1.5);

        hold(ax,'on');

        plot(ax, ...
            currentTime, ...
            currentLoad, ...
            'o', ...
            'MarkerSize',7, ...
            'LineWidth',2);

        plot(ax, ...
            currentTime, ...
            predictedLoad, ...
            'x', ...
            'MarkerSize',9, ...
            'LineWidth',2);

        yline(ax,WARNING_LOAD_LIMIT,'--','Warning');

        yline(ax,CRITICAL_LOAD_LIMIT,'--','Critical');

        hold(ax,'off');

        grid(ax,'on');

    end

%% ============================================================
% SAVE MASTER RESULT
%% ============================================================

    function saveResult(~,~)

        if isnan(lastPrediction)

            uialert(fig, ...
                'Run the master controller first.', ...
                'No Result');

            return;

        end

        idx = simIndex;

        currentLoad = data.activePower(idx);

        predictedLoad = lastPrediction;

        loadChange = ...
            predictedLoad-currentLoad;

        resultTime = data.time(idx);

        resultTable = table( ...
            resultTime, ...
            currentLoad, ...
            predictedLoad, ...
            loadChange, ...
            string(lastRisk), ...
            lastAlarmCount, ...
            'VariableNames', ...
            {'Time', ...
             'CurrentLoad_kW', ...
             'PredictedLoad_kW', ...
             'ExpectedChange_kW', ...
             'SystemRisk', ...
             'AlarmCount'});

        fileName = fullfile( ...
            masterFolder, ...
            'master_controller_results.csv');

        if isfile(fileName)

            writetable(resultTable, ...
                fileName, ...
                'WriteMode','append');

        else

            writetable(resultTable,fileName);

        end

        uialert(fig, ...
            'Master controller result saved successfully.', ...
            'Result Saved');

    end

%% ============================================================
% RESET
%% ============================================================

    function resetSystem(~,~)

        isRunning = false;

        stopTimer;

        simIndex = 20;

        lastPrediction = NaN;

        lastRisk = "NORMAL";

        lastAlarmCount = 0;

        simulationStatusLabel.Text = ...
            'SYSTEM STOPPED';

        updateSystem;

    end

%% ============================================================
% STOP TIMER
%% ============================================================

    function stopTimer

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
% CLOSE
%% ============================================================

    function closeDashboard(~,~)

        isRunning = false;

        stopTimer;

        delete(fig);

    end

end