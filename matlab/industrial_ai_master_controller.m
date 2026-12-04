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
% Dark-theme UI that fits the screen and resizes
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
% MAIN WINDOW (dark theme, fits the screen, resizes)
%% ============================================================

C.bg     = [0.055 0.075 0.115];
C.panel  = [0.095 0.125 0.185];
C.panel2 = [0.150 0.190 0.265];
C.text   = [0.92 0.94 0.97];
C.muted  = [0.60 0.67 0.77];
C.cyan   = [0.22 0.74 0.97];
C.green  = [0.30 0.82 0.58];
C.orange = [0.98 0.63 0.22];
C.red    = [0.95 0.36 0.36];

scr = get(groot,'ScreenSize');
figW = min(1180,round(0.88*scr(3)));
figH = min(720,scr(4)-150);
figX = max(1,round((scr(3)-figW)/2));
figY = max(60,scr(4)-figH-90);

fig = uifigure( ...
    'Name','Industrial AI Master Controller', ...
    'Position',[figX figY figW figH], ...
    'Color',C.bg, ...
    'Resize','on', ...
    'CloseRequestFcn',@closeDashboard);
try, movegui(fig,'onscreen'); catch, end
drawnow;

root = uigridlayout(fig,[5 1], ...
    'RowHeight',{56,84,'1x',176,22},'ColumnWidth',{'1x'}, ...
    'Padding',[22 14 22 12],'RowSpacing',12,'BackgroundColor',C.bg);

%% HEADER
hdr = uigridlayout(root,[2 1],'RowHeight',{32,'1x'},'ColumnWidth',{'1x'}, ...
    'Padding',[0 0 0 0],'RowSpacing',0,'BackgroundColor',C.bg);
uilabel(hdr,'Text','Industrial AI Master Controller','FontSize',22, ...
    'FontWeight','bold','FontColor',C.text);
uilabel(hdr,'Text','Hybrid V6 forecast   |   alarm analysis   |   peak management', ...
    'FontSize',12,'FontColor',C.muted);

%% KPI CARDS
kg = uigridlayout(root,[1 5],'ColumnWidth',repmat({'1x'},1,5),'RowHeight',{'1x'}, ...
    'Padding',[0 0 0 0],'ColumnSpacing',12,'BackgroundColor',C.bg);
currentLoadLabel = kpiCard(kg,'CURRENT LOAD','--- kW',C.text,C);
predictionLabel  = kpiCard(kg,'FORECAST (T + 15 MIN)','--- kW',C.cyan,C);
statusLabel      = kpiCard(kg,'SYSTEM STATUS','READY',C.green,C);
alarmLabel       = kpiCard(kg,'ACTIVE ALARMS','0',C.green,C);
peakRiskLabel    = kpiCard(kg,'PEAK RISK','NORMAL',C.green,C);

%% TREND + MONITOR
mg = uigridlayout(root,[1 2],'ColumnWidth',{'2.3x','1x'},'RowHeight',{'1x'}, ...
    'Padding',[0 0 0 0],'ColumnSpacing',12,'BackgroundColor',C.bg);
ax = uiaxes(mg); ax.Layout.Row = 1; ax.Layout.Column = 1;
ax.Color = C.panel;
try, ax.BackgroundColor = C.panel; catch, end
ax.XColor = C.muted; ax.YColor = C.muted;
ax.GridColor = [1 1 1]; ax.GridAlpha = 0.12;
ax.XGrid = 'on'; ax.YGrid = 'on'; ax.Box = 'off'; ax.FontSize = 11;
title(ax,'Plant load: last 24 h, current value and 15-minute forecast', ...
    'Color',C.text,'FontWeight','bold','FontSize',13);
ylabel(ax,'Load (kW)','Color',C.muted);

mon = uigridlayout(mg,[7 2],'RowHeight',{26,'1x','1x','1x','1x','1x','1x'}, ...
    'ColumnWidth',{'1x','1.5x'},'Padding',[16 10 16 10],'RowSpacing',2, ...
    'BackgroundColor',C.panel);
