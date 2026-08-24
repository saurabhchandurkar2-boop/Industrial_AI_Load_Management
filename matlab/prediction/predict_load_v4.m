%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% FINAL ANN V4 LOAD PREDICTION
% Uses the exact 47-feature structure from ANN V4 preprocessing

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' INDUSTRIAL AI LOAD PREDICTION SYSTEM\n');
fprintf(' FINAL ANN V4 MODEL\n');
fprintf('=============================================\n');

%% Project paths

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

modelFile = fullfile( ...
    projectRoot, ...
    'models', ...
    'industrial_load_ann_v4.mat');

datasetFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'simulated', ...
    'industrial_electrical_dataset_v2.csv');

%% Check files

if ~isfile(modelFile)
    error('ANN V4 model was not found.');
end

if ~isfile(datasetFile)
    error('Industrial Dataset V2 was not found.');
end

%% Load model

load(modelFile);

fprintf('\nFinal ANN V4 model loaded successfully.\n');

fprintf('\n=============================================\n');
fprintf(' FINAL MODEL INFORMATION\n');
fprintf('=============================================\n');

fprintf('Model          : ANN V4\n');
fprintf('Architecture   : Transition-aware neural network\n');
fprintf('Input features : 47\n');
fprintf('Target         : Future Plant Load (kW)\n');

%% Load historical dataset

data = readtable(datasetFile);

data = sortrows(data,'time');

fprintf('\nHistorical dataset loaded.\n');
fprintf('Records available: %d\n',height(data));

%% Enter prediction time

fprintf('\n=============================================\n');
fprintf(' ENTER PREDICTION TIME\n');
fprintf('=============================================\n');

timeString = input( ...
    'Prediction time (yyyy-MM-dd HH:mm): ','s');

predictionTime = datetime( ...
    timeString, ...
    'InputFormat','yyyy-MM-dd HH:mm');

%% Enter operating conditions

fprintf('\n=============================================\n');
fprintf(' ENTER OPERATING CONDITIONS\n');
fprintf('=============================================\n');

Temperature = input('Temperature (°C): ');

ProductionLoad = input('Production Load (%%): ');

Motor1 = input('Motor Line 1 Load (kW): ');

Motor2 = input('Motor Line 2 Load (kW): ');

Compressor = input('Compressor Load (kW): ');

Pump = input('Pump Load (kW): ');

HVAC = input('HVAC Load (kW): ');

Lighting = input('Lighting Load (kW): ');

PowerFactor = input('Power Factor: ');

%% Automatically obtain electrical operating values
% These values are taken from the historical dataset
% at the selected prediction time.

dataIndex = find( ...
    data.time == predictionTime, ...
    1, ...
    'first');

if isempty(dataIndex)

    % If exact timestamp is unavailable,
    % use the most recent record before prediction time.

    dataIndex = find( ...
        data.time < predictionTime, ...
        1, ...
        'last');

end

if isempty(dataIndex)

    error('No historical electrical data is available for this prediction time.');

end

Frequency = data.frequency(dataIndex);

VoltageL1 = data.voltageL1(dataIndex);

VoltageL2 = data.voltageL2(dataIndex);

VoltageL3 = data.voltageL3(dataIndex);

CurrentL1 = data.currentL1(dataIndex);

CurrentL2 = data.currentL2(dataIndex);

CurrentL3 = data.currentL3(dataIndex);

ActiveMachineCount = data.activeMachineCount(dataIndex);

fprintf('\nElectrical operating values obtained automatically.\n');

fprintf('Frequency       : %.2f Hz\n',Frequency);

fprintf('Voltage L1      : %.2f V\n',VoltageL1);

fprintf('Voltage L2      : %.2f V\n',VoltageL2);

fprintf('Voltage L3      : %.2f V\n',VoltageL3);

fprintf('Current L1      : %.2f A\n',CurrentL1);

fprintf('Current L2      : %.2f A\n',CurrentL2);

fprintf('Current L3      : %.2f A\n',CurrentL3);

fprintf('Active Machines : %d\n',ActiveMachineCount);
%% Current plant load

fprintf('\n=============================================\n');
fprintf(' LOAD HISTORY\n');
fprintf('=============================================\n');

PreviousPlantLoad = input( ...
    'Previous Plant Load (kW): ');

CurrentPlantLoad = input( ...
    'Current Plant Load (kW): ');

%% Find historical reference point

previousIndex = find( ...
    data.time < predictionTime, ...
    1, ...
    'last');

if isempty(previousIndex)
    error('Not enough historical data before the prediction time.');
end

%% Historical load values

if previousIndex < 16

    error(['At least 16 historical records are required ' ...
           'before the prediction time.']);

end

HistoricalLoads = data.activePower;

Load_Lag_1 = HistoricalLoads(previousIndex);

Load_Lag_2 = HistoricalLoads(previousIndex-1);

Load_Lag_3 = HistoricalLoads(previousIndex-2);

Load_Lag_4 = HistoricalLoads(previousIndex-3);

Load_Lag_8 = HistoricalLoads(previousIndex-7);

Load_Lag_16 = HistoricalLoads(previousIndex-15);

%% Load ramp features

LoadRamp_15min = ...
    Load_Lag_1 - Load_Lag_2;

LoadRamp_30min = ...
    Load_Lag_1 - Load_Lag_3;

LoadRamp_1hour = ...
    Load_Lag_1 - Load_Lag_4;

%% Recent load statistics
%
% Same concept as V4 preprocessing:
% current load + previous three 15-minute values

RecentLoads = [ ...
    CurrentPlantLoad; ...
    Load_Lag_1; ...
    Load_Lag_2; ...
    Load_Lag_3];

