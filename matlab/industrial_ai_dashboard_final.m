
function industrial_ai_dashboard_final
%% ============================================================
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% FINAL COMPACT PROFESSIONAL DASHBOARD
% ANN V6 | 72 FEATURES | 15-MINUTE FORECAST
% AI ENERGY RECOMMENDATION + DECISION SUPPORT
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('     INDUSTRIAL AI LOAD MANAGEMENT SYSTEM - FINAL\n');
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
% LOAD ANN V6 MODEL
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
    error('Forecast dataset not found:\n%s',datasetFile);
end

D = load(datasetFile);

if ~isfield(D,'XTest') || ~isfield(D,'YTest')
    error('XTest and YTest are required.');
end

if size(D.XTest,1) ~= 72
    error('Forecast dataset must contain exactly 72 features.');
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
% CHECK RECOMMENDATION ENGINE
%% ============================================================

if exist('ai_energy_recommendation','file') ~= 2

    warning(['ai_energy_recommendation.m was not found on the MATLAB path. ' ...
             'Recommendation panel will show unavailable status.']);

    recommendationEngineAvailable = false;

else

    recommendationEngineAvailable = true;

    fprintf('[PASS] AI energy recommendation engine connected\n');

end

%% ============================================================
% VARIABLES
%% ============================================================

lastPrediction = NaN;
lastInputTime = NaT;
lastTargetTime = NaT;
lastCurrentLoad = NaN;

lastStatus = 'READY';
lastPriority = 'LOW';
lastRecommendation = 'Awaiting AI forecast.';

%% ============================================================
% COMPACT WINDOW
%% ============================================================

fig = uifigure( ...
    'Name','Industrial AI Load Management System - Final', ...
    'Position',[180 90 900 600], ...
    'Color',[0.95 0.96 0.97], ...
    'Resize','on');

%% ============================================================
% MAIN GRID
%% ============================================================

mainGrid = uigridlayout(fig,[7 12]);

mainGrid.RowHeight = { ...
    56, ...      % Header
    72, ...      % KPI
    '1x', ...    % Trend + Forecast
    94, ...      % Monitoring
    74, ...      % Recommendation
    48, ...      % Buttons
    22};         % Footer

mainGrid.ColumnWidth = repmat({'1x'},1,12);

mainGrid.Padding = [10 8 10 6];

mainGrid.RowSpacing = 6;
mainGrid.ColumnSpacing = 6;

%% ============================================================
% HEADER
%% ============================================================

header = uipanel(mainGrid);

header.Layout.Row = 1;
header.Layout.Column = [1 12];

header.BorderType = 'none';
header.BackgroundColor = [0.95 0.96 0.97];

headerGrid = uigridlayout(header,[2 3]);

headerGrid.RowHeight = {30,20};
headerGrid.ColumnWidth = {'1x',130,180};

headerGrid.Padding = [4 1 4 1];

titleLabel = uilabel(headerGrid);

titleLabel.Text = ...
    'INDUSTRIAL AI LOAD MANAGEMENT SYSTEM';

titleLabel.FontSize = 15;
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

modelStatus.FontSize = 10;
modelStatus.FontWeight = 'bold';
modelStatus.HorizontalAlignment = 'center';

modelStatus.Layout.Row = [1 2];
modelStatus.Layout.Column = 2;

clockLabel = uilabel(headerGrid);

clockLabel.Text = datestr( ...
    datetime('now'), ...
    'dd-mmm-yyyy HH:MM');

clockLabel.FontSize = 9;
clockLabel.HorizontalAlignment = 'right';

clockLabel.Layout.Row = [1 2];
clockLabel.Layout.Column = 3;

%% ============================================================
% KPI CARDS
%% ============================================================

currentValue = makeKPI( ...
    mainGrid,1,2, ...
    'CURRENT LOAD', ...
    '--- kW');

forecastValue = makeKPI( ...
    mainGrid,3,4, ...
    'AI FORECAST +15 MIN', ...
    '--- kW');

changeValue = makeKPI( ...
    mainGrid,5,6, ...
    'EXPECTED CHANGE', ...
    '--- kW');

statusValue = makeKPI( ...
    mainGrid,7,8, ...
    'SYSTEM STATUS', ...
    'READY');

alarmValue = makeKPI( ...
    mainGrid,9,10, ...
    'ALARMS', ...
    '0');

accuracyValue = makeKPI( ...
    mainGrid,11,12, ...
    'MODEL R²', ...
    '0.9962');

%% ============================================================
% TREND PANEL
%% ============================================================

trendPanel = uipanel(mainGrid);