cardTitle(mon,'SYSTEM MONITOR',C);
kvRow(mon,2,'Forecast model','Hybrid V6',C);
kvRow(mon,3,'Features','72',C);
kvRow(mon,4,'Dataset',sprintf('%d records',height(data)),C);
kvRow(mon,5,'Sampling','15 minutes',C);
recordLabel = kvRow(mon,6,'Record','---',C);
timeLabel   = kvRow(mon,7,'Time','---',C);

%% BOTTOM ROW
bg = uigridlayout(root,[1 3],'ColumnWidth',{'1x','1.3x','1.2x'},'RowHeight',{'1x'}, ...
    'Padding',[0 0 0 0],'ColumnSpacing',12,'BackgroundColor',C.bg);

modg = uigridlayout(bg,[5 2],'RowHeight',{26,'1x','1x','1x','1x'}, ...
    'ColumnWidth',{'1.4x','1x'},'Padding',[16 10 16 10],'RowSpacing',2, ...
    'BackgroundColor',C.panel);
cardTitle(modg,'MODULE STATUS',C);
annStatusLabel         = kvRow(modg,2,'Forecaster','READY',C);
alertStatusLabel       = kvRow(modg,3,'Alert engine','READY',C);
peakStatusLabel        = kvRow(modg,4,'Peak management','READY',C);
integrationStatusLabel = kvRow(modg,5,'Integration','READY',C);

decg = uigridlayout(bg,[5 2],'RowHeight',{26,'1x','1x','1x','1.7x'}, ...
    'ColumnWidth',{'1x','2x'},'Padding',[16 10 16 10],'RowSpacing',2, ...
    'BackgroundColor',C.panel);
cardTitle(decg,'AI DECISION SUPPORT',C);
changeLabel       = kvRow(decg,2,'Load change','--- kW',C);
decisionRiskLabel = kvRow(decg,3,'Risk','NORMAL',C);
actionLabel       = kvRow(decg,4,'Action','Monitor',C);
alarmListLabel    = kvRow(decg,5,'Alarms','None',C);
alarmListLabel.WordWrap = 'on';

ctlg = uigridlayout(bg,[4 3],'RowHeight',{26,'1x','1x','1x'}, ...
    'ColumnWidth',{'1x','1x','1x'},'Padding',[16 10 16 10],'RowSpacing',6, ...
    'ColumnSpacing',8,'BackgroundColor',C.panel);
cardTitle(ctlg,'MASTER CONTROL',C);
simulationStatusLabel = uilabel(ctlg,'Text','SYSTEM STOPPED','FontWeight','bold', ...
    'FontSize',12,'FontColor',C.text);
simulationStatusLabel.Layout.Row = 2; simulationStatusLabel.Layout.Column = [1 2];
progressLabel = uilabel(ctlg,'Text','0%','FontSize',12, ...
    'FontColor',C.muted,'HorizontalAlignment','right');
progressLabel.Layout.Row = 2; progressLabel.Layout.Column = 3;
ctlButton(ctlg,3,1,'START',@startSystem,C);
ctlButton(ctlg,3,2,'PAUSE',@pauseSystem,C);
ctlButton(ctlg,3,3,'NEXT 15 MIN',@nextRecord,C);
ctlButton(ctlg,4,1,'SAVE',@saveResult,C);
ctlButton(ctlg,4,2,'RESET',@resetSystem,C);

