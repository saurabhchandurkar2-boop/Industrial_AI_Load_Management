function industrial_ai_dashboard_v6
%% ============================================================
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% Dashboard V6 - UI Improved Professional Edition
% ANN V6 | 72 Features | 15-Minute Ahead Forecast
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('      INDUSTRIAL AI LOAD MANAGEMENT SYSTEM - V6\n');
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
% LOAD ANN V6 MODEL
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
PS  = M.PS;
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

if ~isfield(D,'XTest')
    error('XTest not found in ANN V6 dataset.');
end

if ~isfield(D,'YTest')
    error('YTest not found in ANN V6 dataset.');
end

if size(D.XTest,1) ~= 72
    error('Forecast dataset does not contain 72 features.');
end

fprintf('[PASS] 72-feature forecast dataset loaded\n');

%% ============================================================
% LOAD RAW INDUSTRIAL DATA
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

lastPrediction  = NaN;
lastInputTime   = NaT;
lastTargetTime  = NaT;
lastCurrentLoad = NaN;

%% ============================================================
% COLORS
%% ============================================================

bgColor     = [0.96 0.97 0.98];
panelColor  = [1.00 1.00 1.00];
headerColor = [0.93 0.95 0.97];

%% ============================================================
% MAIN WINDOW
%% ============================================================

fig = uifigure( ...
    'Name','Industrial AI Load Management System - V6', ...
    'Position',[120 70 1000 650], ...
    'Color',bgColor, ...
    'Resize','on');

%% ============================================================
% MAIN GRID
%% ============================================================

mainGrid = uigridlayout(fig,[6 12]);

mainGrid.RowHeight = { ...
    68, ...      % Header
    82, ...      % KPI
    245, ...     % Trend
    105, ...     % Monitoring
    55, ...      % Buttons
    25};         % Footer

mainGrid.ColumnWidth = { ...
    '1x','1x','1x','1x', ...
    '1x','1x','1x','1x', ...
    '1x','1x','1x','1x'};

mainGrid.Padding = [14 12 14 10];

mainGrid.RowSpacing = 8;
mainGrid.ColumnSpacing = 8;

%% ============================================================
% HEADER
%% ============================================================

header = uipanel(mainGrid);

header.Layout.Row = 1;
header.Layout.Column = [1 12];

header.BorderType = 'none';
header.BackgroundColor = headerColor;

headerGrid = uigridlayout(header,[2 3]);

% IMPORTANT:
% Fixed widths prevent the date and title from being compressed.

headerGrid.RowHeight = {34,24};

headerGrid.ColumnWidth = { ...
    '1x', ...
    150, ...
    190};

headerGrid.Padding = [10 5 10 5];

headerGrid.ColumnSpacing = 8;

%% TITLE

titleLabel = uilabel(headerGrid);

titleLabel.Text = ...
    'INDUSTRIAL AI LOAD MANAGEMENT SYSTEM';

titleLabel.FontSize = 15;
titleLabel.FontWeight = 'bold';

titleLabel.HorizontalAlignment = 'left';

titleLabel.Layout.Row = 1;
titleLabel.Layout.Column = 1;

%% SUBTITLE

subtitleLabel = uilabel(headerGrid);

subtitleLabel.Text = ...
    'ANN V6  |  72 FEATURES  |  15-MINUTE AHEAD FORECAST';

subtitleLabel.FontSize = 9;
subtitleLabel.FontWeight = 'bold';

subtitleLabel.HorizontalAlignment = 'left';

subtitleLabel.Layout.Row = 2;
subtitleLabel.Layout.Column = 1;

%% AI STATUS

modelStatus = uilabel(headerGrid);

modelStatus.Text = '●  AI ONLINE';

modelStatus.FontSize = 10;
modelStatus.FontWeight = 'bold';

modelStatus.HorizontalAlignment = 'center';
modelStatus.VerticalAlignment = 'center';

modelStatus.Layout.Row = [1 2];
modelStatus.Layout.Column = 2;

%% DATE / TIME

clockLabel = uilabel(headerGrid);

clockLabel.Text = datestr( ...
    datetime('now'), ...
    'dd-mmm-yyyy HH:MM');

clockLabel.FontSize = 10;
clockLabel.FontWeight = 'bold';

