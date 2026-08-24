function industrial_ai_dashboard_v4
%% ============================================================
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% Dashboard V4.1 - Compact Professional Edition
% ANN V6 | 72 Features | 15-Minute Forecast
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('      INDUSTRIAL AI LOAD MANAGEMENT SYSTEM - V4.1\n');
fprintf('============================================================\n');

%% ============================================================
% PROJECT PATHS
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

modelFile = fullfile( ...
    projectRoot, ...
    'models', ...
    'industrial_load_ann_v6_forecast.mat');

datasetFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v6_forecast.mat');

rawDataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'simulated', ...
    'industrial_electrical_dataset_v2.csv');

%% ============================================================
% FILE CHECK
%% ============================================================

fprintf('\nLoading ANN V6 forecast model...\n');

if ~isfile(modelFile)
    error('ANN V6 forecast model not found:\n%s',modelFile);
end

M = load(modelFile);

if ~isfield(M,'net')
    error('ANN V6 model does not contain net.');
end

if ~isfield(M,'PS')
    error('ANN V6 model does not contain PS.');
end

if ~isfield(M,'YPS')
    error('ANN V6 model does not contain YPS.');
end

net = M.net;
PS = M.PS;
YPS = M.YPS;

fprintf('[PASS] ANN V6 model loaded\n');

if net.inputs{1}.size ~= 72
    error('ANN V6 must contain exactly 72 features.');
end

fprintf('[PASS] ANN V6 uses exactly 72 features\n');

%% ============================================================
% LOAD FORECAST DATASET
%% ============================================================

fprintf('Loading ANN V6 forecast dataset...\n');

if ~isfile(datasetFile)
    error('ANN V6 forecast dataset not found:\n%s',datasetFile);
end

D = load(datasetFile);

required = { ...
    'XTest', ...
    'YTest'};

for k = 1:numel(required)

    if ~isfield(D,required{k})
        error('Required variable %s not found.',required{k});
    end

end

if size(D.XTest,1) ~= 72
    error('Forecast dataset does not contain 72 features.');
end

fprintf('[PASS] 72-feature forecast dataset loaded\n');

%% ============================================================
% LOAD RAW DATA
%% ============================================================

fprintf('Loading raw industrial dataset...\n');

if ~isfile(rawDataFile)
    error('Raw industrial dataset not found:\n%s',rawDataFile);
end

data = readtable(rawDataFile);

data = sortrows(data,'time');

fprintf('[PASS] Raw industrial dataset loaded\n');

fprintf('[PASS] Forecast test set contains %d records\n', ...
    size(D.XTest,2));

%% ============================================================
% VARIABLES
%% ============================================================

lastPrediction = NaN;
lastInputTime = NaT;
lastTargetTime = NaT;
lastCurrentLoad = NaN;

%% ============================================================
% WINDOW
%% ============================================================

fig = uifigure( ...
    'Name','Industrial AI Load Management System - V4.1', ...
    'Position',[150 80 920 570], ...
    'Color',[0.96 0.97 0.98], ...
    'Resize','on');

%% ============================================================
% MAIN GRID
%% ============================================================

mainGrid = uigridlayout(fig,[6 12]);

mainGrid.RowHeight = { ...
    48, ...
    78, ...
    215, ...
    92, ...
    54, ...
    28};

mainGrid.ColumnWidth = { ...
    '1x','1x','1x','1x','1x','1x', ...
    '1x','1x','1x','1x','1x','1x'};

mainGrid.Padding = [12 10 12 8];

mainGrid.RowSpacing = 8;
mainGrid.ColumnSpacing = 8;

%% ============================================================
% HEADER
%% ============================================================

header = uipanel(mainGrid);

header.Layout.Row = 1;
header.Layout.Column = [1 12];

header.BorderType = 'none';
header.BackgroundColor = [0.96 0.97 0.98];

headerGrid = uigridlayout(header,[2 3]);

headerGrid.RowHeight = {28,18};
headerGrid.ColumnWidth = {'1x',140,170};

