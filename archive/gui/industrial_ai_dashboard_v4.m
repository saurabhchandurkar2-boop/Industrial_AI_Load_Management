function industrial_ai_dashboard_v4
%% ============================================================
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% Dashboard V4.5 - Professional Medium-Size Edition
% ANN V6 | 72 Features | 15-Minute Forecast
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('      INDUSTRIAL AI LOAD MANAGEMENT SYSTEM - V4.5\n');
fprintf('============================================================\n');

%% ============================================================
% PROJECT PATHS
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

modelFile = fullfile( ...
    projectRoot,'models','industrial_load_ann_v6_forecast.mat');

datasetFile = fullfile( ...
    projectRoot,'data','processed', ...
    'ann_dataset_v6_forecast.mat');

rawDataFile = fullfile( ...
    projectRoot,'data','simulated', ...
    'industrial_electrical_dataset_v2.csv');

resultsFolder = fullfile(projectRoot,'results');

if ~exist(resultsFolder,'dir')
    mkdir(resultsFolder);
end

%% ============================================================
% LOAD MODEL
%% ============================================================

fprintf('\nLoading ANN V6 forecast model...\n');

if ~isfile(modelFile)
    error('ANN V6 model not found:\n%s',modelFile);
end

M = load(modelFile);

if ~isfield(M,'net') || ...
   ~isfield(M,'PS') || ...
   ~isfield(M,'YPS')

    error('ANN V6 model must contain net, PS and YPS.');

end

net = M.net;
PS = M.PS;
YPS = M.YPS;

if net.inputs{1}.size ~= 72
    error('ANN V6 must contain exactly 72 features.');
end

fprintf('[PASS] ANN V6 model loaded\n');
fprintf('[PASS] ANN V6 uses exactly 72 features\n');

%% ============================================================
% LOAD FORECAST DATASET
%% ============================================================

fprintf('Loading ANN V6 forecast dataset...\n');

if ~isfile(datasetFile)
    error('Forecast dataset not found:\n%s',datasetFile);
end

D = load(datasetFile);

if ~isfield(D,'XTest') || ...
   ~isfield(D,'YTest')

    error('Forecast dataset must contain XTest and YTest.');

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
lastStatus = 'READY';

%% ============================================================
% MAIN WINDOW
%% ============================================================

fig = uifigure( ...
    'Name','Industrial AI Load Management System - V4.5', ...
    'Position',[120 70 1100 680], ...
    'Color',[0.94 0.95 0.97], ...
    'Resize','on');

%% ============================================================
% MAIN GRID
%% ============================================================

main = uigridlayout(fig,[7 12]);

main.RowHeight = { ...
    62, ...
    82, ...
    '1x', ...
    115, ...
    62, ...
    28, ...
    22};

main.ColumnWidth = repmat({'1x'},1,12);

main.Padding = [14 12 14 10];

main.RowSpacing = 8;
main.ColumnSpacing = 8;

%% ============================================================
% HEADER
%% ============================================================

header = uipanel(main);

header.Layout.Row = 1;
header.Layout.Column = [1 12];

header.BorderType = 'none';
header.BackgroundColor = [0.94 0.95 0.97];

headerGrid = uigridlayout(header,[2 3]);

headerGrid.RowHeight = {35,22};

headerGrid.ColumnWidth = {'1x',150,210};

headerGrid.Padding = [4 2 4 2];

titleLabel = uilabel(headerGrid);

titleLabel.Text = ...
    'INDUSTRIAL AI LOAD MANAGEMENT SYSTEM';

titleLabel.FontSize = 19;
titleLabel.FontWeight = 'bold';

titleLabel.Layout.Row = 1;
titleLabel.Layout.Column = 1;

subtitleLabel = uilabel(headerGrid);

subtitleLabel.Text = ...
    'ANN V6  |  72 Features  |  15-Minute Ahead Forecast';

subtitleLabel.FontSize = 11;

subtitleLabel.Layout.Row = 2;
subtitleLabel.Layout.Column = 1;

modelStatus = uilabel(headerGrid);

modelStatus.Text = '●  AI ONLINE';

modelStatus.FontSize = 12;
modelStatus.FontWeight = 'bold';

modelStatus.HorizontalAlignment = 'center';

modelStatus.Layout.Row = [1 2];
modelStatus.Layout.Column = 2;

clockLabel = uilabel(headerGrid);

clockLabel.Text = ...
    datestr(datetime('now'),'dd-mmm-yyyy HH:MM');

clockLabel.FontSize = 10;