trendPanel.Title = 'LOAD TREND';
trendPanel.FontWeight = 'bold';
trendPanel.FontSize = 9;

trendPanel.Layout.Row = 3;
trendPanel.Layout.Column = [1 8];

trendGrid = uigridlayout(trendPanel,[1 1]);

trendGrid.Padding = [4 4 4 4];

ax = uiaxes(trendGrid);

ax.FontSize = 8;

ax.XGrid = 'on';
ax.YGrid = 'on';

xlabel(ax,'Time');
ylabel(ax,'Load (kW)');

title(ax,'Industrial Load — Recent Data');

%% ============================================================
% FORECAST INFORMATION PANEL
%% ============================================================

forecastPanel = uipanel(mainGrid);

forecastPanel.Title = '15-MINUTE FORECAST';
forecastPanel.FontWeight = 'bold';
forecastPanel.FontSize = 9;

forecastPanel.Layout.Row = 3;
forecastPanel.Layout.Column = [9 12];

forecastGrid = uigridlayout(forecastPanel,[6 2]);

forecastGrid.RowHeight = ...
    {24,24,24,24,24,24};

forecastGrid.ColumnWidth = ...
    {82,'1x'};

forecastGrid.Padding = [6 5 6 5];

inputTimeLabel = addInfo( ...
    forecastGrid,1,'Input Time','--');

targetTimeLabel = addInfo( ...
    forecastGrid,2,'Target Time','--');

currentForecastLabel = addInfo( ...
    forecastGrid,3,'Current','-- kW');

predictedForecastLabel = addInfo( ...
    forecastGrid,4,'Predicted','-- kW');

forecastChangeLabel = addInfo( ...
    forecastGrid,5,'Change','-- kW');

horizonLabel = addInfo( ...
    forecastGrid,6,'Horizon','15 min');

%% ============================================================
% ELECTRICAL MONITOR
%% ============================================================

electricalPanel = uipanel(mainGrid);

electricalPanel.Title = 'ELECTRICAL MONITOR';
electricalPanel.FontWeight = 'bold';
electricalPanel.FontSize = 9;

electricalPanel.Layout.Row = 4;
electricalPanel.Layout.Column = [1 4];

electricalGrid = uigridlayout( ...
    electricalPanel,[2 4]);

electricalGrid.RowHeight = {25,25};

electricalGrid.ColumnWidth = ...
    {'1x','1x','1x','1x'};

voltageL1Value = addMetric( ...
    electricalGrid,1,1,'L1');

voltageL2Value = addMetric( ...
    electricalGrid,1,2,'L2');

voltageL3Value = addMetric( ...
    electricalGrid,1,3,'L3');

frequencyValue = addMetric( ...
    electricalGrid,1,4,'Hz');

%% ============================================================
% LOAD CONDITION
%% ============================================================

loadPanel = uipanel(mainGrid);

loadPanel.Title = 'LOAD CONDITION';
loadPanel.FontWeight = 'bold';
loadPanel.FontSize = 9;

loadPanel.Layout.Row = 4;
loadPanel.Layout.Column = [5 8];

loadGrid = uigridlayout(loadPanel,[2 3]);

loadGrid.RowHeight = {25,25};

loadGrid.ColumnWidth = ...
    {'1x','1x','1x'};

motorLabel = addMetric( ...
    loadGrid,1,1,'Motor');

compressorLabel = addMetric( ...
    loadGrid,1,2,'Compressor');

pumpLabel = addMetric( ...
    loadGrid,1,3,'Pump');

%% ============================================================
% AI MODEL
%% ============================================================

aiPanel = uipanel(mainGrid);

aiPanel.Title = 'AI MODEL';
aiPanel.FontWeight = 'bold';
aiPanel.FontSize = 9;

aiPanel.Layout.Row = 4;
aiPanel.Layout.Column = [9 12];

aiGrid = uigridlayout(aiPanel,[2 3]);

aiGrid.RowHeight = {25,25};

aiGrid.ColumnWidth = ...
    {'1x','1x','1x'};

featureLabel = addMetric( ...
    aiGrid,1,1,'Features');

modelLabel = addMetric( ...
    aiGrid,1,2,'Model');

forecastLabel = addMetric( ...
    aiGrid,1,3,'Horizon');

featureLabel.Text = '72';
modelLabel.Text = 'V6';
forecastLabel.Text = '15 min';

%% ============================================================
% AI ENERGY RECOMMENDATION PANEL
%% ============================================================

recommendationPanel = uipanel(mainGrid);

recommendationPanel.Title = ...
    'AI ENERGY RECOMMENDATION';