clockLabel.HorizontalAlignment = 'center';
clockLabel.VerticalAlignment = 'center';

clockLabel.Layout.Row = [1 2];
clockLabel.Layout.Column = 3;

%% ============================================================
% KPI CARDS
%% ============================================================

currentValue = createCard( ...
    mainGrid, ...
    1,2, ...
    'CURRENT LOAD', ...
    '--- kW');

forecastValue = createCard( ...
    mainGrid, ...
    3,4, ...
    'AI FORECAST +15 MIN', ...
    '--- kW');

changeValue = createCard( ...
    mainGrid, ...
    5,6, ...
    'EXPECTED CHANGE', ...
    '--- kW');

statusValue = createCard( ...
    mainGrid, ...
    7,8, ...
    'SYSTEM STATUS', ...
    'READY');

alarmValue = createCard( ...
    mainGrid, ...
    9,10, ...
    'ALARMS', ...
    '0');

accuracyValue = createCard( ...
    mainGrid, ...
    11,12, ...
    'MODEL ACCURACY', ...
    'R² 0.9962');

%% ============================================================
% TREND PANEL
%% ============================================================

trendPanel = uipanel(mainGrid);

trendPanel.Title = 'LOAD TREND';
trendPanel.FontWeight = 'bold';
trendPanel.FontSize = 10;

trendPanel.BackgroundColor = panelColor;

trendPanel.Layout.Row = 3;
trendPanel.Layout.Column = [1 8];

trendGrid = uigridlayout(trendPanel,[1 1]);

trendGrid.Padding = [8 8 8 8];

ax = uiaxes(trendGrid);

ax.XGrid = 'on';
ax.YGrid = 'on';

ax.FontSize = 9;

xlabel(ax,'Time');
ylabel(ax,'Load (kW)');

title(ax,'Recent Industrial Load');

%% ============================================================
% FORECAST INFORMATION
%% ============================================================

forecastPanel = uipanel(mainGrid);

forecastPanel.Title = '15-MINUTE AI FORECAST';
forecastPanel.FontWeight = 'bold';
forecastPanel.FontSize = 10;

forecastPanel.BackgroundColor = panelColor;

forecastPanel.Layout.Row = 3;
forecastPanel.Layout.Column = [9 12];

forecastGrid = uigridlayout(forecastPanel,[6 2]);

forecastGrid.RowHeight = ...
    {30,30,30,30,30,30};

forecastGrid.ColumnWidth = ...
    {105,'1x'};

forecastGrid.Padding = [10 8 10 8];

forecastGrid.RowSpacing = 2;

%% Input Time

addInfoRow(forecastGrid,1,'Input Time');

inputTimeLabel = uilabel(forecastGrid);

inputTimeLabel.Text = '--';

inputTimeLabel.FontSize = 9;
inputTimeLabel.FontWeight = 'bold';

inputTimeLabel.HorizontalAlignment = 'left';

inputTimeLabel.Layout.Row = 1;
inputTimeLabel.Layout.Column = 2;

%% Target Time

addInfoRow(forecastGrid,2,'Target Time');

targetTimeLabel = uilabel(forecastGrid);

targetTimeLabel.Text = '--';

targetTimeLabel.FontSize = 9;
targetTimeLabel.FontWeight = 'bold';

targetTimeLabel.HorizontalAlignment = 'left';

targetTimeLabel.Layout.Row = 2;
targetTimeLabel.Layout.Column = 2;

%% Current

addInfoRow(forecastGrid,3,'Current');

currentForecastLabel = uilabel(forecastGrid);

currentForecastLabel.Text = '-- kW';

currentForecastLabel.FontSize = 9;
currentForecastLabel.FontWeight = 'bold';

currentForecastLabel.Layout.Row = 3;
currentForecastLabel.Layout.Column = 2;

%% Predicted

addInfoRow(forecastGrid,4,'Predicted');

predictedForecastLabel = uilabel(forecastGrid);

predictedForecastLabel.Text = '-- kW';

predictedForecastLabel.FontSize = 9;
predictedForecastLabel.FontWeight = 'bold';

predictedForecastLabel.Layout.Row = 4;
predictedForecastLabel.Layout.Column = 2;

%% Change

addInfoRow(forecastGrid,5,'Change');

forecastChangeLabel = uilabel(forecastGrid);