%% FOOTER
uilabel(root,'Text','Industrial AI Load Management System   |   Master Controller   |   Hybrid V6   |   72 features', ...
    'FontSize',10,'FontColor',C.muted,'HorizontalAlignment','center');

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
            sprintf('%.1f%%',progress);

        predictionLabel.Text = '--- kW';

        changeLabel.Text = '--- kW';

        statusLabel.Text = 'READY';

        alarmLabel.Text = '0';

        peakRiskLabel.Text = 'NORMAL';

        decisionRiskLabel.Text = 'NORMAL';

        actionLabel.Text = 'Monitor';

        alarmListLabel.Text = 'None';

        statusLabel.FontColor = C.green;
        peakRiskLabel.FontColor = C.green;
        decisionRiskLabel.FontColor = C.text;
        alarmLabel.FontColor = C.green;

        annStatusLabel.Text = 'READY';

        alertStatusLabel.Text = 'READY';

        peakStatusLabel.Text = 'READY';

        integrationStatusLabel.Text = 'READY';

        startIdx = max(1,idx-95);

        cla(ax);

        plot(ax, ...
            data.time(startIdx:idx), ...
            data.activePower(startIdx:idx), ...
            'LineWidth',1.8,'Color',C.cyan);

        hold(ax,'on');

        yline(ax,WARNING_LOAD_LIMIT,'--','Warning','Color',C.orange);

        yline(ax,CRITICAL_LOAD_LIMIT,'--','Critical','Color',C.red);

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

        rc = riskColor(risk,C);
        statusLabel.FontColor = rc;
        peakRiskLabel.FontColor = rc;
        decisionRiskLabel.FontColor = rc;
        if isempty(alarms)
            alarmLabel.FontColor = C.green;
            alarmListLabel.Text = 'None';
        else
            alarmLabel.FontColor = C.orange;
            alarmListLabel.Text = wrapText(strjoin(alarms,', '),34);
        end

        %% ====================================================
        % GRAPH
        %% ====================================================

        startIdx = max(1,idx-95);

        cla(ax);

        plot(ax, ...
            data.time(startIdx:idx), ...
            data.activePower(startIdx:idx), ...
            'LineWidth',1.8,'Color',C.cyan);

        hold(ax,'on');

        plot(ax, ...
            currentTime, ...
            currentLoad, ...
            'o', ...
            'MarkerSize',8, ...
            'LineWidth',2,'Color',C.green);

        plot(ax, ...
            currentTime + minutes(15), ...
            predictedLoad, ...
            'x', ...
            'MarkerSize',10, ...
            'LineWidth',2.5,'Color',C.orange);

        yline(ax,WARNING_LOAD_LIMIT,'--','Warning','Color',C.orange);

        yline(ax,CRITICAL_LOAD_LIMIT,'--','Critical','Color',C.red);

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


%% ============================================================
% LOCAL UI HELPERS
%% ============================================================

function lbl = kpiCard(parent,titleText,txt,col,C)
g = uigridlayout(parent,[2 1],'RowHeight',{18,'1x'},'ColumnWidth',{'1x'}, ...
    'Padding',[14 8 14 8],'RowSpacing',2,'BackgroundColor',C.panel);
uilabel(g,'Text',titleText,'FontSize',11,'FontWeight','bold','FontColor',C.muted);
lbl = uilabel(g,'Text',txt,'FontSize',22,'FontWeight','bold','FontColor',col);
end

function cardTitle(g,txt,C)
t = uilabel(g,'Text',txt,'FontWeight','bold','FontSize',12,'FontColor',C.cyan);
t.Layout.Row = 1; t.Layout.Column = [1 2];
if numel(g.ColumnWidth) > 2, t.Layout.Column = [1 numel(g.ColumnWidth)]; end
end

function v = kvRow(g,row,key,val,C)
k = uilabel(g,'Text',key,'FontSize',12,'FontColor',C.muted);
k.Layout.Row = row; k.Layout.Column = 1;
v = uilabel(g,'Text',val,'FontSize',12,'FontWeight','bold','FontColor',C.text);
v.Layout.Row = row; v.Layout.Column = 2;
end

function ctlButton(g,row,col,txt,fcn,C)
b = uibutton(g,'push','Text',txt,'FontSize',11,'FontWeight','bold', ...
    'BackgroundColor',C.panel2,'FontColor',C.text,'ButtonPushedFcn',fcn);
b.Layout.Row = row; b.Layout.Column = col;
end

function col = riskColor(risk,C)
switch char(risk)
    case 'CRITICAL', col = C.red;
    case 'WARNING',  col = C.orange;
    case 'ADVISORY', col = C.cyan;
    otherwise,       col = C.green;
end
end

function lines = wrapText(txt,w)
words = strsplit(char(txt),' ');
lines = {}; cur = '';
for i = 1:numel(words)
    if isempty(cur), cand = words{i}; else, cand = [cur ' ' words{i}]; end
    if numel(cand) > w && ~isempty(cur)
        lines{end+1} = cur; cur = words{i}; %#ok<AGROW>
    else
        cur = cand;
    end
end
if ~isempty(cur), lines{end+1} = cur; end
end