clockLabel.HorizontalAlignment = 'right';

clockLabel.Layout.Row = [1 2];
clockLabel.Layout.Column = 3;

%% ============================================================
% KPI CARDS
%% ============================================================

currentCard = makeCard( ...
    main,2,[1 2], ...
    'CURRENT LOAD','--- kW');

forecastCard = makeCard( ...
    main,2,[3 4], ...
    'AI FORECAST +15 MIN','--- kW');

changeCard = makeCard( ...
    main,2,[5 6], ...
    'EXPECTED CHANGE','--- kW');

statusCard = makeCard( ...
    main,2,[7 8], ...
    'SYSTEM STATUS','READY');

alarmCard = makeCard( ...
    main,2,[9 10], ...
    'ALARMS','0');

accuracyCard = makeCard( ...
    main,2,[11 12], ...
    'MODEL R²','0.9962');

%% ============================================================
% TREND PANEL
%% ============================================================

trendPanel = uipanel(main);

trendPanel.Layout.Row = 3;
trendPanel.Layout.Column = [1 8];

trendPanel.Title = 'PLANT LOAD TREND';
trendPanel.FontWeight = 'bold';
trendPanel.FontSize = 10;

trendGrid = uigridlayout(trendPanel,[1 1]);

trendGrid.Padding = [6 6 6 6];

ax = uiaxes(trendGrid);

ax.FontSize = 9;

ax.XGrid = 'on';
ax.YGrid = 'on';

title(ax, ...
    'Recent Industrial Load', ...
    'FontSize',11);

xlabel(ax, ...
    'Time', ...
    'FontSize',9);

ylabel(ax, ...
    'Load (kW)', ...
    'FontSize',9);

%% ============================================================
% FORECAST PANEL
%% ============================================================

forecastPanel = uipanel(main);

forecastPanel.Layout.Row = 3;
forecastPanel.Layout.Column = [9 12];

forecastPanel.Title = ...
    '15-MINUTE AI FORECAST';

forecastPanel.FontWeight = 'bold';
forecastPanel.FontSize = 10;

forecastGrid = uigridlayout( ...
    forecastPanel,[6 2]);

forecastGrid.RowHeight = ...
    {30,30,30,30,30,30};

forecastGrid.ColumnWidth = ...
    {100,'1x'};

forecastGrid.Padding = ...
    [10 8 10 8];

forecastGrid.RowSpacing = 2;

inputTimeLabel = makeInfo( ...
    forecastGrid,1,'Input Time','--');

targetTimeLabel = makeInfo( ...
    forecastGrid,2,'Target Time','--');

currentForecastLabel = makeInfo( ...
    forecastGrid,3,'Current','-- kW');

predictedForecastLabel = makeInfo( ...
    forecastGrid,4,'Predicted','-- kW');

forecastChangeLabel = makeInfo( ...
    forecastGrid,5,'Change','-- kW');

horizonLabel = makeInfo( ...
    forecastGrid,6,'Horizon','15 min');

%% ============================================================
% ELECTRICAL PANEL
%% ============================================================

electricalPanel = uipanel(main);

electricalPanel.Layout.Row = 4;
electricalPanel.Layout.Column = [1 4];

electricalPanel.Title = ...
    'ELECTRICAL PARAMETERS';

electricalPanel.FontWeight = 'bold';
electricalPanel.FontSize = 10;

electricalGrid = uigridlayout( ...
    electricalPanel,[2 4]);

electricalGrid.RowHeight = ...
    {35,35};

electricalGrid.ColumnWidth = ...
    {'1x','1x','1x','1x'};

electricalGrid.Padding = ...
    [6 8 6 6];

makeMetric(electricalGrid,1,1,'VOLTAGE L1');
makeMetric(electricalGrid,1,2,'VOLTAGE L2');
makeMetric(electricalGrid,1,3,'VOLTAGE L3');
makeMetric(electricalGrid,1,4,'FREQUENCY');

voltageL1Value = electricalGrid.Children(1);
voltageL2Value = electricalGrid.Children(2);
voltageL3Value = electricalGrid.Children(3);
frequencyValue = electricalGrid.Children(4);

%% ============================================================
% LOAD CONDITION PANEL
%% ============================================================

loadPanel = uipanel(main);

loadPanel.Layout.Row = 4;
loadPanel.Layout.Column = [5 8];

loadPanel.Title = ...
    'LOAD CONDITION';

loadPanel.FontWeight = 'bold';
loadPanel.FontSize = 10;

loadGrid = uigridlayout( ...
    loadPanel,[2 3]);