headerGrid.Padding = [4 2 4 2];

titleLabel = uilabel(headerGrid);

titleLabel.Text = 'INDUSTRIAL AI LOAD MANAGEMENT SYSTEM';

titleLabel.FontSize = 16;
titleLabel.FontWeight = 'bold';

titleLabel.Layout.Row = 1;
titleLabel.Layout.Column = 1;

subtitleLabel = uilabel(headerGrid);

subtitleLabel.Text = ...
    'ANN V6  |  72 Features  |  15-Minute Ahead Forecast';

subtitleLabel.FontSize = 9;

subtitleLabel.Layout.Row = 2;
subtitleLabel.Layout.Column = 1;

modelStatus = uilabel(headerGrid);

modelStatus.Text = '● AI ONLINE';

modelStatus.HorizontalAlignment = 'center';
modelStatus.FontWeight = 'bold';
modelStatus.FontSize = 10;

modelStatus.Layout.Row = [1 2];
modelStatus.Layout.Column = 2;

clockLabel = uilabel(headerGrid);

clockLabel.Text = datestr(datetime('now'),'dd-mmm-yyyy HH:MM');

clockLabel.HorizontalAlignment = 'right';
clockLabel.FontSize = 9;

clockLabel.Layout.Row = [1 2];
clockLabel.Layout.Column = 3;

%% ============================================================
% KPI CARDS
%% ============================================================

currentCard = createCard( ...
    mainGrid, ...
    1, ...
    2, ...
    'CURRENT LOAD', ...
    '--- kW');

forecastCard = createCard( ...
    mainGrid, ...
    3, ...
    4, ...
    'AI FORECAST +15 MIN', ...
    '--- kW');

changeCard = createCard( ...
    mainGrid, ...
    5, ...
    6, ...
    'EXPECTED CHANGE', ...
    '--- kW');

statusCard = createCard( ...
    mainGrid, ...
    7, ...
    8, ...
    'SYSTEM STATUS', ...
    'READY');

alarmCard = createCard( ...
    mainGrid, ...
    9, ...
    10, ...
    'ALARMS', ...
    '0');

accuracyCard = createCard( ...
    mainGrid, ...
    11, ...
    12, ...
    'MODEL ACCURACY', ...
    'R² 0.9962');

currentValue = currentCard.Value;
forecastValue = forecastCard.Value;
changeValue = changeCard.Value;
statusValue = statusCard.Value;
alarmValue = alarmCard.Value;
accuracyValue = accuracyCard.Value;

%% ============================================================
% TREND PANEL
%% ============================================================

trendPanel = uipanel(mainGrid);

trendPanel.Title = 'LOAD TREND';
trendPanel.FontWeight = 'bold';

trendPanel.Layout.Row = 3;
trendPanel.Layout.Column = [1 8];

trendGrid = uigridlayout(trendPanel,[1 1]);

trendGrid.Padding = [5 5 5 5];

ax = uiaxes(trendGrid);

ax.XGrid = 'on';
ax.YGrid = 'on';

ax.FontSize = 8;

xlabel(ax,'Time');
ylabel(ax,'Load (kW)');

title(ax,'Recent Industrial Load');

%% ============================================================
% FORECAST INFORMATION
%% ============================================================

forecastPanel = uipanel(mainGrid);

forecastPanel.Title = '15-MINUTE FORECAST';
forecastPanel.FontWeight = 'bold';

forecastPanel.Layout.Row = 3;
forecastPanel.Layout.Column = [9 12];

forecastGrid = uigridlayout( ...
    forecastPanel,[6 2]);

forecastGrid.RowHeight = ...
    {25,25,25,25,25,25};

forecastGrid.ColumnWidth = ...
    {105,'1x'};

forecastGrid.Padding = [8 8 8 8];

addInfoRow( ...
    forecastGrid,1,'Input Time');

inputTimeLabel = uilabel(forecastGrid);

