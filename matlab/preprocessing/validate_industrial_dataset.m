%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% Dataset Validation Module

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' INDUSTRIAL DATASET VALIDATION\n');
fprintf('=============================================\n');

%% Locate project folders

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

dataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'simulated', ...
    'industrial_electrical_dataset.csv');

%% Check whether dataset exists

if ~isfile(dataFile)

    error(['Dataset not found: ', dataFile]);

end

fprintf('\nDataset found successfully.\n');

%% Load dataset

data = readtable(dataFile);

fprintf('\nDataset loaded successfully.\n');

%% Basic dataset information

fprintf('\n---------------------------------------------\n');
fprintf(' BASIC INFORMATION\n');
fprintf('---------------------------------------------\n');

fprintf('Number of records  : %d\n', height(data));
fprintf('Number of features : %d\n', width(data));

%% Display variable names

fprintf('\n---------------------------------------------\n');
fprintf(' DATASET VARIABLES\n');
fprintf('---------------------------------------------\n');

disp(data.Properties.VariableNames');

%% Check missing values

fprintf('\n---------------------------------------------\n');
fprintf(' MISSING VALUE CHECK\n');
fprintf('---------------------------------------------\n');

missingValues = sum(ismissing(data));

missingTable = table( ...
    string(data.Properties.VariableNames'), ...
    missingValues', ...
    'VariableNames', {'Variable','MissingValues'});

disp(missingTable);

totalMissing = sum(missingValues);

fprintf('Total missing values: %d\n', totalMissing);

%% Check duplicate records

fprintf('\n---------------------------------------------\n');
fprintf(' DUPLICATE RECORD CHECK\n');
fprintf('---------------------------------------------\n');

[~, uniqueIndex] = unique(data,'rows','stable');
duplicateRows = height(data) - length(uniqueIndex);

fprintf('Duplicate records: %d\n', duplicateRows);

%% Numerical statistics

fprintf('\n---------------------------------------------\n');
fprintf(' NUMERICAL DATA STATISTICS\n');
fprintf('---------------------------------------------\n');

numericData = data(:, ...
    vartype('numeric'));

summary(numericData);

%% Check abnormal values

fprintf('\n---------------------------------------------\n');
fprintf(' RANGE CHECK\n');
fprintf('---------------------------------------------\n');

% Voltage

fprintf('\nVoltage L1 range: %.2f - %.2f V\n', ...
    min(data.voltageL1), ...
    max(data.voltageL1));

fprintf('Voltage L2 range: %.2f - %.2f V\n', ...
    min(data.voltageL2), ...
    max(data.voltageL2));

fprintf('Voltage L3 range: %.2f - %.2f V\n', ...
    min(data.voltageL3), ...
    max(data.voltageL3));

% Active power

fprintf('\nActive power range: %.2f - %.2f kW\n', ...
    min(data.activePower), ...
    max(data.activePower));

% Power factor

fprintf('Power factor range: %.3f - %.3f\n', ...
    min(data.powerFactor), ...
    max(data.powerFactor));

% Frequency

fprintf('Frequency range: %.2f - %.2f Hz\n', ...
    min(data.frequency), ...
    max(data.frequency));

%% Anomaly information

fprintf('\n---------------------------------------------\n');
fprintf(' ANOMALY INFORMATION\n');
fprintf('---------------------------------------------\n');

numberOfAnomalies = sum(data.anomalyFlag);

anomalyPercentage = ...
    numberOfAnomalies / height(data) * 100;

fprintf('Normal records   : %d\n', ...
    height(data) - numberOfAnomalies);

fprintf('Anomalous records: %d\n', ...
    numberOfAnomalies);

fprintf('Anomaly percentage: %.2f %%\n', ...
    anomalyPercentage);

%% Machine distribution

fprintf('\n---------------------------------------------\n');
fprintf(' MACHINE DISTRIBUTION\n');
fprintf('---------------------------------------------\n');

machineCounts = groupcounts(data.machineName);

disp(machineCounts);

%% Machine status distribution

fprintf('\n---------------------------------------------\n');
fprintf(' MACHINE STATUS\n');
fprintf('---------------------------------------------\n');

statusCounts = groupcounts(data.machineStatus);

disp(statusCounts);

%% Load visualization

figure;

plot(data.time, data.activePower);

grid on;

xlabel('Time');
ylabel('Active Power (kW)');

title('Industrial Active Power');

%% Power factor visualization

figure;

plot(data.time, data.powerFactor);

grid on;

xlabel('Time');
ylabel('Power Factor');

title('Industrial Power Factor');

%% Temperature visualization

figure;

plot(data.time, data.temperature);

grid on;

xlabel('Time');
ylabel('Temperature (°C)');

title('Industrial Temperature');

%% Correlation matrix

numericMatrix = table2array(numericData);

figure;

corrMatrix = corr(numericMatrix, ...
    'Rows','complete');

imagesc(corrMatrix);

colorbar;

title('Electrical Parameter Correlation Matrix');

%% Final validation result

fprintf('\n=============================================\n');

if totalMissing == 0 && duplicateRows == 0

    fprintf(' DATASET VALIDATION PASSED\n');

else

    fprintf(' DATASET REQUIRES CLEANING\n');

end

fprintf('=============================================\n');