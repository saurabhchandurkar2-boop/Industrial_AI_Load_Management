%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% ANN V2-V5 Model Comparison
clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' ANN MODEL COMPARISON - V2 TO V5\n');
fprintf('=============================================\n');

%% Project paths
projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

modelFolder = fullfile(projectRoot,'models');
resultFolder = fullfile(projectRoot,'results');

%% Model files
modelFiles = {
    'industrial_load_ann_v2.mat'
    'industrial_load_ann_v3.mat'
    'industrial_load_ann_v4.mat'
    'industrial_load_ann_v5.mat'
};

modelNames = {
    'ANN V2'
    'ANN V3'
    'ANN V4'
    'ANN V5'
};

%% Initialize comparison arrays
MAE = zeros(4,1);
RMSE = zeros(4,1);
MAPE = zeros(4,1);
R2 = zeros(4,1);

MaxError = zeros(4,1);

Accuracy5 = zeros(4,1);
Accuracy10 = zeros(4,1);
Accuracy15 = zeros(4,1);
Accuracy20 = zeros(4,1);

%% Load and calculate metrics
for i = 1:4

    fprintf('\nLoading %s...\n',modelNames{i});

    modelFile = fullfile(modelFolder,modelFiles{i});

    if ~isfile(modelFile)
        fprintf('WARNING: %s not found.\n',modelFiles{i});
        continue;
    end

    S = load(modelFile);

    %% Get test metrics
    if isfield(S,'testMetrics')

        MAE(i) = S.testMetrics.MAE;
        RMSE(i) = S.testMetrics.RMSE;
        MAPE(i) = S.testMetrics.MAPE;
        R2(i) = S.testMetrics.R2;

    end

    %% Load prediction CSV
    predictionFile = fullfile( ...
        resultFolder, ...
        sprintf('ann_v%d_test_predictions.csv',i+1));

    if isfile(predictionFile)

        T = readtable(predictionFile);

        actual = T.ActualLoad_kW;
        predicted = T.PredictedLoad_kW;

        errorValue = actual - predicted;

        percentageError = ...
            abs(errorValue) ./ max(abs(actual),1e-6) * 100;

        MaxError(i) = max(abs(errorValue));

        Accuracy5(i) = mean(percentageError <= 5) * 100;
        Accuracy10(i) = mean(percentageError <= 10) * 100;
        Accuracy15(i) = mean(percentageError <= 15) * 100;
        Accuracy20(i) = mean(percentageError <= 20) * 100;

    end

end

%% Create comparison table
Comparison = table( ...
    modelNames, ...
    MAE, ...
    RMSE, ...
    MAPE, ...
    R2, ...
    MaxError, ...
    Accuracy5, ...
    Accuracy10, ...
    Accuracy15, ...
    Accuracy20, ...
    'VariableNames', ...
    {'Model', ...
     'MAE_kW', ...
     'RMSE_kW', ...
     'MAPE_percent', ...
     'R2', ...
     'MaxError_kW', ...
     'Within5_percent', ...
     'Within10_percent', ...
     'Within15_percent', ...
     'Within20_percent'});

%% Display results
fprintf('\n=============================================\n');
fprintf(' ANN MODEL COMPARISON RESULTS\n');
fprintf('=============================================\n\n');

disp(Comparison);

%% Find best models
[~,bestMAE] = min(MAE);
[~,bestRMSE] = min(RMSE);
[~,bestMAPE] = min(MAPE);
[~,bestR2] = max(R2);
[~,bestMaxError] = min(MaxError);
[~,bestAccuracy10] = max(Accuracy10);

fprintf('\n=============================================\n');
fprintf(' BEST MODEL ANALYSIS\n');
fprintf('=============================================\n');

fprintf('\nBest MAE       : %s (%.4f kW)\n', ...
    modelNames{bestMAE},MAE(bestMAE));

fprintf('Best RMSE      : %s (%.4f kW)\n', ...
    modelNames{bestRMSE},RMSE(bestRMSE));

fprintf('Best MAPE      : %s (%.4f %%)\n', ...
    modelNames{bestMAPE},MAPE(bestMAPE));

fprintf('Best R²        : %s (%.4f)\n', ...
    modelNames{bestR2},R2(bestR2));

fprintf('Lowest Max Error: %s (%.4f kW)\n', ...
    modelNames{bestMaxError},MaxError(bestMaxError));

fprintf('Best ±10%% Accuracy: %s (%.2f %%)\n', ...
    modelNames{bestAccuracy10},Accuracy10(bestAccuracy10));

%% Overall score
% Normalize important metrics so that higher score is better.

maeScore = 1 - normalize(MAE,'range');
rmseScore = 1 - normalize(RMSE,'range');
mapeScore = 1 - normalize(MAPE,'range');
r2Score = normalize(R2,'range');
accuracyScore = normalize(Accuracy10,'range');

overallScore = ...
    0.25 * maeScore + ...
    0.20 * rmseScore + ...
    0.15 * mapeScore + ...
    0.25 * r2Score + ...
    0.15 * accuracyScore;

[~,bestOverall] = max(overallScore);

fprintf('\n=============================================\n');
fprintf(' OVERALL MODEL SCORE\n');
fprintf('=============================================\n');

for i = 1:4

    fprintf('%s : %.4f\n', ...
        modelNames{i},overallScore(i));

end

fprintf('\n---------------------------------------------\n');

fprintf('RECOMMENDED FINAL MODEL: %s\n', ...
    modelNames{bestOverall});

fprintf('---------------------------------------------\n');

%% Add overall score to table
Comparison.OverallScore = overallScore;

%% Save comparison table
comparisonFile = fullfile( ...
    resultFolder, ...
    'ann_model_comparison_v2_to_v5.csv');

writetable(Comparison,comparisonFile);

fprintf('\nComparison saved to:\n');
fprintf('%s\n',comparisonFile);

%% Plot MAE
figure;

bar(MAE);

grid on;

set(gca, ...
    'XTick',1:4, ...
    'XTickLabel',modelNames);

xlabel('ANN Model');
ylabel('MAE (kW)');

title('ANN V2-V5 MAE Comparison');

%% Plot RMSE
figure;

bar(RMSE);

grid on;

set(gca, ...
    'XTick',1:4, ...
    'XTickLabel',modelNames);

xlabel('ANN Model');
ylabel('RMSE (kW)');

title('ANN V2-V5 RMSE Comparison');

%% Plot R2
figure;

bar(R2);

grid on;

set(gca, ...
    'XTick',1:4, ...
    'XTickLabel',modelNames);

xlabel('ANN Model');
ylabel('R²');

title('ANN V2-V5 R² Comparison');

%% Plot accuracy
figure;

plot(1:4,Accuracy5,'-o');
hold on;

plot(1:4,Accuracy10,'-o');
plot(1:4,Accuracy15,'-o');
plot(1:4,Accuracy20,'-o');

grid on;

set(gca, ...
    'XTick',1:4, ...
    'XTickLabel',modelNames);

xlabel('ANN Model');
ylabel('Prediction Accuracy (%)');

title('ANN V2-V5 Prediction Accuracy');

legend( ...
    'Within ±5%', ...
    'Within ±10%', ...
    'Within ±15%', ...
    'Within ±20%', ...
    'Location','best');

%% Final message
fprintf('\n=============================================\n');
fprintf(' ANN MODEL COMPARISON COMPLETE\n');
fprintf('=============================================\n');