inputTimeLabel.Text = '--';

inputTimeLabel.FontWeight = 'bold';

inputTimeLabel.Layout.Row = 1;
inputTimeLabel.Layout.Column = 2;

addInfoRow( ...
    forecastGrid,2,'Target Time');

targetTimeLabel = uilabel(forecastGrid);

targetTimeLabel.Text = '--';

targetTimeLabel.FontWeight = 'bold';

targetTimeLabel.Layout.Row = 2;
targetTimeLabel.Layout.Column = 2;

addInfoRow( ...
    forecastGrid,3,'Current');

currentForecastLabel = uilabel(forecastGrid);

currentForecastLabel.Text = '-- kW';

currentForecastLabel.FontWeight = 'bold';

currentForecastLabel.Layout.Row = 3;
currentForecastLabel.Layout.Column = 2;

addInfoRow( ...
    forecastGrid,4,'Predicted');

predictedForecastLabel = uilabel(forecastGrid);

predictedForecastLabel.Text = '-- kW';

predictedForecastLabel.FontWeight = 'bold';

predictedForecastLabel.Layout.Row = 4;
predictedForecastLabel.Layout.Column = 2;

addInfoRow( ...
    forecastGrid,5,'Change');

forecastChangeLabel = uilabel(forecastGrid);

forecastChangeLabel.Text = '-- kW';

forecastChangeLabel.FontWeight = 'bold';

forecastChangeLabel.Layout.Row = 5;
forecastChangeLabel.Layout.Column = 2;

addInfoRow( ...
    forecastGrid,6,'Horizon');

horizonLabel = uilabel(forecastGrid);

horizonLabel.Text = '15 minutes';

horizonLabel.FontWeight = 'bold';

horizonLabel.Layout.Row = 6;
horizonLabel.Layout.Column = 2;

%% ============================================================
% ELECTRICAL PANEL
%% ============================================================

electricalPanel = uipanel(mainGrid);

electricalPanel.Title = 'ELECTRICAL MONITOR';
electricalPanel.FontWeight = 'bold';

electricalPanel.Layout.Row = 4;
electricalPanel.Layout.Column = [1 4];

electricalGrid = uigridlayout( ...
    electricalPanel,[2 4]);

electricalGrid.RowHeight = {25,25};

electricalGrid.ColumnWidth = ...
    {'1x','1x','1x','1x'};

voltageL1 = createMetric(electricalGrid,1,1,'L1');
voltageL2 = createMetric(electricalGrid,1,2,'L2');
voltageL3 = createMetric(electricalGrid,1,3,'L3');
frequency = createMetric(electricalGrid,1,4,'Hz');

voltageL1Value = voltageL1.Value;
voltageL2Value = voltageL2.Value;
voltageL3Value = voltageL3.Value;
frequencyValue = frequency.Value;

%% ============================================================
% LOAD CONDITION PANEL
%% ============================================================

loadPanel = uipanel(mainGrid);

loadPanel.Title = 'LOAD CONDITION';
loadPanel.FontWeight = 'bold';

loadPanel.Layout.Row = 4;
loadPanel.Layout.Column = [5 8];

loadGrid = uigridlayout(loadPanel,[2 3]);

loadGrid.RowHeight = {25,25};

loadGrid.ColumnWidth = {'1x','1x','1x'};

motorValue = createMetric(loadGrid,1,1,'Motor');
compressorValue = createMetric(loadGrid,1,2,'Compressor');
pumpValue = createMetric(loadGrid,1,3,'Pump');

motorLabel = motorValue.Value;
compressorLabel = compressorValue.Value;
pumpLabel = pumpValue.Value;

%% ============================================================
% AI HEALTH PANEL
%% ============================================================

aiPanel = uipanel(mainGrid);

aiPanel.Title = 'AI MODEL';

aiPanel.FontWeight = 'bold';

aiPanel.Layout.Row = 4;
aiPanel.Layout.Column = [9 12];

aiGrid = uigridlayout(aiPanel,[2 3]);

