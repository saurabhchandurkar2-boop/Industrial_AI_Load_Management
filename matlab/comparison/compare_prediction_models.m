function compare_prediction_models
%% ============================================================
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% MODEL COMPARISON
%
% ANN V4 vs Linear Regression vs Decision Tree vs Random Forest
%
% Uses the EXISTING ANN V4 train/validation/test split.
%
% Metrics:
%   MAE
%   RMSE
%   MAPE
%   R2
%% ============================================================

clc;
close all;

fprintf('\n');
fprintf('============================================================\n');
fprintf('       INDUSTRIAL AI LOAD MANAGEMENT SYSTEM\n');
fprintf('              MODEL COMPARISON MODULE\n');
fprintf('============================================================\n\n');

%% ============================================================
% PROJECT PATHS
% ============================================================

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

modelFile = fullfile( ...
    projectRoot,'models','industrial_load_ann_v4.mat');

annDataFile = fullfile( ...
    projectRoot,'data','processed','ann_dataset_v4.mat');

resultFolder = fullfile( ...
    projectRoot,'results','model_comparison');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

%% ============================================================
% FILE CHECK
% ============================================================

fprintf('Checking project files...\n');

if ~isfile(modelFile)
    error('ANN V4 model not found:\n%s',modelFile);
end

if ~isfile(annDataFile)
    error('ANN V4 dataset not found:\n%s',annDataFile);
end

fprintf('All required files found.\n\n');

%% ============================================================
% LOAD ANN MODEL
% ============================================================

fprintf('Loading ANN V4 model...\n');

modelData = load(modelFile);

net = modelData.net;
PS = modelData.PS;
YPS = modelData.YPS;

fprintf('ANN V4 loaded successfully.\n\n');

%% ============================================================
% LOAD ANN DATASET
% ============================================================

fprintf('Loading ANN V4 dataset...\n');

annData = load(annDataFile);

fprintf('Dataset loaded.\n\n');

%% ============================================================
% VERIFY DATASET VARIABLES
% ============================================================

requiredVariables = { ...
    'XTrain', ...
    'XValidation', ...
    'XTest', ...
    'YTrain', ...
    'YValidation', ...
    'YTest'};

for k = 1:numel(requiredVariables)

    if ~isfield(annData,requiredVariables{k})

        error( ...
            'Required variable "%s" was not found in ann_dataset_v4.mat.', ...
            requiredVariables{k});

    end

end

fprintf('ANN V4 dataset structure verified.\n\n');

%% ============================================================
% EXTRACT DATA
% ============================================================

XTrain = annData.XTrain;
XValidation = annData.XValidation;
XTest = annData.XTest;

YTrain = annData.YTrain;
YValidation = annData.YValidation;
YTest = annData.YTest;

%% ============================================================
% ORIENTATION CHECK
% ============================================================

% Expected format:
% Rows    = samples
% Columns = 47 features

if size(XTrain,2) ~= 47 && size(XTrain,1) == 47
    XTrain = XTrain';
end

if size(XValidation,2) ~= 47 && size(XValidation,1) == 47
    XValidation = XValidation';
end

if size(XTest,2) ~= 47 && size(XTest,1) == 47
    XTest = XTest';
end

YTrain = YTrain(:);
YValidation = YValidation(:);
YTest = YTest(:);

%% ============================================================
% DATASET INFORMATION
% ============================================================

fprintf('Dataset information:\n');
fprintf('--------------------------------------------\n');
fprintf('Training samples:   %d\n',size(XTrain,1));
fprintf('Validation samples: %d\n',size(XValidation,1));
fprintf('Testing samples:    %d\n',size(XTest,1));
fprintf('Features:            %d\n',size(XTrain,2));
fprintf('--------------------------------------------\n\n');

if size(XTrain,2) ~= 47

    error( ...
        'Expected 47 features but found %d.', ...
        size(XTrain,2));

end

fprintf('47-feature ANN V4 dataset confirmed.\n\n');

%% ============================================================
% ANN V4 PREDICTION
% ============================================================

fprintf('Running ANN V4 prediction on TEST data...\n');

XTestANN = XTest';

XTestNorm = mapminmax( ...
    'apply', ...
    XTestANN, ...
    PS);

