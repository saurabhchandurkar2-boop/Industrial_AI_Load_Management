%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% Industrial Dataset Preprocessing Module

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' INDUSTRIAL DATA PREPROCESSING\n');
fprintf('=============================================\n');

%% Project paths

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

inputFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'simulated', ...
    'industrial_electrical_dataset.csv');

processedFolder = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed');

if ~exist(processedFolder,'dir')
    mkdir(processedFolder);
end

%% Load dataset

if ~isfile(inputFile)
    error('Industrial dataset not found.');
end

data = readtable(inputFile);

fprintf('\nDataset loaded: %d records, %d variables.\n', ...
    height(data), width(data));

%% Sort by timestamp

data = sortrows(data,'time');

%% Remove duplicate timestamps

[~,uniqueIndex] = unique(data.time,'stable');

data = data(uniqueIndex,:);

fprintf('Duplicate timestamps removed.\n');

%% Handle missing numeric values

numericVariables = data.Properties.VariableNames( ...
    vartype('numeric'));

for i = 1:length(numericVariables)

    variableName = numericVariables{i};

    column = data.(variableName);

    if any(ismissing(column))

        column = fillmissing(column,'linear');

        data.(variableName) = column;

    end

end

fprintf('Missing numeric values handled.\n');

%% Handle missing text values

textVariables = data.Properties.VariableNames( ...
    vartype('string'));

for i = 1:length(textVariables)

    variableName = textVariables{i};

    column = data.(variableName);

    if any(ismissing(column))

        column = fillmissing(column,'previous');

        data.(variableName) = column;

    end

end

fprintf('Missing text values handled.\n');

%% Create time-based features

data.Year = year(data.time);

data.Month = month(data.time);

data.Day = day(data.time);

data.Hour = hour(data.time);

data.Minute = minute(data.time);

data.DayOfYear = day(data.time,'dayofyear');

data.WeekOfYear = week(data.time);

data.IsWeekend = ...
    isweekend(data.time);

data.IsWorkingHour = ...
    (data.Hour >= 8 & data.Hour < 18) ...
    & ~data.IsWeekend;

%% Cyclic time features

data.HourSin = sin(2*pi*data.Hour/24);

data.HourCos = cos(2*pi*data.Hour/24);

data.DaySin = sin(2*pi*data.DayOfYear/365);

data.DayCos = cos(2*pi*data.DayOfYear/365);

%% Historical load features

% Previous 15-minute load
data.Load_Lag_1 = [NaN; data.activePower(1:end-1)];

% Previous 30-minute load
data.Load_Lag_2 = [NaN; NaN; data.activePower(1:end-2)];

% Previous 1-hour load
data.Load_Lag_4 = ...
    [NaN(4,1); data.activePower(1:end-4)];

% Previous 2-hour load
data.Load_Lag_8 = ...
    [NaN(8,1); data.activePower(1:end-8)];

%% Rolling load features

data.Load_MovingAverage_1H = ...
    movmean(data.activePower,[3 0],'omitnan');

data.Load_MovingAverage_4H = ...
    movmean(data.activePower,[15 0],'omitnan');

%% Future prediction target

% Predict electrical load 1 hour ahead
predictionSteps = 4;

data.FutureLoad_1H = ...
    [data.activePower(1+predictionSteps:end); ...
     NaN(predictionSteps,1)];

%% Remove rows created by lag/target operations

requiredVariables = { ...
    'Load_Lag_1', ...
    'Load_Lag_2', ...
    'Load_Lag_4', ...
    'Load_Lag_8', ...
    'FutureLoad_1H'};

validRows = true(height(data),1);

for i = 1:length(requiredVariables)

    validRows = validRows & ...
        ~isnan(data.(requiredVariables{i}));

end

data = data(validRows,:);

%% Check final dataset

fprintf('\nFinal processed dataset:\n');

fprintf('Records  : %d\n',height(data));

fprintf('Variables: %d\n',width(data));

%% Save processed dataset

outputFile = fullfile( ...
    processedFolder, ...
    'industrial_processed_dataset.csv');

writetable(data,outputFile);

fprintf('\nProcessed dataset saved to:\n');

fprintf('%s\n',outputFile);

%% Display important features

fprintf('\n=============================================\n');
fprintf(' IMPORTANT AI FEATURES\n');
fprintf('=============================================\n');

fprintf('Active Power\n');
fprintf('Voltage L1/L2/L3\n');
fprintf('Current L1/L2/L3\n');
fprintf('Reactive Power\n');
fprintf('Apparent Power\n');
fprintf('Power Factor\n');
fprintf('Frequency\n');
fprintf('Temperature\n');
fprintf('Production Load\n');
fprintf('Machine Status\n');
fprintf('Historical Load\n');
fprintf('Time Features\n');
fprintf('Future Load Target\n');

%% Plot original vs future load

figure;

plot(data.time,data.activePower);

grid on;

xlabel('Time');

ylabel('Active Power (kW)');

title('Processed Industrial Electrical Load');

%% Final message

fprintf('\n=============================================\n');
fprintf(' PREPROCESSING COMPLETED SUCCESSFULLY\n');
fprintf('=============================================\n');