aiGrid.RowHeight = {25,25};

aiGrid.ColumnWidth = {'1x','1x','1x'};

featureMetric = createMetric(aiGrid,1,1,'Features');
modelMetric = createMetric(aiGrid,1,2,'Model');
forecastMetric = createMetric(aiGrid,1,3,'Horizon');

featureLabel = featureMetric.Value;
modelLabel = modelMetric.Value;
forecastLabel = forecastMetric.Value;

featureLabel.Text = '72';
modelLabel.Text = 'V6';
forecastLabel.Text = '15 min';

%% ============================================================
% BUTTON BAR
%% ============================================================

buttonGrid = uigridlayout(mainGrid,[1 4]);

buttonGrid.Layout.Row = 5;
buttonGrid.Layout.Column = [1 12];

buttonGrid.ColumnWidth = ...
    {'1x','1x','1x','1x'};

buttonGrid.Padding = [100 4 100 4];

runButton = uibutton( ...
    buttonGrid, ...
    'push');

runButton.Text = 'RUN FORECAST';

runButton.FontWeight = 'bold';

runButton.ButtonPushedFcn = @runForecast;

refreshButton = uibutton( ...
    buttonGrid, ...
    'push');

refreshButton.Text = 'REFRESH';

refreshButton.ButtonPushedFcn = @refreshDashboard;

saveButton = uibutton( ...
    buttonGrid, ...
    'push');

saveButton.Text = 'SAVE RESULT';

saveButton.ButtonPushedFcn = @saveResult;

exitButton = uibutton( ...
    buttonGrid, ...
    'push');

exitButton.Text = 'CLOSE';

exitButton.ButtonPushedFcn = ...
    @(~,~) delete(fig);

%% ============================================================
% FOOTER
%% ============================================================

footer = uilabel(mainGrid);

footer.Text = ...
    'Industrial AI Load Management  |  ANN V6  |  15-Minute Forecast  |  Monitoring System';

footer.HorizontalAlignment = 'center';

footer.FontSize = 8;

footer.Layout.Row = 6;
footer.Layout.Column = [1 12];

%% ============================================================
% INITIAL DISPLAY
%% ============================================================

updateDashboard();

fprintf('\n[PASS] Dashboard V4.1 initialized\n');
fprintf('[PASS] ANN V6 15-minute forecast ready\n');

fprintf('============================================================\n\n');

%% ============================================================
% CREATE CARD
%% ============================================================

    function card = createCard(parent,rowRange,titleText,valueText)

        card = uipanel(parent);

        card.Layout.Row = 2;
        card.Layout.Column = rowRange;

        card.Title = titleText;

        card.FontSize = 8;
        card.FontWeight = 'bold';

        cardGrid = uigridlayout(card,[1 1]);

        cardGrid.Padding = [3 3 3 3];

        value = uilabel(cardGrid);

        value.Text = valueText;

        value.HorizontalAlignment = 'center';

        value.FontSize = 14;

        value.FontWeight = 'bold';

        card.Value = value;

    end

%% ============================================================
% CREATE INFORMATION ROW
%% ============================================================

    function addInfoRow(parent,row,textValue)

        label = uilabel(parent);

        label.Text = textValue;

        label.FontSize = 8;

        label.Layout.Row = row;

        label.Layout.Column = 1;

    end

%% ============================================================
% CREATE METRIC
%% ============================================================

    function metric = createMetric(parent,row,col,textValue)

        metric = uilabel(parent);

        metric.Text = textValue;

        metric.HorizontalAlignment = 'center';

        metric.FontSize = 9;

        metric.FontWeight = 'bold';

        metric.Layout.Row = row;
        metric.Layout.Column = col;

        metric.Value = uilabel(parent);

        metric.Value.Text = '---';

        metric.Value.HorizontalAlignment = 'center';

        metric.Value.FontSize = 9;

        metric.Value.FontWeight = 'bold';

        metric.Value.Layout.Row = row+1;

        metric.Value.Layout.Column = col;

    end

