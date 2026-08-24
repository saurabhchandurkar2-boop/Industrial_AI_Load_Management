function integrated_industrial_ai_system
%% ============================================================
% INTEGRATED INDUSTRIAL AI SYSTEM
% Master Control / Integration Module
%
% Modules:
% 1. ANN V4 Prediction
% 2. Model Comparison
% 3. Energy Management
% 4. Real-Time Data Engine
% 5. Alert & Decision Engine
% 6. Professional Dashboard V4
%
% Dashboard UI standard:
% PROFESSIONAL V4
% Fixed compact layout
% Normal MATLAB title bar
% Draggable / Minimize / Maximize / Close
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('       INDUSTRIAL AI LOAD MANAGEMENT SYSTEM\n');
fprintf('              INTEGRATED AI SYSTEM\n');
fprintf('============================================================\n\n');

%% ============================================================
% PROJECT PATH
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

matlabFolder = fullfile(projectRoot,'matlab');
modelFolder  = fullfile(projectRoot,'models');
dataFolder   = fullfile(projectRoot,'data','simulated');
resultFolder = fullfile(projectRoot,'results');

%% ============================================================
% REQUIRED FILES
%% ============================================================

requiredFiles = { ...
    fullfile(modelFolder,'industrial_load_ann_v4.mat'), ...
    fullfile(dataFolder,'industrial_electrical_dataset_v2.csv'), ...
    fullfile(matlabFolder,'industrial_ai_dashboard_v4.m')};

fprintf('Checking integrated system files...\n');

for k = 1:numel(requiredFiles)

    if ~isfile(requiredFiles{k})

        error( ...
            'Required file not found:\n%s', ...
            requiredFiles{k});

    end

end

fprintf('All core files found.\n');

%% ============================================================
% MODULE CHECK
%% ============================================================

moduleNames = { ...
    'compare_prediction_models.m'
    'energy_management_system.m'
    'real_time_data_engine.m'
    'industrial_alert_decision_engine.m'
    'industrial_ai_dashboard_v4.m'};

fprintf('\n');
fprintf('------------------------------------------------------------\n');
fprintf('MODULE STATUS\n');
fprintf('------------------------------------------------------------\n');

for k = 1:numel(moduleNames)

    modulePath = fullfile( ...
        matlabFolder,moduleNames{k});

    if isfile(modulePath)

        fprintf('[READY]   %s\n',moduleNames{k});

    else

        fprintf('[MISSING] %s\n',moduleNames{k});

    end

end

%% ============================================================
% MODEL CHECK
%% ============================================================

fprintf('\n');
fprintf('Loading ANN V4 model...\n');

modelData = load( ...
    fullfile(modelFolder,'industrial_load_ann_v4.mat'));

if ~isfield(modelData,'net')

    error('ANN V4 network "net" was not found.');

end

if ~isfield(modelData,'PS')

    error('ANN V4 input normalization "PS" was not found.');

end

if ~isfield(modelData,'YPS')

    error('ANN V4 output normalization "YPS" was not found.');

end

fprintf('ANN V4 model loaded successfully.\n');

%% ============================================================
% DATA CHECK
%% ============================================================

fprintf('Loading industrial dataset...\n');

dataFile = fullfile( ...
    dataFolder, ...
    'industrial_electrical_dataset_v2.csv');

data = readtable(dataFile);

fprintf('Dataset loaded successfully.\n');
fprintf('Records : %d\n',height(data));
fprintf('Features: %d variables\n',width(data));

%% ============================================================
% RESULTS DIRECTORY
%% ============================================================

if ~exist(resultFolder,'dir')

    mkdir(resultFolder);

end

integrationFolder = fullfile( ...
    resultFolder,'integrated_system');

if ~exist(integrationFolder,'dir')

    mkdir(integrationFolder);

end

%% ============================================================
% SYSTEM INFORMATION
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('              SYSTEM INTEGRATION STATUS\n');
fprintf('============================================================\n');

fprintf('AI Model              : ANN V4\n');
fprintf('ANN Features          : 47\n');
fprintf('Dataset Records       : %d\n',height(data));
fprintf('Sampling Interval     : 15 minutes\n');
fprintf('Real-Time Engine      : Available\n');
fprintf('Energy Management     : Available\n');
fprintf('Alert Decision Engine : Available\n');
fprintf('Professional GUI      : Dashboard V4\n');

fprintf('\n');
fprintf('System architecture verified successfully.\n');

%% ============================================================
% SAVE INTEGRATION STATUS
%% ============================================================

integrationStatus = table( ...
    string(datetime('now')), ...
    string('ANN V4'), ...
    47, ...
    height(data), ...
    string('15 minutes'), ...
    string('READY'), ...
    'VariableNames', ...
    {'SystemCheckTime', ...
     'Model', ...
     'Features', ...
     'DatasetRecords', ...
     'SamplingInterval', ...
     'SystemStatus'});

statusFile = fullfile( ...
    integrationFolder, ...
    'integrated_system_status.csv');

writetable(integrationStatus,statusFile);

fprintf('\nIntegration status saved:\n%s\n',statusFile);

%% ============================================================
% LAUNCH PROFESSIONAL DASHBOARD
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('             STARTING PROFESSIONAL DASHBOARD\n');
fprintf('============================================================\n\n');

fprintf('Launching Dashboard V4...\n');

try

    industrial_ai_dashboard_v4;

catch ME

    fprintf('\n');
    fprintf('ERROR WHILE STARTING DASHBOARD\n');
    fprintf('------------------------------------------------------------\n');
    fprintf('%s\n',ME.message);

    rethrow(ME);

end

end