forecastChangeLabel.Text = '-- kW';

forecastChangeLabel.FontSize = 9;
forecastChangeLabel.FontWeight = 'bold';

forecastChangeLabel.Layout.Row = 5;
forecastChangeLabel.Layout.Column = 2;

%% Horizon

addInfoRow(forecastGrid,6,'Horizon');

horizonLabel = uilabel(forecastGrid);

horizonLabel.Text = '15 minutes';

horizonLabel.FontSize = 9;
horizonLabel.FontWeight = 'bold';

horizonLabel.Layout.Row = 6;
horizonLabel.Layout.Column = 2;

%% ============================================================
% ELECTRICAL MONITOR
%% ============================================================

electricalPanel = uipanel(mainGrid);

electricalPanel.Title = 'ELECTRICAL MONITOR';
electricalPanel.FontWeight = 'bold';
electricalPanel.FontSize = 9;

electricalPanel.BackgroundColor = panelColor;

electricalPanel.Layout.Row = 4;
electricalPanel.Layout.Column = [1 4];

electricalGrid = uigridlayout( ...
    electricalPanel,[2 4]);

electricalGrid.RowHeight = {30,30};

electricalGrid.ColumnWidth = ...
    {'1x','1x','1x','1x'};

electricalGrid.Padding = [5 5 5 5];

voltageL1 = createMetric( ...
    electricalGrid,1,1,'L1');

voltageL2 = createMetric( ...
    electricalGrid,1,2,'L2');

voltageL3 = createMetric( ...
    electricalGrid,1,3,'L3');

frequency = createMetric( ...
    electricalGrid,1,4,'Hz');

voltageL1Value = voltageL1;
voltageL2Value = voltageL2;
voltageL3Value = voltageL3;
frequencyValue = frequency;

%% ============================================================
% LOAD CONDITION
%% ============================================================

loadPanel = uipanel(mainGrid);

loadPanel.Title = 'LOAD CONDITION';
loadPanel.FontWeight = 'bold';
loadPanel.FontSize = 9;

loadPanel.BackgroundColor = panelColor;

loadPanel.Layout.Row = 4;
loadPanel.Layout.Column = [5 8];

loadGrid = uigridlayout(loadPanel,[2 3]);

loadGrid.RowHeight = {30,30};

loadGrid.ColumnWidth = ...
    {'1x','1x','1x'};

loadGrid.Padding = [5 5 5 5];

motorLabel = createMetric( ...
    loadGrid,1,1,'Motor');

compressorLabel = createMetric( ...
    loadGrid,1,2,'Compressor');

pumpLabel = createMetric( ...
    loadGrid,1,3,'Pump');

%% ============================================================
% AI MODEL PANEL
%% ============================================================

aiPanel = uipanel(mainGrid);

aiPanel.Title = 'AI MODEL';
aiPanel.FontWeight = 'bold';
aiPanel.FontSize = 9;

aiPanel.BackgroundColor = panelColor;

aiPanel.Layout.Row = 4;
aiPanel.Layout.Column = [9 12];

aiGrid = uigridlayout(aiPanel,[2 3]);

aiGrid.RowHeight = {30,30};

aiGrid.ColumnWidth = ...
    {'1x','1x','1x'};

aiGrid.Padding = [5 5 5 5];

featureLabel = createMetric( ...
    aiGrid,1,1,'Features');

modelLabel = createMetric( ...
    aiGrid,1,2,'Model');

forecastLabel = createMetric( ...
    aiGrid,1,3,'Horizon');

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

buttonGrid.Padding = [120 5 120 5];

buttonGrid.ColumnSpacing = 12;

%% RUN

runButton = uibutton( ...
    buttonGrid,'push');

runButton.Text = 'RUN FORECAST';

runButton.FontSize = 10;
runButton.FontWeight = 'bold';

runButton.ButtonPushedFcn = @runForecast;

%% REFRESH

refreshButton = uibutton( ...
    buttonGrid,'push');

refreshButton.Text = 'REFRESH';

refreshButton.FontSize = 10;

refreshButton.ButtonPushedFcn = @refreshDashboard;

%% SAVE

saveButton = uibutton( ...
    buttonGrid,'push');

saveButton.Text = 'SAVE RESULT';

saveButton.FontSize = 10;