%% ============================================================
% UPDATE DASHBOARD
%% ============================================================

    function updateDashboard(~,~)

        idx = height(data);

        currentLoad = data.activePower(idx);

        currentTime = data.time(idx);

        %% Current load

        currentValue.Text = ...
            sprintf('%.2f kW',currentLoad);

        %% Electrical

        if ismember('voltageL1',data.Properties.VariableNames)
            voltageL1Value.Text = ...
                sprintf('%.1f V',data.voltageL1(idx));
        end

        if ismember('voltageL2',data.Properties.VariableNames)
            voltageL2Value.Text = ...
                sprintf('%.1f V',data.voltageL2(idx));
        end

        if ismember('voltageL3',data.Properties.VariableNames)
            voltageL3Value.Text = ...
                sprintf('%.1f V',data.voltageL3(idx));
        end

        if ismember('frequency',data.Properties.VariableNames)
            frequencyValue.Text = ...
                sprintf('%.2f',data.frequency(idx));
        end

        %% Machine loads

        if ismember('Motor_Line_1_kW',data.Properties.VariableNames)

            motorLabel.Text = ...
                sprintf('%.1f kW', ...
                data.Motor_Line_1_kW(idx));

        end

        if ismember('Compressor_1_kW',data.Properties.VariableNames)

            compressorLabel.Text = ...
                sprintf('%.1f kW', ...
                data.Compressor_1_kW(idx));

        end

        if ismember('Pump_1_kW',data.Properties.VariableNames)

            pumpLabel.Text = ...
                sprintf('%.1f kW', ...
                data.Pump_1_kW(idx));

        end

        %% Forecast information

        inputTimeLabel.Text = ...
            datestr(currentTime,'dd-mmm HH:MM');

        targetTimeLabel.Text = ...
            datestr(currentTime + minutes(15),'dd-mmm HH:MM');

        currentForecastLabel.Text = ...
            sprintf('%.2f kW',currentLoad);

        %% Trend

        startIdx = max(1,height(data)-95);

        cla(ax);

        plot( ...
            ax, ...
            data.time(startIdx:end), ...
            data.activePower(startIdx:end), ...
            'LineWidth',1.4);

        grid(ax,'on');

        title(ax,'Recent Industrial Load');

        xlabel(ax,'Time');
        ylabel(ax,'kW');

        clockLabel.Text = ...
            datestr(datetime('now'),'dd-mmm-yyyy HH:MM');

        statusValue.Text = 'READY';

    end