recommendationPanel.FontWeight = 'bold';
recommendationPanel.FontSize = 9;

recommendationPanel.Layout.Row = 5;
recommendationPanel.Layout.Column = [1 12];

recommendationGrid = uigridlayout( ...
    recommendationPanel,[2 4]);

recommendationGrid.RowHeight = {25,32};

recommendationGrid.ColumnWidth = ...
    {80,85,'1x',100};

recommendationGrid.Padding = [7 4 7 4];

%% Status

recStatusTitle = uilabel(recommendationGrid);

recStatusTitle.Text = 'STATUS';

recStatusTitle.FontSize = 8;
recStatusTitle.FontWeight = 'bold';
recStatusTitle.HorizontalAlignment = 'center';

recStatusTitle.Layout.Row = 1;
recStatusTitle.Layout.Column = 1;

recStatusValue = uilabel(recommendationGrid);

recStatusValue.Text = 'READY';

recStatusValue.FontSize = 10;
recStatusValue.FontWeight = 'bold';
recStatusValue.HorizontalAlignment = 'center';

recStatusValue.Layout.Row = 2;
recStatusValue.Layout.Column = 1;

%% Priority

recPriorityTitle = uilabel(recommendationGrid);

recPriorityTitle.Text = 'PRIORITY';

recPriorityTitle.FontSize = 8;
recPriorityTitle.FontWeight = 'bold';
recPriorityTitle.HorizontalAlignment = 'center';

recPriorityTitle.Layout.Row = 1;
recPriorityTitle.Layout.Column = 2;

recPriorityValue = uilabel(recommendationGrid);

recPriorityValue.Text = 'LOW';

recPriorityValue.FontSize = 10;
recPriorityValue.FontWeight = 'bold';
recPriorityValue.HorizontalAlignment = 'center';

recPriorityValue.Layout.Row = 2;
recPriorityValue.Layout.Column = 2;

%% Recommendation

recRecommendationTitle = uilabel(recommendationGrid);

recRecommendationTitle.Text = 'RECOMMENDATION';

recRecommendationTitle.FontSize = 8;
recRecommendationTitle.FontWeight = 'bold';

recRecommendationTitle.Layout.Row = 1;
recRecommendationTitle.Layout.Column = 3;

recRecommendationValue = uilabel(recommendationGrid);

recRecommendationValue.Text = ...
    'Awaiting AI forecast.';

recRecommendationValue.FontSize = 9;

recRecommendationValue.VerticalAlignment = 'center';

recRecommendationValue.Layout.Row = 2;
recRecommendationValue.Layout.Column = 3;

%% Action

recActionTitle = uilabel(recommendationGrid);

recActionTitle.Text = 'DECISION';

recActionTitle.FontSize = 8;
recActionTitle.FontWeight = 'bold';
recActionTitle.HorizontalAlignment = 'center';

recActionTitle.Layout.Row = 1;
recActionTitle.Layout.Column = 4;

recActionValue = uilabel(recommendationGrid);

recActionValue.Text = 'WAIT';

recActionValue.FontSize = 9;
recActionValue.FontWeight = 'bold';
recActionValue.HorizontalAlignment = 'center';

recActionValue.Layout.Row = 2;
recActionValue.Layout.Column = 4;

%% ============================================================
% BUTTON BAR
%% ============================================================

buttonGrid = uigridlayout(mainGrid,[1 4]);

buttonGrid.Layout.Row = 6;
buttonGrid.Layout.Column = [1 12];

buttonGrid.ColumnWidth = ...
    {'1x','1x','1x','1x'};

buttonGrid.Padding = [80 5 80 5];

buttonGrid.ColumnSpacing = 10;

runButton = uibutton( ...
    buttonGrid,'push');

runButton.Text = 'RUN FORECAST';

runButton.FontSize = 10;
runButton.FontWeight = 'bold';

runButton.ButtonPushedFcn = @runForecast;

refreshButton = uibutton( ...
    buttonGrid,'push');

refreshButton.Text = 'REFRESH';

refreshButton.FontSize = 10;

refreshButton.ButtonPushedFcn = @refreshDashboard;

saveButton = uibutton( ...
    buttonGrid,'push');

saveButton.Text = 'SAVE RESULT';

saveButton.FontSize = 10;

saveButton.ButtonPushedFcn = @saveResult;

closeButton = uibutton( ...
    buttonGrid,'push');

closeButton.Text = 'CLOSE';

closeButton.FontSize = 10;

closeButton.ButtonPushedFcn = ...
    @(~,~) delete(fig);

%% ============================================================
% FOOTER
%% ============================================================

