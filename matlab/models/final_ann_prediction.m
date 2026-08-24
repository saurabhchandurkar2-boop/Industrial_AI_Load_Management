%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% FINAL ANN V4 LOAD PREDICTION
% Selected final model: ANN V4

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

%% Check model
if ~isfile(modelFile)
    error('Final ANN V4 model was not found.');
end

%% Load model
load(modelFile);

fprintf('\nFinal ANN V4 model loaded successfully.\n');

%% Display model information
fprintf('\n=============================================\n');
fprintf(' FINAL MODEL INFORMATION\n');
fprintf('=============================================\n');

fprintf('Model       : ANN V4\n');
fprintf('Architecture: Transition-aware neural network\n');
fprintf('Input features: 47\n');
fprintf('Target      : Future Plant Load (kW)\n');

%% Get user inputs
fprintf('\n=============================================\n');
fprintf(' ENTER OPERATING CONDITIONS\n');
fprintf('=============================================\n');

temperature = input('Temperature (°C): ');
productionLoad = input('Production Load (%): ');

motorLine1 = input('Motor Line 1 Load (kW): ');
motorLine2 = input('Motor Line 2 Load (kW): ');

compressor = input('Compressor Load (kW): ');
pump = input('Pump Load (kW): ');
hvac = input('HVAC Load (kW): ');
lighting = input('Lighting Load (kW): ');

powerFactor = input('Power Factor: ');

voltageL1 = input('Voltage L1 (V): ');
voltageL2 = input('Voltage L2 (V): ');
voltageL3 = input('Voltage L3 (V): ');

activeMachines = input('Active Machines: ');

%% Previous load information
fprintf('\n=============================================\n');
fprintf(' LOAD HISTORY\n');
fprintf('=============================================\n');

previousLoad = input('Previous Plant Load (kW): ');
currentLoad = input('Current Plant Load (kW): ');

loadChange = currentLoad - previousLoad;

%% Anomaly information
fprintf('\n=============================================\n');
fprintf(' ANOMALY INFORMATION\n');
fprintf('=============================================\n');

anomalyFlag = input('Anomaly Flag (0 = Normal, 1 = Anomaly): ');

%% Create base feature vector
%
% NOTE:
% The final ANN V4 model expects the same 47-feature
% structure used during V4 preprocessing.
%
% The feature vector below represents the main operating
% variables and derived transition information.

baseFeatures = [ ...
    temperature, ...
    productionLoad, ...
    motorLine1, ...
    motorLine2, ...
    compressor, ...
    pump, ...
    hvac, ...
    lighting, ...
    powerFactor, ...
    voltageL1, ...
    voltageL2, ...
    voltageL3, ...
    activeMachines, ...
    previousLoad, ...
    currentLoad, ...
    loadChange, ...
    anomalyFlag];

%% Check feature count
fprintf('\nInput variables collected: %d\n', ...
    length(baseFeatures));

%% IMPORTANT
% The trained V4 model uses 47 features.
% This script requires the preprocessing feature order
% to match the V4 dataset.

if length(baseFeatures) ~= 47

    fprintf('\n=============================================\n');
    fprintf(' FEATURE CONFIGURATION NOTICE\n');
    fprintf('=============================================\n');

    fprintf(['The ANN V4 model requires exactly 47 input ', ...
        'features.\n']);

    fprintf(['The manually entered operating conditions ', ...
        'currently provide %d base features.\n'], ...
        length(baseFeatures));

    fprintf('\nPrediction cannot safely continue using an incomplete feature vector.\n');

    fprintf('\n=============================================\n');
    fprintf(' NEXT ACTION REQUIRED\n');
    fprintf('=============================================\n');

    fprintf(['We need to connect this prediction script to ', ...
        'the exact V4 preprocessing feature structure.\n']);

    fprintf(['This prevents incorrect predictions caused by ', ...
        'feature-order mismatch.\n']);

    return;
end

%% Normalize input
XInput = baseFeatures';

XInputNorm = mapminmax( ...
    'apply', ...
    XInput, ...
    PS);

%% ANN prediction
predictionNorm = net(XInputNorm);

%% Convert prediction back to kW
predictedLoad = mapminmax( ...
    'reverse', ...
    predictionNorm, ...
    YPS);

predictedLoad = predictedLoad(1);

%% Display prediction
fprintf('\n=============================================\n');
fprintf(' PREDICTION RESULT\n');
fprintf('=============================================\n');

fprintf('\nCurrent Plant Load : %.2f kW\n',currentLoad);

fprintf('Predicted Future Load : %.2f kW\n', ...
    predictedLoad);

%% Calculate load change
predictedChange = predictedLoad - currentLoad;

fprintf('Expected Load Change : %.2f kW\n', ...
    predictedChange);

%% Load condition
if predictedLoad >= 494.47

    loadCondition = 'HIGH LOAD';

elseif predictedLoad >= 350

    loadCondition = 'MEDIUM-HIGH LOAD';

elseif predictedLoad >= 200

    loadCondition = 'NORMAL LOAD';

else

    loadCondition = 'LOW LOAD';

end

fprintf('\nLoad Condition: %s\n',loadCondition);

%% Anomaly warning
if anomalyFlag == 1

    fprintf('\nWARNING: ANOMALY FLAG ACTIVE\n');
    fprintf('Prediction should be reviewed by plant personnel.\n');

else

    fprintf('\nOperating condition: NORMAL\n');

end

%% Final output
fprintf('\n=============================================\n');
fprintf(' FINAL ANN V4 PREDICTION COMPLETE\n');
fprintf('=============================================\n');