saveButton.ButtonPushedFcn = @saveResult;

%% CLOSE

exitButton = uibutton( ...
    buttonGrid,'push');

exitButton.Text = 'CLOSE';

exitButton.FontSize = 10;

exitButton.ButtonPushedFcn = ...
    @(~,~) delete(fig);

%% ============================================================
% FOOTER
%% ============================================================

footer = uilabel(mainGrid);

footer.Text = ...
    'Industrial AI Load Management  |  ANN V6  |  72 Features  |  15-Minute Forecast';

footer.HorizontalAlignment = 'center';

footer.FontSize = 8;

footer.Layout.Row = 6;
footer.Layout.Column = [1 12];

%% ============================================================
% INITIAL DISPLAY
%% ============================================================

updateDashboard();

fprintf('\n[PASS] Dashboard V6 initialized\n');
fprintf('[PASS] ANN V6 15-minute forecast ready\n');

fprintf('============================================================\n\n');

%% ============================================================
% CREATE KPI CARD
%
% IMPORTANT:
% This function returns the VALUE LABEL directly.
% It does NOT try to create card.Value or card.valueLabel.
%% ============================================================

    function valueLabel = createCard( ...
            parent,columnStart,columnEnd,titleText,valueText)

        card = uipanel(parent);

        card.Layout.Row = 2;

        card.Layout.Column = ...
            [columnStart columnEnd];

        card.Title = titleText;

        card.FontSize = 8;

        card.FontWeight = 'bold';

        card.BackgroundColor = panelColor;

        cardGrid = uigridlayout(card,[1 1]);

        cardGrid.Padding = [5 5 5 5];

        valueLabel = uilabel(cardGrid);

        valueLabel.Text = valueText;

        valueLabel.HorizontalAlignment = 'center';

        valueLabel.VerticalAlignment = 'center';

        valueLabel.FontSize = 15;

        valueLabel.FontWeight = 'bold';

    end

%% ============================================================
% CREATE INFORMATION ROW
%% ============================================================

    function addInfoRow(parent,row,textValue)

        label = uilabel(parent);

        label.Text = textValue;

        label.FontSize = 9;

        label.FontWeight = 'bold';

        label.Layout.Row = row;

        label.Layout.Column = 1;

    end

%% ============================================================
% CREATE METRIC
%
% Returns the VALUE LABEL directly.
%% ============================================================

    function valueLabel = createMetric( ...
            parent,row,col,textValue)

        label = uilabel(parent);

        label.Text = textValue;

        label.HorizontalAlignment = 'center';

        label.FontSize = 8;

        label.FontWeight = 'bold';

        label.Layout.Row = row;

        label.Layout.Column = col;

        valueLabel = uilabel(parent);

        valueLabel.Text = '---';

        valueLabel.HorizontalAlignment = 'center';

        valueLabel.VerticalAlignment = 'center';

        valueLabel.FontSize = 9;

        valueLabel.FontWeight = 'bold';

        valueLabel.Layout.Row = row + 1;

        valueLabel.Layout.Column = col;

    end