%% ============================================================
% RUN FORECAST
%% ============================================================

    function runForecast(~,~)

        try

            %% Use final available V6 test sample

            XInput = D.XTest(:,end);

            %% Normalize

            XNorm = ...
                mapminmax('apply',XInput,PS);

            %% ANN prediction

            predictionNorm = net(XNorm);

            %% Reverse normalization

            predictedLoad = ...
                mapminmax('reverse', ...
                predictionNorm,YPS);

            predictedLoad = double(predictedLoad(1));

            %% Current sample

            idx = height(data);

            currentLoad = ...
                double(data.activePower(idx));

            currentTime = data.time(idx);

            targetTime = ...
                currentTime + minutes(15);

            loadChange = ...
                predictedLoad-currentLoad;

            %% Store

            lastPrediction = predictedLoad;
            lastInputTime = currentTime;
            lastTargetTime = targetTime;
            lastCurrentLoad = currentLoad;

            %% KPI

            currentValue.Text = ...
                sprintf('%.2f kW',currentLoad);

            forecastValue.Text = ...
                sprintf('%.2f kW',predictedLoad);

            changeValue.Text = ...
                sprintf('%+.2f kW',loadChange);

            %% Status

            if predictedLoad >= 500

                statusText = 'CRITICAL';

            elseif predictedLoad >= 450

                statusText = 'WARNING';

            elseif loadChange > 30

                statusText = 'RISING';

            elseif loadChange < -30

                statusText = 'FALLING';

            else

                statusText = 'NORMAL';

            end

            statusValue.Text = statusText;

            %% Forecast information

            inputTimeLabel.Text = ...
                datestr(currentTime,'dd-mmm HH:MM');

            targetTimeLabel.Text = ...
                datestr(targetTime,'dd-mmm HH:MM');

            currentForecastLabel.Text = ...
                sprintf('%.2f kW',currentLoad);

            predictedForecastLabel.Text = ...
                sprintf('%.2f kW',predictedLoad);

            forecastChangeLabel.Text = ...
                sprintf('%+.2f kW',loadChange);

            %% Plot

            startIdx = max(1,height(data)-95);

            cla(ax);

            plot( ...
                ax, ...
                data.time(startIdx:end), ...
                data.activePower(startIdx:end), ...
                'LineWidth',1.4);

            hold(ax,'on');

            plot( ...
                ax, ...
                currentTime, ...
                currentLoad, ...
                'o', ...
                'MarkerSize',7, ...
                'LineWidth',1.5);

            plot( ...
                ax, ...
                targetTime, ...
                predictedLoad, ...
                'x', ...
                'MarkerSize',9, ...
                'LineWidth',2);

            hold(ax,'off');

            grid(ax,'on');

            title(ax,'15-Minute AI Forecast');

            xlabel(ax,'Time');
            ylabel(ax,'Load (kW)');

            %% Alarm

            if predictedLoad >= 500

                alarmValue.Text = '1';

            elseif predictedLoad >= 450

                alarmValue.Text = '1';

            else

                alarmValue.Text = '0';

            end

            %% Console

            fprintf('\n');
            fprintf('ANN V6 FORECAST EXECUTED\n');
            fprintf('Input time  : %s\n', ...
                datestr(currentTime));

            fprintf('Target time : %s\n', ...
                datestr(targetTime));

            fprintf('Current     : %.2f kW\n', ...
                currentLoad);

            fprintf('Predicted   : %.2f kW\n', ...
                predictedLoad);

            fprintf('Change      : %+.2f kW\n', ...
                loadChange);

            fprintf('\n');

        catch ME

            uialert( ...
                fig, ...
                ME.message, ...
                'Forecast Error');

        end

    end

%% ============================================================
% REFRESH
%% ============================================================

    function refreshDashboard(~,~)

        try

            data = readtable(rawDataFile);

            data = sortrows(data,'time');

            updateDashboard();

            uialert( ...
                fig, ...
                'Dashboard refreshed successfully.', ...
                'Refresh');

        catch ME

            uialert( ...
                fig, ...
                ME.message, ...
                'Refresh Error');

        end

    end

%% ============================================================
% SAVE RESULT
%% ============================================================

    function saveResult(~,~)

        if isnan(lastPrediction)

            uialert( ...
                fig, ...
                'Run the AI forecast before saving a result.', ...
                'No Forecast');

            return;

        end

        resultsFolder = ...
            fullfile(projectRoot,'results');

        if ~exist(resultsFolder,'dir')
            mkdir(resultsFolder);
        end

        saveFile = fullfile( ...
            resultsFolder, ...
            'dashboard_v6_forecast_history.csv');

        loadChange = ...
            lastPrediction-lastCurrentLoad;

        resultTable = table( ...
            lastInputTime, ...
            lastTargetTime, ...
            lastCurrentLoad, ...
            lastPrediction, ...
            loadChange, ...
            'VariableNames', ...
            {'InputTime', ...
             'TargetTime', ...
             'CurrentLoad_kW', ...
             'PredictedLoad_kW', ...
             'Change_kW'});

        if isfile(saveFile)

            writetable( ...
                resultTable, ...
                saveFile, ...
                'WriteMode','append');

        else

            writetable( ...
                resultTable, ...
                saveFile);

        end

        uialert( ...
            fig, ...
            'Forecast result saved successfully.', ...
            'Saved');

    end

end