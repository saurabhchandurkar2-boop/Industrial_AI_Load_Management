function verify_ann_v4_model
%% ============================================================
% ANN V4 MODEL VERIFICATION
% Industrial AI Load Management System
%
% Purpose:
% Verify the saved ANN V4 model against the ORIGINAL
% ann_dataset_v4.mat used during training.
%
% This module DOES NOT modify the ANN model.
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('             ANN V4 MODEL VERIFICATION\n');
fprintf('============================================================\n\n');

%% ============================================================
% PROJECT PATHS
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

modelFile = fullfile( ...
    projectRoot, ...
    'models', ...
    'industrial_load_ann_v4.mat');

datasetFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v4.mat');

resultFolder = fullfile( ...
    projectRoot, ...
    'results', ...
    'ann_v4_verification');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

%% ============================================================
% CHECK FILES
%% ============================================================

fprintf('Checking ANN V4 model...\n');

if ~isfile(modelFile)

    error('ANN V4 model not found:\n%s',modelFile);

end

fprintf('[PASS] ANN V4 model found\n');

fprintf('Checking original ANN V4 dataset...\n');

if ~isfile(datasetFile)

    error(['Original ann_dataset_v4.mat not found:\n%s\n\n' ...
        'Check that the file is inside data/processed/.'], ...
        datasetFile);

end

fprintf('[PASS] Original ANN V4 dataset found\n\n');

%% ============================================================
% LOAD MODEL
%% ============================================================

fprintf('Loading ANN V4 model...\n');

modelData = load(modelFile);

if ~isfield(modelData,'net')
    error('Model does not contain variable "net".');
end

if ~isfield(modelData,'PS')
    error('Model does not contain variable "PS".');
end

if ~isfield(modelData,'YPS')
    error('Model does not contain variable "YPS".');
end

net = modelData.net;
PS = modelData.PS;
YPS = modelData.YPS;

fprintf('[PASS] net found\n');
fprintf('[PASS] PS found\n');
fprintf('[PASS] YPS found\n');

%% ============================================================
% ANN INPUT SIZE
%% ============================================================

inputFeatures = size(net.IW{1},2);

fprintf('\nANN input features: %d\n',inputFeatures);

if inputFeatures ~= 47

    error( ...
        'Expected 47 ANN input features but found %d.', ...
        inputFeatures);

end

fprintf('[PASS] ANN uses exactly 47 features\n');

%% ============================================================
% LOAD ORIGINAL DATASET
%% ============================================================

fprintf('\nLoading original ANN V4 dataset...\n');

D = load(datasetFile);

fprintf('[PASS] ann_dataset_v4.mat loaded\n');

%% ============================================================
% DISPLAY VARIABLES
%% ============================================================

fprintf('\nVariables inside ann_dataset_v4.mat:\n');

disp(fieldnames(D));

%% ============================================================
% FIND INPUT / TARGET VARIABLES
%% ============================================================

X = [];
Y = [];

possibleXNames = { ...
    'XTrain', ...
    'X', ...
    'inputs', ...
    'inputData', ...
    'features'};

possibleYNames = { ...
    'YTrain', ...
    'Y', ...
    'targets', ...
    'targetData', ...
    'labels'};

for i = 1:numel(possibleXNames)

    if isfield(D,possibleXNames{i})

        candidate = D.(possibleXNames{i});

        if isnumeric(candidate)

            X = candidate;

            fprintf('\nInput variable detected: %s\n', ...
                possibleXNames{i});

            break;

        end

    end

end

for i = 1:numel(possibleYNames)

    if isfield(D,possibleYNames{i})

        candidate = D.(possibleYNames{i});

        if isnumeric(candidate)

            Y = candidate;

            fprintf('Target variable detected: %s\n', ...
                possibleYNames{i});

            break;

        end

    end

end

%% ============================================================
% SEARCH ALL NUMERIC MATRICES IF NOT FOUND
%% ============================================================

