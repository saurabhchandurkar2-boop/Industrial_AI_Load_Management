function validate_ann_v6_final
%% ============================================================
% ANN V6 FINAL MODEL VALIDATION
% 72 Features | Complete Test Set
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('             ANN V6 FINAL VALIDATION\n');
fprintf('============================================================\n');

%% PROJECT PATH

projectRoot = fileparts(fileparts(mfilename('fullpath')));

modelFile = fullfile( ...
    projectRoot, ...
    'models', ...
    'industrial_load_ann_v6_forecast.mat');

datasetFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v6_forecast.mat');

%% LOAD MODEL

fprintf('\nLoading ANN V6 model...\n');

M = load(modelFile);

net = M.net;
PS = M.PS;
YPS = M.YPS;

fprintf('[PASS] Model loaded\n');

%% LOAD DATA

fprintf('Loading forecast dataset...\n');

D = load(datasetFile);

XTest = D.XTest;
YTest = D.YTest;

fprintf('[PASS] Test dataset loaded\n');

%% FEATURE CHECK

fprintf('\nChecking feature count...\n');

if size(XTest,1) ~= 72
    error('Feature count is not 72.');
end

fprintf('[PASS] Exactly 72 features\n');

%% PREDICTION

fprintf('\nRunning predictions on complete test set...\n');

XNorm = mapminmax('apply',XTest,PS);

YPredNorm = net(XNorm);

YPred = mapminmax('reverse',YPredNorm,YPS);

%% CONVERT TO ROW VECTORS

YTrue = double(YTest(:)');
YPred = double(YPred(:)');

%% METRICS

errorValues = YPred - YTrue;

MAE = mean(abs(errorValues));

RMSE = sqrt(mean(errorValues.^2));

MAPE = mean( ...
    abs(errorValues ./ max(abs(YTrue),eps))) * 100;

SSres = sum((YTrue - YPred).^2);

SStot = sum((YTrue - mean(YTrue)).^2);

R2 = 1 - SSres/SStot;

%% DISPLAY

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 ANN V6 TEST RESULTS\n');
fprintf('============================================================\n');

fprintf('Test Samples : %d\n',numel(YTrue));

fprintf('Features     : %d\n',size(XTest,1));

fprintf('\n');

fprintf('MAE          : %.4f kW\n',MAE);

fprintf('RMSE         : %.4f kW\n',RMSE);

fprintf('MAPE         : %.4f %%\n',MAPE);

fprintf('R²           : %.6f\n',R2);

fprintf('\n');

%% PASS / FAIL

if R2 >= 0.99
    fprintf('[PASS] R² performance target achieved\n');
else
    fprintf('[WARNING] R² below 0.99\n');
end

if MAE <= 10
    fprintf('[PASS] MAE performance target achieved\n');
else
    fprintf('[WARNING] MAE above 10 kW\n');
end

if RMSE <= 15
    fprintf('[PASS] RMSE performance target achieved\n');
else
    fprintf('[WARNING] RMSE above 15 kW\n');
end

fprintf('\n');
fprintf('============================================================\n');
fprintf('             ANN V6 VALIDATION COMPLETE\n');
fprintf('============================================================\n');

end