%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% Dataset V2 Validation

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' INDUSTRIAL DATASET V2 VALIDATION\n');
fprintf('=============================================\n');

%% Project paths

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

dataFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'simulated', ...
    'industrial_electrical_dataset_v2.csv');

%% Check file

if ~isfile(dataFile)
    error('Dataset V2 CSV file was not found.');
end

fprintf('\nDataset found:\n%s\n', dataFile);

%% Load dataset

data = readtable(dataFile);

fprintf('\nDataset loaded successfully.\n');

%% Basic information

fprintf('\nRecords   : %d\n', height(data));
fprintf('Variables : %d\n', width(data));

%% Check missing values

missingValues = sum(ismissing(data), 'all');

fprintf('\nMissing values: %d\n', missingValues);

%% Check duplicate timestamps

if ismember('time', data.Properties.VariableNames)

    [~, duplicatedRows] = unique(data.time);

    duplicateCount = height(data) - length(duplicatedRows);

    fprintf('Duplicate timestamps: %d\n', duplicateCount);

else

    error('Time column was not found.');
end

%% Check required columns

requiredColumns = {
    'time'
    'temperature'
    'productionLoad'
    'Motor_Line_1_kW'
    'Motor_Line_2_kW'
    'Compressor_1_kW'
    'Pump_1_kW'
    'HVAC_System_kW'
    'Lighting_System_kW'
    'activePower'
    'reactivePower'
    'apparentPower'
    'powerFactor'
    'frequency'
    'energyInterval_kWh'
    'cumulativeEnergy_kWh'
    'voltageL1'
    'voltageL2'
    'voltageL3'
    'currentL1'
    'currentL2'
    'currentL3'
    'voltageImbalance'
    'currentImbalance'
    'THD_V'
    'THD_I'
    'activeMachineCount'
    'anomalyFlag'
    };

missingColumns = setdiff( ...
    requiredColumns, ...
    data.Properties.VariableNames);

if isempty(missingColumns)

    fprintf('Required columns: PASSED\n');

else

    fprintf('Required columns: FAILED\n');

    disp(missingColumns);

end

%% Check numerical data for NaN and Inf

numericData = data(:, ...
    vartype('numeric'));

numericArray = table2array(numericData);

nanCount = sum(isnan(numericArray), 'all');

infCount = sum(isinf(numericArray), 'all');

fprintf('\nNaN values: %d\n', nanCount);

fprintf('Inf values: %d\n', infCount);

%% Check load values

if ismember('activePower', data.Properties.VariableNames)

    minLoad = min(data.activePower);
    maxLoad = max(data.activePower);
    avgLoad = mean(data.activePower);

    fprintf('\nPlant Load Check:\n');

    fprintf('Minimum load: %.2f kW\n', minLoad);
    fprintf('Maximum load: %.2f kW\n', maxLoad);
    fprintf('Average load : %.2f kW\n', avgLoad);

    if minLoad >= 0 && maxLoad > minLoad

        fprintf('Plant load range: PASSED\n');

    else

        fprintf('Plant load range: FAILED\n');

    end

end

%% Check power factor

if ismember('powerFactor', data.Properties.VariableNames)

    pfMin = min(data.powerFactor);
    pfMax = max(data.powerFactor);

    fprintf('\nPower Factor:\n');

    fprintf('Minimum PF: %.3f\n', pfMin);
    fprintf('Maximum PF: %.3f\n', pfMax);

    if pfMin >= 0.75 && pfMax <= 0.99

        fprintf('Power factor range: PASSED\n');

    else

        fprintf('Power factor range: FAILED\n');

    end

end

%% Check anomaly records

if ismember('anomalyFlag', data.Properties.VariableNames)

    anomalyCount = sum(data.anomalyFlag == 1);

    anomalyPercentage = ...
        anomalyCount / height(data) * 100;

    fprintf('\nAnomaly records: %d\n', anomalyCount);

    fprintf('Anomaly percentage: %.2f %%\n', ...
        anomalyPercentage);

end

%% Check time interval

if height(data) > 1

    timeDifference = diff(data.time);

    expectedInterval = minutes(15);

    incorrectIntervals = ...
        sum(timeDifference ~= expectedInterval);

    fprintf('\nIncorrect time intervals: %d\n', ...
        incorrectIntervals);

    if incorrectIntervals == 0

        fprintf('15-minute sampling interval: PASSED\n');

    else

        fprintf('15-minute sampling interval: FAILED\n');

    end

end

%% Final validation

validationPassed = ...
    missingValues == 0 && ...
    duplicateCount == 0 && ...
    nanCount == 0 && ...
    infCount == 0 && ...
    isempty(missingColumns) && ...
    minLoad >= 0 && ...
    pfMin >= 0.75 && ...
    pfMax <= 0.99 && ...
    incorrectIntervals == 0;

fprintf('\n=============================================\n');

if validationPassed

    fprintf(' DATASET V2 VALIDATION PASSED\n');

else

    fprintf(' DATASET V2 VALIDATION FAILED\n');

end

fprintf('=============================================\n');