if isempty(X)

    names = fieldnames(D);

    for i = 1:numel(names)

        candidate = D.(names{i});

        if isnumeric(candidate) && ...
                ismatrix(candidate)

            [r,c] = size(candidate);

            if r == 47 || c == 47

                X = candidate;

                fprintf( ...
                    'Input matrix automatically detected: %s\n', ...
                    names{i});

                break;

            end

        end

    end

end

if isempty(Y)

    names = fieldnames(D);

    for i = 1:numel(names)

        candidate = D.(names{i});

        if isnumeric(candidate) && ...
                ismatrix(candidate)

            [r,c] = size(candidate);

            if r == 1 || c == 1

                if numel(candidate) > 1000

                    Y = candidate;

                    fprintf( ...
                        'Target vector automatically detected: %s\n', ...
                        names{i});

                    break;

                end

            end

        end

    end

end

%% ============================================================
% VERIFY INPUT DATA
%% ============================================================

if isempty(X)

    error( ...
        ['Could not automatically identify the original ANN V4 ' ...
         'input matrix.']);

end

if isempty(Y)

    error( ...
        ['Could not automatically identify the original ANN V4 ' ...
         'target vector.']);

end

%% ============================================================
% ORIENT INPUT MATRIX
%% ============================================================

if size(X,1) ~= 47 && size(X,2) == 47

    X = X';

end

if size(X,1) ~= 47

    error( ...
        'Original input matrix does not contain 47 features.');

end

%% ============================================================
% ORIENT TARGET VECTOR
%% ============================================================

Y = Y(:);

%% ============================================================
% DISPLAY ORIGINAL DATASET SIZE
%% ============================================================

numSamples = size(X,2);

fprintf('\n');
fprintf('============================================================\n');
fprintf('             ORIGINAL ANN V4 DATASET\n');
fprintf('============================================================\n');

fprintf('Features : %d\n',size(X,1));
fprintf('Samples  : %d\n',size(X,2));
fprintf('Targets  : %d\n',numel(Y));

if size(X,2) ~= numel(Y)

    error( ...
        ['Input and target sample counts do not match.\n' ...
         'Inputs : %d\nTargets: %d'], ...
        size(X,2),numel(Y));

end

fprintf('[PASS] Input/target dimensions match\n');

%% ============================================================
% DETERMINE DATA ORIENTATION
%% ============================================================

fprintf('\nChecking ANN input orientation...\n');

if size(X,1) == 47

    fprintf('[PASS] Input format = 47 x N\n');

else

    error('Input orientation is invalid.');

end

%% ============================================================
% NORMALIZATION CHECK
%% ============================================================

fprintf('\nChecking normalization...\n');

try

    XNorm = mapminmax('apply',X,PS);

    fprintf('[PASS] PS normalization applied successfully\n');

catch ME

    error( ...
        'ANN normalization failed:\n%s', ...
        ME.message);

end

%% ============================================================
% RUN ORIGINAL DATA THROUGH SAVED ANN
%% ============================================================

fprintf('\nRunning ORIGINAL ANN V4 dataset through saved model...\n');

predictionNorm = net(XNorm);

prediction = ...
    mapminmax('reverse', ...
    predictionNorm, ...
    YPS);

prediction = prediction(:);

fprintf('[PASS] Prediction executed successfully\n');

%% ============================================================
% METRICS
%% ============================================================

errors = prediction-Y;

MAE = mean(abs(errors));

RMSE = sqrt(mean(errors.^2));

validMAPE = abs(Y) > 0.001;

MAPE = mean( ...
    abs(errors(validMAPE)./Y(validMAPE)))*100;

SSres = sum((Y-prediction).^2);

SStot = sum((Y-mean(Y)).^2);

R2 = 1-(SSres/SStot);

%% ============================================================
% DISPLAY RESULTS
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('              ORIGINAL DATASET PERFORMANCE\n');
fprintf('============================================================\n');

fprintf('MAE  : %.4f kW\n',MAE);
fprintf('RMSE : %.4f kW\n',RMSE);
fprintf('MAPE : %.4f %%\n',MAPE);
fprintf('R^2  : %.4f\n',R2);