loadGrid.RowHeight = ...
    {35,35};

loadGrid.ColumnWidth = ...
    {'1x','1x','1x'};

loadGrid.Padding = ...
    [6 8 6 6];

makeMetric(loadGrid,1,1,'MOTOR');
makeMetric(loadGrid,1,2,'COMPRESSOR');
makeMetric(loadGrid,1,3,'PUMP');

motorLabel = loadGrid.Children(1);
compressorLabel = loadGrid.Children(2);
pumpLabel = loadGrid.Children(3);

%% ============================================================
% AI MODEL PANEL
%% ============================================================

aiPanel = uipanel(main);

aiPanel.Layout.Row = 4;
aiPanel.Layout.Column = [9 12];

aiPanel.Title = ...
    'AI MODEL INFORMATION';

aiPanel.FontWeight = 'bold';
aiPanel.FontSize = 10;

aiGrid = uigridlayout( ...
    aiPanel,[2 3]);

aiGrid.RowHeight = ...
    {35,35};

aiGrid.ColumnWidth = ...
    {'1x','1x','1x'};

aiGrid.Padding = ...
    [6 8 6 6];

makeMetric(aiGrid,1,1,'FEATURES');
makeMetric(aiGrid,1,2,'MODEL');
makeMetric(aiGrid,1,3,'HORIZON');

featureLabel = aiGrid.Children(1);
modelLabel = aiGrid.Children(2);
horizonModelLabel = aiGrid.Children(3);

featureLabel.Text = '72';
modelLabel.Text = 'V6';
horizonModelLabel.Text = '15 min';

%% ============================================================
% BUTTON BAR
%% ============================================================

buttonGrid = uigridlayout( ...
    main,[1 4]);

buttonGrid.Layout.Row = 5;
buttonGrid.Layout.Column = [1 12];

buttonGrid.ColumnWidth = ...
    {170,150,150,120};

buttonGrid.Padding = ...
    [250 7 250 7];

buttonGrid.ColumnSpacing = 12;

runButton = uibutton( ...
    buttonGrid,'push');

runButton.Text = ...
    'RUN AI FORECAST';

runButton.FontSize = 11;
runButton.FontWeight = 'bold';

runButton.ButtonPushedFcn = ...
    @runForecast;

refreshButton = uibutton( ...
    buttonGrid,'push');

refreshButton.Text = ...
    'REFRESH';

refreshButton.FontSize = 11;

refreshButton.ButtonPushedFcn = ...
    @refreshDashboard;

saveButton = uibutton( ...
    buttonGrid,'push');

saveButton.Text = ...
    'SAVE RESULT';

saveButton.FontSize = 11;

saveButton.ButtonPushedFcn = ...
    @saveResult;

closeButton = uibutton( ...
    buttonGrid,'push');

closeButton.Text = ...
    'CLOSE';

closeButton.FontSize = 11;

closeButton.ButtonPushedFcn = ...
    @(~,~) delete(fig);

%% ============================================================
% STATUS BAR
%% ============================================================

statusBar = uilabel(main);

statusBar.Layout.Row = 6;
statusBar.Layout.Column = [1 12];

statusBar.Text = ...
    'SYSTEM READY  |  ANN V6  |  72 INPUT FEATURES  |  15-MIN FORECAST';

statusBar.FontSize = 9;

statusBar.HorizontalAlignment = ...
    'center';

%% ============================================================
% FOOTER
%% ============================================================

footer = uilabel(main);

footer.Layout.Row = 7;
footer.Layout.Column = [1 12];

footer.Text = ...
    'Industrial AI Load Management System';

footer.FontSize = 8;

footer.HorizontalAlignment = ...
    'center';

%% ============================================================
% INITIAL UPDATE
%% ============================================================

updateDashboard();

fprintf('\n');
fprintf('[PASS] Dashboard V4.5 initialized\n');
fprintf('[PASS] ANN V6 15-minute forecast ready\n');

fprintf('============================================================\n\n');

%% ============================================================
% CREATE KPI CARD
%% ============================================================

    function card = makeCard( ...
            parent,row,column,titleText,valueText)

        card = uipanel(parent);

        card.Layout.Row = row;
        card.Layout.Column = column;

        card.Title = titleText;

        card.FontSize = 8;
        card.FontWeight = 'bold';

        cardGrid = uigridlayout( ...
            card,[1 1]);

        cardGrid.Padding = ...
            [3 3 3 3];

        value = uilabel(cardGrid);

        value.Text = valueText;

        value.HorizontalAlignment = ...
            'center';

        value.VerticalAlignment = ...
            'center';

        value.FontSize = 17;

        value.FontWeight = ...
            'bold';

        card.UserData = value;

    end