YPredANNNorm = net(XTestNorm);

YPredANN = mapminmax( ...
    'reverse', ...
    YPredANNNorm, ...
    YPS);

YPredANN = YPredANN(:);

fprintf('ANN V4 prediction completed.\n\n');

%% ============================================================
% LINEAR REGRESSION
% ============================================================

fprintf('Training Linear Regression...\n');

linearModel = fitrlinear( ...
    XTrain, ...
    YTrain, ...
    'Learner','leastsquares');

YPredLinear = predict( ...
    linearModel, ...
    XTest);

YPredLinear = YPredLinear(:);

fprintf('Linear Regression completed.\n\n');

%% ============================================================
% DECISION TREE
% ============================================================

fprintf('Training Decision Tree...\n');

treeModel = fitrtree( ...
    XTrain, ...
    YTrain, ...
    'MinLeafSize',10);

YPredTree = predict( ...
    treeModel, ...
    XTest);

YPredTree = YPredTree(:);

fprintf('Decision Tree completed.\n\n');

%% ============================================================
% RANDOM FOREST
% ============================================================

fprintf('Training Random Forest...\n');

forestModel = fitrensemble( ...
    XTrain, ...
    YTrain, ...
    'Method','Bag', ...
    'NumLearningCycles',100, ...
    'Learners',templateTree( ...
        'MinLeafSize',5));

YPredForest = predict( ...
    forestModel, ...
    XTest);

YPredForest = YPredForest(:);

fprintf('Random Forest completed.\n\n');

%% ============================================================
% CALCULATE METRICS
% ============================================================

fprintf('Calculating performance metrics...\n\n');

[maeANN,rmseANN,mapeANN,r2ANN] = ...
    calculateMetrics(YTest,YPredANN);

[maeLinear,rmseLinear,mapeLinear,r2Linear] = ...
    calculateMetrics(YTest,YPredLinear);

[maeTree,rmseTree,mapeTree,r2Tree] = ...
    calculateMetrics(YTest,YPredTree);

[maeForest,rmseForest,mapeForest,r2Forest] = ...
    calculateMetrics(YTest,YPredForest);

%% ============================================================
% RESULTS TABLE
% ============================================================

Model = { ...
    'ANN V4'; ...
    'Linear Regression'; ...
    'Decision Tree'; ...
    'Random Forest'};

MAE_kW = [ ...
    maeANN; ...
    maeLinear; ...
    maeTree; ...
    maeForest];

RMSE_kW = [ ...
    rmseANN; ...
    rmseLinear; ...
    rmseTree; ...
    rmseForest];

MAPE_percent = [ ...
    mapeANN; ...
    mapeLinear; ...
    mapeTree; ...
    mapeForest];

R2 = [ ...
    r2ANN; ...
    r2Linear; ...
    r2Tree; ...
    r2Forest];

resultsTable = table( ...
    Model, ...
    MAE_kW, ...
    RMSE_kW, ...
    MAPE_percent, ...
    R2);

%% ============================================================
% DISPLAY RESULTS
% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 MODEL COMPARISON RESULTS\n');
fprintf('============================================================\n\n');

disp(resultsTable);

%% ============================================================
% BEST MODELS
% ============================================================

[~,bestMAEIndex] = min(MAE_kW);
[~,bestRMSEIndex] = min(RMSE_kW);
[~,bestMAPEIndex] = min(MAPE_percent);
[~,bestR2Index] = max(R2);

fprintf('Best MAE  : %s\n',Model{bestMAEIndex});
fprintf('Best RMSE : %s\n',Model{bestRMSEIndex});
fprintf('Best MAPE : %s\n',Model{bestMAPEIndex});
fprintf('Best R2   : %s\n\n',Model{bestR2Index});

%% ============================================================
% SAVE RESULTS
% ============================================================

tableFile = fullfile( ...
    resultFolder, ...
    'model_comparison_results.csv');

writetable(resultsTable,tableFile);

fprintf('Results table saved:\n%s\n\n',tableFile);

%% ============================================================
% SAVE COMPARISON MODELS
% ============================================================

modelComparisonFile = fullfile( ...
    resultFolder, ...
    'comparison_models.mat');

save( ...
    modelComparisonFile, ...
    'linearModel', ...
    'treeModel', ...
    'forestModel', ...
    'resultsTable');