%% ============================================================
% UPDATE DASHBOARD
%% ============================================================

    function updateDashboard(~,~)

        idx = height(data);

        currentLoad = double(data.activePower(idx));

        currentTime = data.time(idx);

        %% Current load

        currentValue.Text = ...
            sprintf('%.2f kW',currentLoad);

        %% Electrical parameters

        if ismember( ...
                'voltageL1', ...
                data.Properties.VariableNames)

            voltageL1Value.Text = ...
                sprintf('%.1f V', ...
                data.voltageL1(idx));

        end

        if ismember( ...
                'voltageL2', ...
                data.Properties.VariableNames)

            voltageL2Value.Text = ...
                sprintf('%.1f V', ...
                data.voltageL2(idx));

        end

        if ismember( ...
                'voltageL3', ...
                data.Properties.VariableNames)

            voltageL3Value.Text = ...
                sprintf('%.1f V', ...
                data.voltageL3(idx));

        end

        if ismember( ...
                'frequency', ...
                data.Properties.VariableNames)

            frequencyValue.Text = ...
                sprintf('%.2f Hz', ...
                data.frequency(idx));

        end

        %% Machine loads

        if ismember( ...
                'Motor_Line_1_kW', ...
                data.Properties.VariableNames)

            motorLabel.Text = ...
                sprintf('%.1f kW', ...
                data.Motor_Line_1_kW(idx));

        end

        if ismember( ...
                'Compressor_1_kW', ...
                data.Properties.VariableNames)

            compressorLabel.Text = ...
                sprintf('%.1f kW', ...
                data.Compressor_1_kW(idx));

        end

        if ismember( ...
                'Pump_1_kW', ...
                data.Properties.VariableNames)

            pumpLabel.Text = ...
                sprintf('%.1f kW', ...
                data.Pump_1_kW(idx));

        end

        %% Forecast information

        inputTimeLabel.Text = ...
            datestr(currentTime, ...
            'dd-mmm-yyyy HH:MM');

        targetTimeLabel.Text = ...
            datestr( ...
            currentTime + minutes(15), ...
            'dd-mmm-yyyy HH:MM');

        currentForecastLabel.Text = ...
            sprintf('%.2f kW',currentLoad);

        %% Trend

        startIdx = ...
            max(1,height(data)-95);

        cla(ax);

        plot( ...
            ax, ...
            data.time(startIdx:end), ...
            data.activePower(startIdx:end), ...
            'LineWidth',1.4);

        grid(ax,'on');

        title(ax,'Recent Industrial Load');

        xlabel(ax,'Time');

        ylabel(ax,'Load (kW)');

        %% Clock

        clockLabel.Text = ...
            datestr( ...
            datetime('now'), ...
            'dd-mmm-yyyy HH:MM');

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

            predictionNorm = ...
                net(XNorm);

            %% Reverse normalization

            predictedLoad = ...
                mapminmax( ...
                'reverse', ...
                predictionNorm, ...
                YPS);

            predictedLoad = ...
                double(predictedLoad(1));

            %% Current sample

            idx = height(data);

            currentLoad = ...
                double(data.activePower(idx));

            currentTime = ...
                data.time(idx);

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
                datestr( ...
                currentTime, ...
                'dd-mmm-yyyy HH:MM');

            targetTimeLabel.Text = ...
                datestr( ...
                targetTime, ...
                'dd-mmm-yyyy HH:MM');

            currentForecastLabel.Text = ...
                sprintf('%.2f kW',currentLoad);

            predictedForecastLabel.Text = ...
                sprintf('%.2f kW',predictedLoad);

            forecastChangeLabel.Text = ...
                sprintf('%+.2f kW',loadChange);

            %% Trend

            startIdx = ...
                max(1,height(data)-95);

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

            if predictedLoad >= 450

                alarmValue.Text = '1';

            else

                alarmValue.Text = '0';

            end

            %% Console output

            fprintf('\n');
            fprintf('------------------------------------------------------------\n');
            fprintf('             ANN V6 FORECAST EXECUTED\n');
            fprintf('------------------------------------------------------------\n');

            fprintf( ...
                'Input time  : %s\n', ...
                datestr( ...
                currentTime, ...
                'dd-mmm-yyyy HH:MM:SS'));

            fprintf( ...
                'Target time : %s\n', ...
                datestr( ...
                targetTime, ...
                'dd-mmm-yyyy HH:MM:SS'));

            fprintf( ...
                'Current     : %.2f kW\n', ...
                currentLoad);

            fprintf( ...
                'Predicted   : %.2f kW\n', ...
                predictedLoad);

            fprintf( ...
                'Change      : %+.2f kW\n', ...
                loadChange);

            fprintf( ...
                'Status      : %s\n', ...
                statusText);

            fprintf( ...
                'Alarm       : %s\n', ...
                alarmValue.Text);

            fprintf( ...
                '------------------------------------------------------------\n');

        catch ME

            uialert( ...
                fig, ...
                ME.message, ...
                'Forecast Error');

        end

    end

%% ============================================================
% REFRESH DASHBOARD
%% ============================================================

    function refreshDashboard(~,~)

        try

            data = readtable(rawDataFile);

            data = sortrows(data,'time');

            updateDashboard();

            fprintf( ...
                '[PASS] Dashboard data refreshed\n');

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

        fprintf( ...
            '[PASS] Forecast result saved to:\n%s\n', ...
            saveFile);

        uialert( ...
            fig, ...
            'Forecast result saved successfully.', ...
            'Saved');

    end

end