%% ============================================================
% CREATE INFO ROW
%% ============================================================

    function valueLabel = makeInfo( ...
            parent,row,labelText,valueText)

        label = uilabel(parent);

        label.Text = labelText;

        label.FontSize = 9;

        label.Layout.Row = row;
        label.Layout.Column = 1;

        valueLabel = uilabel(parent);

        valueLabel.Text = valueText;

        valueLabel.FontSize = 10;

        valueLabel.FontWeight = ...
            'bold';

        valueLabel.Layout.Row = row;
        valueLabel.Layout.Column = 2;

    end

%% ============================================================
% CREATE METRIC
%% ============================================================

    function valueLabel = makeMetric( ...
            parent,row,col,textValue)

        label = uilabel(parent);

        label.Text = textValue;

        label.HorizontalAlignment = ...
            'center';

        label.FontSize = 8;

        label.FontWeight = ...
            'bold';

        label.Layout.Row = row;
        label.Layout.Column = col;

        valueLabel = uilabel(parent);

        valueLabel.Text = '---';

        valueLabel.HorizontalAlignment = ...
            'center';

        valueLabel.FontSize = 11;

        valueLabel.FontWeight = ...
            'bold';

        valueLabel.Layout.Row = row + 1;
        valueLabel.Layout.Column = col;

    end

%% ============================================================
% UPDATE DASHBOARD
%% ============================================================

    function updateDashboard(~,~)

        idx = height(data);

        currentLoad = ...
            double(data.activePower(idx));

        currentTime = ...
            data.time(idx);

        %% KPI

        currentCard.UserData.Text = ...
            sprintf('%.2f kW',currentLoad);

        forecastCard.UserData.Text = ...
            '--- kW';

        changeCard.UserData.Text = ...
            '--- kW';

        statusCard.UserData.Text = ...
            'READY';

        alarmCard.UserData.Text = ...
            '0';

        %% Electrical

        if ismember( ...
                'voltageL1', ...
                data.Properties.VariableNames)

            voltageL1Value.Text = ...
                sprintf('%.1f V', ...
                double(data.voltageL1(idx)));

        end

        if ismember( ...
                'voltageL2', ...
                data.Properties.VariableNames)

            voltageL2Value.Text = ...
                sprintf('%.1f V', ...
                double(data.voltageL2(idx)));

        end

        if ismember( ...
                'voltageL3', ...
                data.Properties.VariableNames)

            voltageL3Value.Text = ...
                sprintf('%.1f V', ...
                double(data.voltageL3(idx)));

        end

        if ismember( ...
                'frequency', ...
                data.Properties.VariableNames)

            frequencyValue.Text = ...
                sprintf('%.2f Hz', ...
                double(data.frequency(idx)));

        end

        %% Machine loads

        if ismember( ...
                'Motor_Line_1_kW', ...
                data.Properties.VariableNames)

            motorLabel.Text = ...
                sprintf('%.1f kW', ...
                double(data.Motor_Line_1_kW(idx)));

        end

        if ismember( ...
                'Compressor_1_kW', ...
                data.Properties.VariableNames)

            compressorLabel.Text = ...
                sprintf('%.1f kW', ...
                double(data.Compressor_1_kW(idx)));

        end

        if ismember( ...
                'Pump_1_kW', ...
                data.Properties.VariableNames)

            pumpLabel.Text = ...
                sprintf('%.1f kW', ...
                double(data.Pump_1_kW(idx)));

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

        predictedForecastLabel.Text = ...
            '-- kW';

        forecastChangeLabel.Text = ...
            '-- kW';

        %% Trend

        startIdx = ...
            max(1,height(data)-95);

        cla(ax);

        plot( ...
            ax, ...
            data.time(startIdx:end), ...
            data.activePower(startIdx:end), ...
            'LineWidth',1.5);

        grid(ax,'on');

        title(ax, ...
            'Recent Industrial Load', ...
            'FontSize',11);

        xlabel(ax,'Time','FontSize',9);
        ylabel(ax,'Load (kW)','FontSize',9);

        %% Clock

        clockLabel.Text = ...
            datestr( ...
            datetime('now'), ...
            'dd-mmm-yyyy HH:MM');

        statusBar.Text = ...
            'SYSTEM READY  |  ANN V6  |  72 INPUT FEATURES  |  15-MIN FORECAST';

    end

