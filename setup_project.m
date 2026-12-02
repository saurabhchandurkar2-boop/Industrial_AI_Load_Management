function setup_project(varargin)
%SETUP_PROJECT  One-command reproducible setup for a fresh clone.
%
%   setup_project              % create folders, generate data, build V6
%                              % dataset, train V6 (skips steps already done)
%   setup_project('Force',true)  % redo every step
%   setup_project('Train',false) % stop after dataset preparation
%
%   Creates the folders the other scripts expect (data/, models/,
%   configuration/), so run_complete_project no longer fails on a fresh
%   download. Run from anywhere; paths come from this file's location.

p = inputParser;
addParameter(p,'Force',false);
addParameter(p,'Train',true);
parse(p,varargin{:});
force = p.Results.Force;
doTrain = p.Results.Train;

root = rootFolder();
for d = {'data/simulated','data/processed','models','configuration','results'}
    f = fullfile(root,d{1});
    if ~isfolder(f), mkdir(f); end
end
addpath(genpath(fullfile(root,'matlab')));
addpath(fullfile(root,'tests'));

% generate_industrial_dataset_v2 is a SCRIPT that calls `clear`. It is run
% inside runScript() so that `clear` only wipes that helper's workspace,
% not the variables of this function.
if force || ~isfile(csvFile())
    fprintf('[1/3] Generating simulated dataset...\n');
    runScript('generate_industrial_dataset_v2');
else
    fprintf('[1/3] Dataset exists - skipped\n');
end

if force || ~isfile(datasetFile())
    fprintf('[2/3] Preparing ANN V6 dataset...\n');
    prepare_ann_data_v6_forecast;
else
    fprintf('[2/3] V6 dataset exists - skipped\n');
end

if doTrain
    if force || ~isfile(modelFile())
        fprintf('[3/3] Training ANN V6...\n');
        train_ann_v6_forecast;
    else
        fprintf('[3/3] V6 model exists - skipped\n');
    end
end
fprintf('\nSetup complete. Next: benchmark_walkforward, industrial_ai_dashboard_pro, or run_complete_project\n');
end

function runScript(name)
eval(name);
end

function r = rootFolder(), r = fileparts(mfilename('fullpath')); end
function f = csvFile()
f = fullfile(rootFolder(),'data','simulated','industrial_electrical_dataset_v2.csv');
end
function f = datasetFile()
f = fullfile(rootFolder(),'data','processed','ann_dataset_v6_forecast.mat');
end
function f = modelFile()
f = fullfile(rootFolder(),'models','industrial_load_ann_v6_forecast.mat');
end