%% ============================================================
% EXPECTED ANN V4 RESULTS
%% ============================================================

expectedMAE = 7.9;
expectedRMSE = 11.0;
expectedMAPE = 4.4;
expectedR2 = 0.996;

fprintf('\n');
fprintf('Expected ANN V4 approximate performance:\n');

fprintf('MAE  : ~%.1f kW\n',expectedMAE);
fprintf('RMSE : ~%.1f kW\n',expectedRMSE);
fprintf('MAPE : ~%.1f %%\n',expectedMAPE);
fprintf('R^2  : ~%.3f\n',expectedR2);

%% ============================================================
% COMPARISON
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                    VERIFICATION\n');
fprintf('============================================================\n');

maeOK = abs(MAE-expectedMAE) < 2.0;

rmseOK = abs(RMSE-expectedRMSE) < 5.0;

mapeOK = abs(MAPE-expectedMAPE) < 1.5;

r2OK = abs(R2-expectedR2) < 0.02;

fprintf('MAE comparison  : %s\n',passFail(maeOK));

fprintf('RMSE comparison : %s\n',passFail(rmseOK));

fprintf('MAPE comparison : %s\n',passFail(mapeOK));

fprintf('R^2 comparison  : %s\n',passFail(r2OK));

%% ============================================================
% SAVE RESULTS
%% ============================================================

verificationTable = table( ...
    MAE, ...
    RMSE, ...
    MAPE, ...
    R2, ...
    numSamples, ...
    inputFeatures, ...
    'VariableNames', ...
    {'MAE_kW', ...
     'RMSE_kW', ...
     'MAPE_percent', ...
     'R2', ...
     'Samples', ...
     'Features'});

csvFile = fullfile( ...
    resultFolder, ...
    'ann_v4_model_verification.csv');

writetable( ...
    verificationTable, ...
    csvFile);

matFile = fullfile( ...
    resultFolder, ...
    'ann_v4_model_verification.mat');

save( ...
    matFile, ...
    'verificationTable', ...
    'X', ...
    'Y', ...
    'prediction', ...
    'errors', ...
    'MAE', ...
    'RMSE', ...
    'MAPE', ...
    'R2');

%% ============================================================
% ACTUAL VS PREDICTED FIGURE
%% ============================================================

fig = figure( ...
    'Name','ANN V4 Verification', ...
    'NumberTitle','off', ...
    'Color','w', ...
    'Position',[150 100 1000 600]);

plot(Y,'LineWidth',1.2);

hold on;

plot(prediction,'LineWidth',1.2);

grid on;

xlabel('Sample');

ylabel('Load (kW)');

title('ANN V4 Verification - Original Training Dataset');

legend( ...
    'Actual', ...
    'Predicted', ...
    'Location','best');

hold off;

pngFile = fullfile( ...
    resultFolder, ...
    'ann_v4_verification_actual_vs_predicted.png');

saveas(fig,pngFile);

close(fig);

%% ============================================================
% FINAL STATUS
%% ============================================================

allPassed = ...
    maeOK && ...
    rmseOK && ...
    mapeOK && ...
    r2OK;

fprintf('\n');
fprintf('============================================================\n');

if allPassed

    fprintf('       ANN V4 MODEL VERIFICATION PASSED\n');

else

    fprintf('       ANN V4 MODEL VERIFICATION NEEDS REVIEW\n');

end

fprintf('============================================================\n');

fprintf('\nGenerated files:\n');
fprintf('1. ann_v4_model_verification.csv\n');
fprintf('2. ann_v4_model_verification.mat\n');
fprintf('3. ann_v4_verification_actual_vs_predicted.png\n');

fprintf('\nResults folder:\n');
fprintf('%s\n',resultFolder);

fprintf('\n============================================================\n');
fprintf('             VERIFICATION MODULE FINISHED\n');
fprintf('============================================================\n\n');

%% ============================================================
% LOCAL FUNCTION
%% ============================================================

    function result = passFail(condition)

        if condition
            result = 'PASS';
        else
            result = 'REVIEW';
        end

    end

end