footer = uilabel(mainGrid);

footer.Text = ...
    'ANN V6  •  72 Features  •  15-Minute Forecast  •  AI Decision Support';

footer.HorizontalAlignment = 'center';

footer.FontSize = 8;

footer.Layout.Row = 7;
footer.Layout.Column = [1 12];

%% ============================================================
% INITIAL DISPLAY
%% ============================================================

updateDashboard();

fprintf('\n');
fprintf('[PASS] Final compact dashboard initialized\n');
fprintf('[PASS] ANN V6 15-minute forecast ready\n');

if recommendationEngineAvailable
    fprintf('[PASS] AI energy recommendation engine connected\n');
end

fprintf('============================================================\n\n');

%% ============================================================
% KPI CREATOR
%% ============================================================

    function valueLabel = makeKPI( ...
            parent,colStart,colEnd,titleText,valueText)

        panel = uipanel(parent);

        panel.Layout.Row = 2;
        panel.Layout.Column = [colStart colEnd];

        panel.Title = titleText;
        panel.FontWeight = 'bold';
        panel.FontSize = 8;

        grid = uigridlayout(panel,[1 1]);

        grid.Padding = [3 3 3 3];

        valueLabel = uilabel(grid);

        valueLabel.Text = valueText;

        valueLabel.HorizontalAlignment = 'center';
        valueLabel.VerticalAlignment = 'center';

        valueLabel.FontSize = 14;
        valueLabel.FontWeight = 'bold';

    end

%% ============================================================
% INFORMATION CREATOR
%% ============================================================

    function valueLabel = addInfo( ...
            parent,row,labelText,valueText)

        label = uilabel(parent);

        label.Text = labelText;

        label.FontSize = 8;

        label.Layout.Row = row;
        label.Layout.Column = 1;

        valueLabel = uilabel(parent);

        valueLabel.Text = valueText;

        valueLabel.FontSize = 9;
        valueLabel.FontWeight = 'bold';

        valueLabel.Layout.Row = row;
        valueLabel.Layout.Column = 2;

    end

%% ============================================================
% METRIC CREATOR
%% ============================================================

    function valueLabel = addMetric( ...
            parent,row,col,labelText)

        label = uilabel(parent);

        label.Text = labelText;

        label.HorizontalAlignment = 'center';

        label.FontSize = 8;

        label.Layout.Row = 1;
        label.Layout.Column = col;

        valueLabel = uilabel(parent);

        valueLabel.Text = '---';

        valueLabel.HorizontalAlignment = 'center';

        valueLabel.FontSize = 10;
        valueLabel.FontWeight = 'bold';

        valueLabel.Layout.Row = 2;
        valueLabel.Layout.Column = col;

    end

%% ============================================================
% UPDATE DASHBOARD
%% ============================================================

    function updateDashboard(~,~)

        idx = height(data);

        currentLoad = ...
            double(data.activePower(idx));

        currentTime = data.time(idx);

        %% Current load

        currentValue.Text = ...
            sprintf('%.2f kW',currentLoad);

        %% Electrical values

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
            datestr( ...
            currentTime, ...
            'dd-mmm-yyyy HH:MM');

        targetTimeLabel.Text = ...
            datestr( ...
            currentTime + minutes(15), ...
            'dd-mmm-yyyy HH:MM');

        currentForecastLabel.Text = ...
            sprintf('%.2f kW',currentLoad);

        predictedForecastLabel.Text = '-- kW';
        forecastChangeLabel.Text = '-- kW';

        %% Trend

        startIdx = max( ...
            1, ...
            height(data)-95);

        cla(ax);

        plot( ...
            ax, ...
            data.time(startIdx:end), ...
            data.activePower(startIdx:end), ...
            'LineWidth',1.4);

        grid(ax,'on');

        title(ax,'Industrial Load — Recent Data');

        xlabel(ax,'Time');
        ylabel(ax,'Load (kW)');

        %% Initial recommendation state

        recStatusValue.Text = 'READY';
        recPriorityValue.Text = 'LOW';

        recRecommendationValue.Text = ...
            'Run the AI forecast to generate an energy recommendation.';

        recActionValue.Text = 'WAIT';

        statusValue.Text = 'READY';
        alarmValue.Text = '0';

        clockLabel.Text = ...
            datestr( ...
            datetime('now'), ...
            'dd-mmm-yyyy HH:MM');

    end