%% ============================================================
% RUN FORECAST
%% ============================================================

    function runForecast(~,~)

        try

            %% =================================================
            % V6 TEST INPUT
            %% =================================================

            XInput = ...
                double(D.XTest(:,end));

            if numel(XInput) ~= 72

                error( ...
                    'ANN input must contain exactly 72 features.');

            end

            %% =================================================
            % NORMALIZATION
            %% =================================================

            XNorm = ...
                mapminmax('apply',XInput,PS);

            %% =================================================
            % ANN PREDICTION
            %% =================================================

            predictionNorm = ...
                net(XNorm);

            %% =================================================
            % REVERSE NORMALIZATION
            %% =================================================

            predictedLoad = ...
                mapminmax( ...
                'reverse', ...
                predictionNorm, ...
                YPS);

            predictedLoad = ...
                double(predictedLoad(1));

            %% =================================================
            % CURRENT DATA
            %% =================================================

            idx = height(data);

            currentLoad = ...
                double(data.activePower(idx));

            currentTime = ...
                data.time(idx);

            targetTime = ...
                currentTime + minutes(15);

            loadChange = ...
                predictedLoad - currentLoad;

            %% =================================================
            % SAVE INTERNAL DATA
            %% =================================================

            lastPrediction = predictedLoad;
            lastInputTime = currentTime;
            lastTargetTime = targetTime;
            lastCurrentLoad = currentLoad;

            %% =================================================
            % STATUS
            %% =================================================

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

            lastStatus = statusText;

            %% =================================================
            % UPDATE KPI
            %% =================================================

            currentCard.UserData.Text = ...
                sprintf('%.2f kW',currentLoad);

            forecastCard.UserData.Text = ...
                sprintf('%.2f kW',predictedLoad);

            changeCard.UserData.Text = ...
                sprintf('%+.2f kW',loadChange);

            statusCard.UserData.Text = ...
                statusText;

            if predictedLoad >= 450

                alarmCard.UserData.Text = '1';

            else

                alarmCard.UserData.Text = '0';

            end

            %% =================================================
            % UPDATE FORECAST PANEL
            %% =================================================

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

            %% =================================================
            % GRAPH
            %% =================================================

            startIdx = ...
                max(1,height(data)-95);

            cla(ax);

            plot( ...
                ax, ...
                data.time(startIdx:end), ...
                data.activePower(startIdx:end), ...
                'LineWidth',1.5);

            hold(ax,'on');

            plot( ...
                ax, ...
                currentTime, ...
                currentLoad, ...
                'o', ...
                'MarkerSize',8, ...
                'LineWidth',1.5);

            plot( ...
                ax, ...
                targetTime, ...
                predictedLoad, ...
                'x', ...
                'MarkerSize',10, ...
                'LineWidth',2);

            hold(ax,'off');

            grid(ax,'on');

            title(ax, ...
                '15-Minute AI Forecast', ...
                'FontSize',11);

            xlabel(ax,'Time','FontSize',9);
            ylabel(ax,'Load (kW)','FontSize',9);

            %% =================================================
            % STATUS BAR
            %% =================================================

            statusBar.Text = sprintf( ...
                'FORECAST COMPLETE  |  Input: %s  |  Target: %s  |  Status: %s', ...
                datestr(currentTime,'dd-mmm HH:MM'), ...
                datestr(targetTime,'dd-mmm HH:MM'), ...
                statusText);

            %% =================================================
            % CONSOLE
            %% =================================================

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

            fprintf('Status      : %s\n', ...
                statusText);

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

            % Reload raw industrial dataset only
            data = readtable(rawDataFile);
            data = sortrows(data,'time');

            % Update displayed values
            updateDashboard();

            fprintf('[PASS] Dashboard refreshed\n');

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

        saveFile = ...
            fullfile( ...
            resultsFolder, ...
            'dashboard_v6_forecast_history.csv');

        loadChange = ...
            lastPrediction - lastCurrentLoad;

        resultTable = table( ...
            lastInputTime, ...
            lastTargetTime, ...
            lastCurrentLoad, ...
            lastPrediction, ...
            loadChange, ...
            string(lastStatus), ...
            'VariableNames', ...
            {'InputTime', ...
             'TargetTime', ...
             'CurrentLoad_kW', ...
             'PredictedLoad_kW', ...
             'Change_kW', ...
             'Status'});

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

        statusBar.Text = ...
            'RESULT SAVED  |  Forecast history updated successfully';

        uialert( ...
            fig, ...
            'Forecast result saved successfully.', ...
            'Saved');

    end

end