RecentLoadMean_1hour = mean(RecentLoads);

RecentLoadMax_1hour = max(RecentLoads);

RecentLoadMin_1hour = min(RecentLoads);

%% Previous machine values

PreviousMotor1 = ...
    data.Motor_Line_1_kW(previousIndex);

PreviousMotor2 = ...
    data.Motor_Line_2_kW(previousIndex);

PreviousCompressor = ...
    data.Compressor_1_kW(previousIndex);

PreviousPump = ...
    data.Pump_1_kW(previousIndex);

PreviousHVAC = ...
    data.HVAC_System_kW(previousIndex);

PreviousProduction = ...
    data.productionLoad(previousIndex);

%% Machine load changes

Motor1Change = ...
    Motor1 - PreviousMotor1;

Motor2Change = ...
    Motor2 - PreviousMotor2;

CompressorChange = ...
    Compressor - PreviousCompressor;

PumpChange = ...
    Pump - PreviousPump;

HVACChange = ...
    HVAC - PreviousHVAC;

%% Production change

ProductionChange = ...
    ProductionLoad - PreviousProduction;

%% Time features

hourOfDay = ...
    hour(predictionTime) + ...
    minute(predictionTime)/60;

dayOfWeek = weekday(predictionTime);

%% Cyclic time encoding

HourSin = ...
    sin(2*pi*hourOfDay/24);

HourCos = ...
    cos(2*pi*hourOfDay/24);

DaySin = ...
    sin(2*pi*(dayOfWeek-1)/7);

DayCos = ...
    cos(2*pi*(dayOfWeek-1)/7);

%% Schedule features

IsWeekend = double( ...
    dayOfWeek == 1 || ...
    dayOfWeek == 7);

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

%% Shift transition

previousTime = predictionTime - minutes(15);

previousHour = ...
    hour(previousTime) + ...
    minute(previousTime)/60;

previousDay = weekday(previousTime);

PreviousIsWeekend = double( ...
    previousDay == 1 || ...
    previousDay == 7);

PreviousIsWorkingHour = double( ...
    previousHour >= 8 && ...
    previousHour < 18 && ...
    PreviousIsWeekend == 0);

ShiftTransition = double( ...
    IsWorkingHour ~= PreviousIsWorkingHour);

%% Minutes since working-hour start

if IsWorkingHour == 1

    MinutesSinceWorkStart = ...
        (hourOfDay - 8)*60;

else

    MinutesSinceWorkStart = 0;

end

%% Minutes to working-hour start

if IsWorkingHour == 0 && ...
        IsWeekend == 0 && ...
        hourOfDay < 8

    MinutesToWorkStart = ...
        (8-hourOfDay)*60;

else

    MinutesToWorkStart = 0;

end

%% Build EXACT V4 feature vector
%
% IMPORTANT:
% This order is identical to prepare_ann_data_v4.m

XInput = [ ...
    Temperature, ...
    ProductionLoad, ...
    Motor1, ...
    Motor2, ...
    Compressor, ...
    Pump, ...
    HVAC, ...
    Lighting, ...
    PowerFactor, ...
    Frequency, ...
    VoltageL1, ...
    VoltageL2, ...
    VoltageL3, ...
    CurrentL1, ...
    CurrentL2, ...
    CurrentL3, ...
    ActiveMachineCount, ...
    Load_Lag_1, ...
    Load_Lag_2, ...
    Load_Lag_3, ...
    Load_Lag_4, ...
    Load_Lag_8, ...
    Load_Lag_16, ...
    LoadRamp_15min, ...
    LoadRamp_30min, ...
    LoadRamp_1hour, ...
    RecentLoadMean_1hour, ...
    RecentLoadMax_1hour, ...
    RecentLoadMin_1hour, ...
    Motor1Change, ...
    Motor2Change, ...
    CompressorChange, ...
    PumpChange, ...
    HVACChange, ...
    ProductionChange, ...
    HourSin, ...
    HourCos, ...
    DaySin, ...
    DayCos, ...
    IsWeekend, ...
    IsWorkingHour, ...
    IsShift1, ...
    IsShift2, ...
    IsNight, ...
    ShiftTransition, ...
    MinutesSinceWorkStart, ...
    MinutesToWorkStart];

%% Verify feature count

fprintf('\n=============================================\n');
fprintf(' FEATURE VALIDATION\n');
fprintf('=============================================\n');

fprintf('Generated features: %d\n',length(XInput));

if length(XInput) ~= 47

    error( ...
        'Feature count mismatch. Expected 47 features.');

end

fprintf('Feature count validation: PASSED\n');

%% Convert to ANN format

XInputANN = XInput';

%% Normalize using V4 training parameters

XInputNorm = ...
    mapminmax('apply',XInputANN,PS);

%% ANN prediction

PredictionNorm = ...
    net(XInputNorm);

%% Reverse normalization

PredictedLoad = ...
    mapminmax('reverse', ...
    PredictionNorm,YPS);

PredictedLoad = PredictedLoad(1);

%% Display prediction

fprintf('\n=============================================\n');
fprintf(' ANN V4 LOAD PREDICTION\n');
fprintf('=============================================\n');

fprintf('\nPrediction time:\n');

fprintf('%s\n', ...
    datestr(predictionTime,'yyyy-mm-dd HH:MM'));

fprintf('\nCurrent Plant Load : %.2f kW\n', ...
    CurrentPlantLoad);

fprintf('Predicted Future Load: %.2f kW\n', ...
    PredictedLoad);

fprintf('Expected load change: %.2f kW\n', ...
    PredictedLoad - CurrentPlantLoad);

fprintf('\n=============================================\n');
fprintf(' PREDICTION COMPLETE\n');
fprintf('=============================================\n');