%% ============================================================
% RUN FORECAST
%% ============================================================

    function runForecast(~,~)

        try

            %% =================================================
            % FINAL V6 TEST SAMPLE
            %% =================================================

            XInput = D.XTest(:,end);

            %% =================================================
            % NORMALIZATION
            %% =================================================

            XNorm = ...
                mapminmax( ...
                'apply', ...
                XInput, ...
                PS);

            %% =================================================
            % ANN PREDICTION
            %% =================================================

            predictionNorm = net(XNorm);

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

            currentTime = data.time(idx);

            targetTime = ...
                currentTime + minutes(15);

            loadChange = ...
                predictedLoad-currentLoad;

            %% =================================================
            % AI ENERGY RECOMMENDATION
            %% =================================================

            if recommendationEngineAvailable

                [statusText, ...
                 recommendationText, ...
                 priorityText] = ...
                    ai_energy_recommendation( ...
                    currentLoad, ...
                    predictedLoad);

            else

                %% Fallback logic

                if predictedLoad >= 500

                    statusText = 'CRITICAL';
                    priorityText = 'HIGH';

                    recommendationText = ...
                        'Immediately reduce non-essential loads and inspect high-load equipment.';

                elseif predictedLoad >= 450

                    statusText = 'WARNING';
                    priorityText = 'MEDIUM';

                    recommendationText = ...
                        'Monitor major loads and consider shifting non-critical operations.';

                else

                    statusText = 'NORMAL';
                    priorityText = 'LOW';

                    recommendationText = ...
                        'Load condition is stable. Continue normal industrial operation.';

                end

            end

            %% =================================================
            % DECISION ACTION
            %% =================================================

            switch upper(string(priorityText))

                case "HIGH"

                    decisionText = 'ACT NOW';

                case "MEDIUM"

                    decisionText = 'MONITOR';

                otherwise

                    decisionText = 'NORMAL';

            end

            %% =================================================
            % STORE RESULT
            %% =================================================

            lastPrediction = predictedLoad;
            lastInputTime = currentTime;
            lastTargetTime = targetTime;
            lastCurrentLoad = currentLoad;

            lastStatus = char(statusText);
            lastPriority = char(priorityText);
            lastRecommendation = char(recommendationText);

            %% =================================================
            % KPI UPDATE
            %% =================================================

            currentValue.Text = ...
                sprintf('%.2f kW',currentLoad);

            forecastValue.Text = ...
                sprintf('%.2f kW',predictedLoad);

            changeValue.Text = ...
                sprintf('%+.2f kW',loadChange);

            statusValue.Text = ...
                char(statusText);

            %% =================================================
            % ALARM
            %% =================================================

            if strcmpi(char(statusText),'CRITICAL') || ...
               strcmpi(char(statusText),'WARNING')

                alarmValue.Text = '1';

            else

                alarmValue.Text = '0';

            end

            %% =================================================
            % FORECAST PANEL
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
            % RECOMMENDATION PANEL
            %% =================================================

            recStatusValue.Text = ...
                char(statusText);

            recPriorityValue.Text = ...
                char(priorityText);

            recRecommendationValue.Text = ...
                char(recommendationText);

            recActionValue.Text = ...
                char(decisionText);

            %% =================================================
            % TREND
            %% =================================================

            startIdx = max( ...
                1, ...
                height(data)-95);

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
                'MarkerSize',6, ...
                'LineWidth',1.5);

            plot( ...
                ax, ...
                targetTime, ...
                predictedLoad, ...
                'x', ...
                'MarkerSize',8, ...
                'LineWidth',2);

            hold(ax,'off');

            grid(ax,'on');

            title(ax,'15-Minute AI Forecast');

            xlabel(ax,'Time');
            ylabel(ax,'Load (kW)');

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
                char(statusText));

            fprintf('Priority    : %s\n', ...
                char(priorityText));

            fprintf('\n');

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
                'Run the AI forecast before saving.', ...
                'No Forecast');

            return;

        end

        saveFile = fullfile( ...
            resultsFolder, ...
            'dashboard_final_forecast_history.csv');

        loadChange = ...
            lastPrediction-lastCurrentLoad;

        resultTable = table( ...
            lastInputTime, ...
            lastTargetTime, ...
            lastCurrentLoad, ...
            lastPrediction, ...
            loadChange, ...
            string(lastStatus), ...
            string(lastPriority), ...
            string(lastRecommendation), ...
            'VariableNames', ...
            {'InputTime', ...
             'TargetTime', ...
             'CurrentLoad_kW', ...
             'PredictedLoad_kW', ...
             'Change_kW', ...
             'Status', ...
             'Priority', ...
             'Recommendation'});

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
            'Forecast and AI recommendation saved successfully.', ...
            'Saved');

    end

end