fprintf('Comparison models saved:\n%s\n\n', ...
    modelComparisonFile);

%% ============================================================
% MAE GRAPH
% ============================================================

figure( ...
    'Name','Model Comparison - MAE', ...
    'NumberTitle','off');

bar(MAE_kW);

set(gca, ...
    'XTick',1:numel(Model), ...
    'XTickLabel',Model);

ylabel('MAE (kW)');
title('Model Comparison - Mean Absolute Error');
grid on;

saveas(gcf, ...
    fullfile(resultFolder,'comparison_MAE.png'));

%% ============================================================
% RMSE GRAPH
% ============================================================

figure( ...
    'Name','Model Comparison - RMSE', ...
    'NumberTitle','off');

bar(RMSE_kW);

set(gca, ...
    'XTick',1:numel(Model), ...
    'XTickLabel',Model);

ylabel('RMSE (kW)');
title('Model Comparison - Root Mean Square Error');
grid on;

saveas(gcf, ...
    fullfile(resultFolder,'comparison_RMSE.png'));

%% ============================================================
% MAPE GRAPH
% ============================================================

figure( ...
    'Name','Model Comparison - MAPE', ...
    'NumberTitle','off');

bar(MAPE_percent);

set(gca, ...
    'XTick',1:numel(Model), ...
    'XTickLabel',Model);

ylabel('MAPE (%)');
title('Model Comparison - Mean Absolute Percentage Error');
grid on;

saveas(gcf, ...
    fullfile(resultFolder,'comparison_MAPE.png'));

%% ============================================================
% R2 GRAPH
% ============================================================

figure( ...
    'Name','Model Comparison - R2', ...
    'NumberTitle','off');

bar(R2);

set(gca, ...
    'XTick',1:numel(Model), ...
    'XTickLabel',Model);

ylabel('R^2');
title('Model Comparison - R^2');
grid on;

saveas(gcf, ...
    fullfile(resultFolder,'comparison_R2.png'));

%% ============================================================
% ACTUAL VS ANN PREDICTION
% ============================================================

figure( ...
    'Name','ANN V4 - Actual vs Predicted', ...
    'NumberTitle','off');

sampleCount = min(500,numel(YTest));

plot( ...
    YTest(1:sampleCount), ...
    'LineWidth',1.2);

hold on;

plot( ...
    YPredANN(1:sampleCount), ...
    'LineWidth',1.2);

hold off;

xlabel('Test Sample');
ylabel('Load (kW)');

title('ANN V4 - Actual vs Predicted Load');

legend( ...
    'Actual Load', ...
    'ANN V4 Prediction', ...
    'Location','best');

grid on;

saveas(gcf, ...
    fullfile(resultFolder,'ANN_V4_actual_vs_predicted.png'));

%% ============================================================
% FINAL SUMMARY
% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('             MODEL COMPARISON COMPLETED\n');
fprintf('============================================================\n\n');

fprintf('Results folder:\n');
fprintf('%s\n\n',resultFolder);

fprintf('Generated files:\n');
fprintf('1. model_comparison_results.csv\n');
fprintf('2. comparison_models.mat\n');
fprintf('3. comparison_MAE.png\n');
fprintf('4. comparison_RMSE.png\n');
fprintf('5. comparison_MAPE.png\n');
fprintf('6. comparison_R2.png\n');
fprintf('7. ANN_V4_actual_vs_predicted.png\n\n');

fprintf('ANN V4 original test set was used for final evaluation.\n');

end

%% ============================================================
% METRIC CALCULATION FUNCTION
% ============================================================

function [MAE,RMSE,MAPE,R2] = calculateMetrics(YActual,YPredicted)

YActual = YActual(:);
YPredicted = YPredicted(:);

errorValues = YActual - YPredicted;

MAE = mean(abs(errorValues));

RMSE = sqrt(mean(errorValues.^2));

validMAPE = abs(YActual) > 0.001;

MAPE = mean( ...
    abs(errorValues(validMAPE)) ./ ...
    abs(YActual(validMAPE))) * 100;

SSres = sum(errorValues.^2);

SStot = sum( ...
    (YActual - mean(YActual)).^2);

R2 = 1 - SSres/SStot;

end