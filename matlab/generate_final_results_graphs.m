
function generate_final_results_graphs
%% ============================================================
% FINAL ANN RESULTS GRAPH GENERATION
% Industrial AI Load Management System
% ANN V2 vs V3 vs V6
%% ============================================================

clc;
close all;

fprintf('\n');
fprintf('============================================================\n');
fprintf('       FINAL ANN RESULTS GRAPH GENERATION\n');
fprintf('============================================================\n');

%% ============================================================
% PROJECT PATH
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

resultsFolder = fullfile(projectRoot,'results');

if ~exist(resultsFolder,'dir')
    mkdir(resultsFolder);
end

%% ============================================================
% LOAD ANN V6 MODEL AND DATASET
%% ============================================================

modelFile = fullfile( ...
    projectRoot,'models', ...
    'industrial_load_ann_v6_forecast.mat');

datasetFile = fullfile( ...
    projectRoot,'data','processed', ...
    'ann_dataset_v6_forecast.mat');

fprintf('\nLoading ANN V6 model...\n');

if ~isfile(modelFile)
    error('ANN V6 model not found:\n%s',modelFile);
end

M = load(modelFile);

net = M.net;
PS  = M.PS;
YPS = M.YPS;

fprintf('[PASS] ANN V6 model loaded\n');

fprintf('Loading ANN V6 test dataset...\n');

if ~isfile(datasetFile)
    error('ANN V6 dataset not found:\n%s',datasetFile);
end

D = load(datasetFile);

XTest = D.XTest;
YTest = D.YTest;

fprintf('[PASS] ANN V6 test dataset loaded\n');

%% ============================================================
% RUN ANN V6 PREDICTIONS
%% ============================================================

fprintf('\nRunning ANN V6 predictions...\n');

XNorm = mapminmax('apply',XTest,PS);

YPredNorm = net(XNorm);

YPred = mapminmax( ...
    'reverse', ...
    YPredNorm, ...
    YPS);

YActual = double(YTest(:));
YPred   = double(YPred(:));

fprintf('[PASS] ANN V6 predictions completed\n');

%% ============================================================
% CALCULATE ERROR
%% ============================================================

errorValues = YActual - YPred;

absoluteError = abs(errorValues);

fprintf('[PASS] Prediction errors calculated\n');

%% ============================================================
% GRAPH 1
% ACTUAL VS PREDICTED
%% ============================================================

fprintf('\nGenerating Graph 1...\n');

figure( ...
    'Name','ANN V6 Actual vs Predicted', ...
    'NumberTitle','off', ...
    'Position',[150 100 1000 600]);

plot( ...
    YActual, ...
    'LineWidth',1.2);

hold on;

plot( ...
    YPred, ...
    'LineWidth',1.2);

hold off;

grid on;

xlabel('Test Sample');
ylabel('Industrial Load (kW)');

title( ...
    'ANN V6 - Actual Load vs Predicted Load');

legend( ...
    'Actual Load', ...
    'ANN V6 Prediction', ...
    'Location','best');

set(gca,'FontSize',11);

saveas( ...
    gcf, ...
    fullfile( ...
    resultsFolder, ...
    'ANN_V6_Actual_vs_Predicted.png'));

fprintf('[PASS] Graph 1 saved\n');

%% ============================================================
% GRAPH 2
% ERROR DISTRIBUTION
%% ============================================================

fprintf('Generating Graph 2...\n');

figure( ...
    'Name','ANN V6 Error Distribution', ...
    'NumberTitle','off', ...
    'Position',[180 120 900 600]);

histogram( ...
    errorValues, ...
    40);

grid on;

xlabel('Prediction Error (kW)');
ylabel('Number of Samples');

title( ...
    'ANN V6 - Prediction Error Distribution');

set(gca,'FontSize',11);

saveas( ...
    gcf, ...
    fullfile( ...
    resultsFolder, ...
    'ANN_V6_Error_Distribution.png'));

fprintf('[PASS] Graph 2 saved\n');

%% ============================================================
% GRAPH 3
% MODEL PERFORMANCE COMPARISON
%% ============================================================

fprintf('Generating Graph 3...\n');

models = categorical( ...
    {'ANN V2','ANN V3','ANN V6'});

models = reordercats( ...
    models, ...
    {'ANN V2','ANN V3','ANN V6'});

MAE = [ ...
    17.7347 ...
    7.9362 ...
    7.9152];

RMSE = [ ...
    46.3723 ...
    10.8901 ...
    10.8533];

figure( ...
    'Name','ANN Model Performance Comparison', ...
    'NumberTitle','off', ...
    'Position',[200 140 950 600]);

bar( ...
    models, ...
    [MAE; RMSE]');

grid on;

xlabel('ANN Model');
ylabel('Error (kW)');

title( ...
    'ANN Model Performance Comparison');

legend( ...
    'MAE', ...
    'RMSE', ...
    'Location','northwest');

set(gca,'FontSize',11);

saveas( ...
    gcf, ...
    fullfile( ...
    resultsFolder, ...
    'ANN_Model_Performance_Comparison.png'));

fprintf('[PASS] Graph 3 saved\n');

%% ============================================================
% GRAPH 4
% R2 AND MAPE COMPARISON
%% ============================================================

fprintf('Generating Graph 4...\n');

R2 = [ ...
    0.9299 ...
    0.9961 ...
    0.996162];

MAPE = [ ...
    9.7435 ...
    4.5726 ...
    4.5289];

figure( ...
    'Name','ANN Accuracy Comparison', ...
    'NumberTitle','off', ...
    'Position',[220 160 950 600]);

yyaxis left

plot( ...
    models, ...
    R2, ...
    '-o', ...
    'LineWidth',2, ...
    'MarkerSize',7);

ylabel('R²');

ylim([0.9 1.0]);

grid on;

yyaxis right

plot( ...
    models, ...
    MAPE, ...
    '-s', ...
    'LineWidth',2, ...
    'MarkerSize',7);

ylabel('MAPE (%)');

title( ...
    'ANN Accuracy Comparison');

xlabel('ANN Model');

legend( ...
    'R²', ...
    'MAPE', ...
    'Location','best');

set(gca,'FontSize',11);

saveas( ...
    gcf, ...
    fullfile( ...
    resultsFolder, ...
    'ANN_Accuracy_Comparison.png'));

fprintf('[PASS] Graph 4 saved\n');

%% ============================================================
% DISPLAY FINAL RESULTS
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('              FINAL GRAPH GENERATION COMPLETE\n');
fprintf('============================================================\n');

fprintf('\nResults saved in:\n%s\n',resultsFolder);

fprintf('\nGenerated files:\n');

fprintf('1. ANN_V6_Actual_vs_Predicted.png\n');
fprintf('2. ANN_V6_Error_Distribution.png\n');
fprintf('3. ANN_Model_Performance_Comparison.png\n');
fprintf('4. ANN_Accuracy_Comparison.png\n');

fprintf('\nANN V6 PERFORMANCE\n');

fprintf('MAE  : %.4f kW\n',mean(absoluteError));

fprintf('RMSE : %.4f kW\n', ...
    sqrt(mean(errorValues.^2)));

validMAPE = YActual ~= 0;

MAPE_Final = mean( ...
    abs( ...
    (YActual(validMAPE)-YPred(validMAPE)) ...
    ./ YActual(validMAPE))) * 100;

fprintf('MAPE : %.4f %%\n',MAPE_Final);

SSres = sum((YActual-YPred).^2);

SStot = sum((YActual-mean(YActual)).^2);

R2_Final = 1 - SSres/SStot;

fprintf('R2   : %.6f\n',R2_Final);

fprintf('\n[PASS] All final result graphs generated successfully\n');

fprintf('============================================================\n\n');

end
