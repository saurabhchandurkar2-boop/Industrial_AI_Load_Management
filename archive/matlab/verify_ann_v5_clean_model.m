function verify_ann_v5_clean_model
%% ============================================================
% ANN V5 CLEAN MODEL VERIFICATION
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
%
% Purpose:
% - Verify ANN V5 CLEAN model
% - Verify clean 72-feature dataset
% - Recalculate performance independently
% - Check normalization
% - Check numerical validity
% - Check feature/target correlation
% - Compare V4 vs V5 CLEAN
% - Generate verification results
%
% IMPORTANT:
% This script does NOT modify ANN V4 or original ANN V5.
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('             ANN V5 CLEAN MODEL VERIFICATION\n');
fprintf('============================================================\n\n');

%% ============================================================
% PROJECT PATHS
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

modelFile = fullfile( ...
    projectRoot, ...
    'models', ...
    'industrial_load_ann_v5_clean.mat');

datasetFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v5_clean.mat');

resultsFolder = fullfile( ...
    projectRoot, ...
    'results', ...
    'ann_v5_clean_verification');

if ~exist(resultsFolder,'dir')
    mkdir(resultsFolder);
end

%% ============================================================
% FILE CHECK
%% ============================================================

fprintf('Checking ANN V5 CLEAN model...\n');

if ~isfile(modelFile)
    error('ANN V5 CLEAN model not found:\n%s',modelFile);
end

fprintf('[PASS] ANN V5 CLEAN model found\n');

fprintf('Checking ANN V5 CLEAN dataset...\n');

if ~isfile(datasetFile)
    error('ANN V5 CLEAN dataset not found:\n%s',datasetFile);
end

fprintf('[PASS] ANN V5 CLEAN dataset found\n');

%% ============================================================
% LOAD MODEL
%% ============================================================

fprintf('\nLoading ANN V5 CLEAN model...\n');

M = load(modelFile);

if ~isfield(M,'net')
    error('ANN V5 CLEAN model does not contain "net".');
end

if ~isfield(M,'PS')
    error('ANN V5 CLEAN model does not contain "PS".');
end

if ~isfield(M,'YPS')
    error('ANN V5 CLEAN model does not contain "YPS".');
end

net = M.net;
PS = M.PS;
YPS = M.YPS;

fprintf('[PASS] net found\n');
fprintf('[PASS] PS found\n');
fprintf('[PASS] YPS found\n');

%% ============================================================
% CHECK ANN INPUT FEATURES
%% ============================================================

inputFeatures = net.inputs{1}.size;

fprintf('\nANN input features: %d\n',inputFeatures);

if inputFeatures ~= 72
    error( ...
        'ANN V5 CLEAN must use exactly 72 features. Found %d.', ...
        inputFeatures);
end

fprintf('[PASS] ANN uses exactly 72 features\n');

%% ============================================================
% LOAD DATASET
%% ============================================================

fprintf('\nLoading ANN V5 CLEAN dataset...\n');

D = load(datasetFile);

requiredVariables = { ...
    'XTrain', ...
    'YTrain', ...
    'XValidation', ...
    'YValidation', ...
    'XTest', ...
    'YTest', ...
    'featureTable', ...
    'featureCount'};

for i = 1:numel(requiredVariables)

    if ~isfield(D,requiredVariables{i})

        error( ...
            'Required dataset variable "%s" not found.', ...
            requiredVariables{i});

    end

end

fprintf('[PASS] Required dataset variables found\n');

%% ============================================================
% DATASET INFORMATION
%% ============================================================

XTrain = D.XTrain;
YTrain = D.YTrain;

XValidation = D.XValidation;
YValidation = D.YValidation;

XTest = D.XTest;
YTest = D.YTest;

fprintf('\n');
fprintf('============================================================\n');
fprintf('                  CLEAN V5 DATASET\n');
fprintf('============================================================\n');

fprintf('Input features : %d\n',size(XTrain,1));
fprintf('Training       : %d records\n',size(XTrain,2));
fprintf('Validation     : %d records\n',size(XValidation,2));
fprintf('Testing        : %d records\n',size(XTest,2));

totalRecords = ...
    size(XTrain,2) + ...
    size(XValidation,2) + ...
    size(XTest,2);

fprintf('Total          : %d records\n',totalRecords);

%% ============================================================
% FEATURE COUNT CHECK
%% ============================================================

if size(XTrain,1) ~= 72 || ...
   size(XValidation,1) ~= 72 || ...
   size(XTest,1) ~= 72

    error('One or more datasets do not contain exactly 72 features.');

end

fprintf('[PASS] Exactly 72 clean V5 features confirmed\n');

%% ============================================================
% DIMENSION CHECK
%% ============================================================

if numel(YTrain) ~= size(XTrain,2)

    error('Training target dimension mismatch.');

end

if numel(YValidation) ~= size(XValidation,2)

    error('Validation target dimension mismatch.');

end

if numel(YTest) ~= size(XTest,2)

    error('Testing target dimension mismatch.');

end

fprintf('[PASS] Training dimensions verified\n');
fprintf('[PASS] Validation dimensions verified\n');
fprintf('[PASS] Testing dimensions verified\n');

%% ============================================================
% NUMERICAL VALIDITY
%% ============================================================

fprintf('\nChecking numerical validity...\n');

if any(~isfinite(XTrain(:))) || ...
   any(~isfinite(XValidation(:))) || ...
   any(~isfinite(XTest(:)))

    error('NaN or Inf detected in input features.');

end

if any(~isfinite(YTrain(:))) || ...
   any(~isfinite(YValidation(:))) || ...
   any(~isfinite(YTest(:)))

    error('NaN or Inf detected in target values.');

end

fprintf('[PASS] No NaN/Inf values detected\n');

%% ============================================================
% NORMALIZATION CHECK
%% ============================================================

fprintf('\nChecking normalization...\n');

try

    XTrainN = mapminmax('apply',XTrain,PS);
    XValidationN = mapminmax('apply',XValidation,PS);
    XTestN = mapminmax('apply',XTest,PS);

    YTrainN = mapminmax('apply',YTrain,YPS);
    YValidationN = mapminmax('apply',YValidation,YPS);
    YTestN = mapminmax('apply',YTest,YPS);

    fprintf('[PASS] Training normalization\n');
    fprintf('[PASS] Validation normalization\n');
    fprintf('[PASS] Testing normalization\n');
    fprintf('[PASS] Target normalization\n');

catch ME

    error( ...
        'Normalization verification failed:\n%s', ...
        ME.message);

end

%% ============================================================
% PREDICTIONS
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('             RUNNING CLEAN V5 VERIFICATION\n');
fprintf('============================================================\n');

fprintf('\nRunning training prediction...\n');

YTrainPredN = net(XTrainN);

fprintf('[PASS] Training prediction completed\n');

fprintf('Running validation prediction...\n');

YValidationPredN = net(XValidationN);

fprintf('[PASS] Validation prediction completed\n');

fprintf('Running testing prediction...\n');

YTestPredN = net(XTestN);

fprintf('[PASS] Testing prediction completed\n');

%% ============================================================
% REVERSE NORMALIZATION
%% ============================================================

YTrainPred = mapminmax('reverse',YTrainPredN,YPS);
YValidationPred = mapminmax('reverse',YValidationPredN,YPS);
YTestPred = mapminmax('reverse',YTestPredN,YPS);

%% ============================================================
% PERFORMANCE
%% ============================================================

[trainMAE,trainRMSE,trainMAPE,trainR2] = ...
    calculateMetrics(YTrain,YTrainPred);

[valMAE,valRMSE,valMAPE,valR2] = ...
    calculateMetrics(YValidation,YValidationPred);

[testMAE,testRMSE,testMAPE,testR2] = ...
    calculateMetrics(YTest,YTestPred);

%% ============================================================
% PERFORMANCE DISPLAY
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('               CLEAN V5 VERIFIED PERFORMANCE\n');
fprintf('============================================================\n');

fprintf('\nTRAINING\n');
fprintf('MAE  : %.4f kW\n',trainMAE);
fprintf('RMSE : %.4f kW\n',trainRMSE);
fprintf('MAPE : %.4f %%\n',trainMAPE);
fprintf('R^2  : %.4f\n',trainR2);

fprintf('\nVALIDATION\n');
fprintf('MAE  : %.4f kW\n',valMAE);
fprintf('RMSE : %.4f kW\n',valRMSE);
fprintf('MAPE : %.4f %%\n',valMAPE);
fprintf('R^2  : %.4f\n',valR2);

fprintf('\nTESTING\n');
fprintf('MAE  : %.4f kW\n',testMAE);
fprintf('RMSE : %.4f kW\n',testRMSE);
fprintf('MAPE : %.4f %%\n',testMAPE);
fprintf('R^2  : %.4f\n',testR2);

%% ============================================================
% FEATURE CORRELATION CHECK
%
% This is a diagnostic check only.
% High correlation does NOT automatically mean leakage.
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('               FEATURE-TARGET CORRELATION\n');
fprintf('============================================================\n');

XAll = [XTrain,XValidation,XTest];
YAll = [YTrain,YValidation,YTest];

correlations = zeros(72,1);

for i = 1:72

    correlations(i) = corr( ...
        XAll(i,:)', ...
        YAll(:), ...
        'Rows','complete');

end

absoluteCorrelation = abs(correlations);

[maxCorrelation,maxIndex] = max(absoluteCorrelation);

if ismember('FeatureName', ...
        D.featureTable.Properties.VariableNames)

    highestFeatureName = ...
        D.featureTable.FeatureName{maxIndex};

else

    highestFeatureName = ...
        sprintf('Feature_%02d',maxIndex);

end

fprintf('\nHighest feature-target correlation:\n');
fprintf('%s = %+0.6f\n', ...
    highestFeatureName, ...
    correlations(maxIndex));

fprintf('Feature number : %d\n',maxIndex);

highCorrelationCount = ...
    sum(absoluteCorrelation >= 0.99);

fprintf('\nFeatures with |correlation| >= 0.99 : %d\n', ...
    highCorrelationCount);

if highCorrelationCount == 0

    fprintf('[PASS] No extremely high linear correlations detected\n');

else

    fprintf('[INFO] High correlations detected.\n');
    fprintf('[INFO] This is not automatically target leakage.\n');

end

%% ============================================================
% DIRECT TARGET MATCH CHECK
%% ============================================================

directMatchCount = 0;

for i = 1:72

    if isequal(XAll(i,:),YAll)

        directMatchCount = directMatchCount + 1;

    end

end

fprintf('\nDirect target matches: %d\n',directMatchCount);

if directMatchCount == 0

    fprintf('[PASS] No feature directly equals target\n');

else

    fprintf('[WARNING] Direct target match detected!\n');

end

%% ============================================================
% V4 COMPARISON
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                  V4 vs V5 CLEAN\n');
fprintf('============================================================\n');

v4MAE = 7.7514;
v4RMSE = 10.6844;
v4MAPE = 4.3719;
v4R2 = 0.9963;

fprintf('\n');
fprintf('                 V4          V5 CLEAN\n');
fprintf('MAE          %.4f      %.4f kW\n',v4MAE,testMAE);
fprintf('RMSE         %.4f      %.4f kW\n',v4RMSE,testRMSE);
fprintf('MAPE         %.4f      %.4f %%\n',v4MAPE,testMAPE);
fprintf('R^2          %.4f      %.4f\n',v4R2,testR2);

maeImprovement = ...
    ((v4MAE-testMAE)/v4MAE)*100;

rmseImprovement = ...
    ((v4RMSE-testRMSE)/v4RMSE)*100;

mapeImprovement = ...
    ((v4MAPE-testMAPE)/v4MAPE)*100;

r2Improvement = ...
    ((testR2-v4R2)/max(abs(v4R2),eps))*100;

fprintf('\n');
fprintf('MAE improvement  : %.2f %%\n',maeImprovement);
fprintf('RMSE improvement : %.2f %%\n',rmseImprovement);
fprintf('MAPE improvement : %.2f %%\n',mapeImprovement);
fprintf('R^2 improvement  : %.2f %%\n',r2Improvement);

%% ============================================================
% PERFORMANCE SUMMARY TABLE
%% ============================================================

modelName = { ...
    'ANN V4'
    'ANN V5 CLEAN'};

MAE = [v4MAE;testMAE];

RMSE = [v4RMSE;testRMSE];

MAPE = [v4MAPE;testMAPE];

R2 = [v4R2;testR2];

comparisonTable = table( ...
    modelName, ...
    MAE, ...
    RMSE, ...
    MAPE, ...
    R2);

summaryFile = fullfile( ...
    resultsFolder, ...
    'ann_v5_clean_verification_summary.csv');

writetable(comparisonTable,summaryFile);

fprintf('\n[PASS] Comparison summary saved\n');

%% ============================================================
% DETAILED RESULTS
%% ============================================================

datasetName = { ...
    'Training'
    'Validation'
    'Testing'};

detailedMAE = [ ...
    trainMAE
    valMAE
    testMAE];

detailedRMSE = [ ...
    trainRMSE
    valRMSE
    testRMSE];

detailedMAPE = [ ...
    trainMAPE
    valMAPE
    testMAPE];

detailedR2 = [ ...
    trainR2
    valR2
    testR2];

detailedTable = table( ...
    datasetName, ...
    detailedMAE, ...
    detailedRMSE, ...
    detailedMAPE, ...
    detailedR2, ...
    'VariableNames', ...
    {'Dataset','MAE_kW','RMSE_kW','MAPE_percent','R2'});

detailedFile = fullfile( ...
    resultsFolder, ...
    'ann_v5_clean_detailed_performance.csv');

writetable(detailedTable,detailedFile);

fprintf('[PASS] Detailed performance saved\n');

%% ============================================================
% FEATURE CORRELATION RESULTS
%% ============================================================

featureNumbers = (1:72)';

if ismember('FeatureName', ...
        D.featureTable.Properties.VariableNames)

    featureNames = D.featureTable.FeatureName;

else

    featureNames = ...
        arrayfun( ...
        @(x)sprintf('Feature_%02d',x), ...
        featureNumbers, ...
        'UniformOutput',false);

end

featureCorrelationTable = table( ...
    featureNumbers, ...
    featureNames, ...
    correlations, ...
    absoluteCorrelation, ...
    'VariableNames', ...
    {'FeatureNumber', ...
     'FeatureName', ...
     'Correlation', ...
     'AbsoluteCorrelation'});

featureCorrelationTable = ...
    sortrows( ...
    featureCorrelationTable, ...
    'AbsoluteCorrelation', ...
    'descend');

correlationFile = fullfile( ...
    resultsFolder, ...
    'ann_v5_clean_feature_correlation.csv');

writetable( ...
    featureCorrelationTable, ...
    correlationFile);

fprintf('[PASS] Feature correlation results saved\n');

%% ============================================================
% ACTUAL VS PREDICTED GRAPH
%% ============================================================

fprintf('\nGenerating verification graph...\n');

figure('Visible','off');

sampleCount = min(2000,numel(YTest));

plot( ...
    1:sampleCount, ...
    YTest(1:sampleCount), ...
    'LineWidth',1.2);

hold on;

plot( ...
    1:sampleCount, ...
    YTestPred(1:sampleCount), ...
    '--', ...
    'LineWidth',1.2);

grid on;

xlabel('Test Sample');

ylabel('Plant Load (kW)');

title('ANN V5 CLEAN - Actual vs Predicted');

legend( ...
    'Actual', ...
    'Predicted', ...
    'Location','best');

graphFile = fullfile( ...
    resultsFolder, ...
    'ann_v5_clean_verification_actual_vs_predicted.png');

saveas(gcf,graphFile);

close(gcf);

fprintf('[PASS] Verification graph saved\n');

%% ============================================================
% SAVE MAT RESULTS
%% ============================================================

verificationFile = fullfile( ...
    resultsFolder, ...
    'ann_v5_clean_verification_results.mat');

save( ...
    verificationFile, ...
    'trainMAE', ...
    'trainRMSE', ...
    'trainMAPE', ...
    'trainR2', ...
    'valMAE', ...
    'valRMSE', ...
    'valMAPE', ...
    'valR2', ...
    'testMAE', ...
    'testRMSE', ...
    'testMAPE', ...
    'testR2', ...
    'correlations', ...
    'absoluteCorrelation', ...
    'maxCorrelation', ...
    'maxIndex', ...
    'highestFeatureName', ...
    'directMatchCount', ...
    'maeImprovement', ...
    'rmseImprovement', ...
    'mapeImprovement', ...
    'r2Improvement', ...
    'comparisonTable', ...
    'detailedTable', ...
    '-v7.3');

fprintf('[PASS] MAT verification results saved\n');

%% ============================================================
% FINAL SUMMARY
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('          ANN V5 CLEAN MODEL VERIFICATION FINISHED\n');
fprintf('============================================================\n');

fprintf('\nTest performance:\n');
fprintf('MAE  : %.4f kW\n',testMAE);
fprintf('RMSE : %.4f kW\n',testRMSE);
fprintf('MAPE : %.4f %%\n',testMAPE);
fprintf('R^2  : %.4f\n',testR2);

fprintf('\nGenerated files:\n');
fprintf('1. ann_v5_clean_verification_summary.csv\n');
fprintf('2. ann_v5_clean_detailed_performance.csv\n');
fprintf('3. ann_v5_clean_feature_correlation.csv\n');
fprintf('4. ann_v5_clean_verification_actual_vs_predicted.png\n');
fprintf('5. ann_v5_clean_verification_results.mat\n');

fprintf('\nResults folder:\n');
fprintf('%s\n',resultsFolder);

fprintf('\n============================================================\n');
fprintf('             CLEAN V5 VERIFICATION COMPLETE\n');
fprintf('============================================================\n\n');

end


%% ============================================================
% PERFORMANCE METRICS FUNCTION
%% ============================================================

function [MAE,RMSE,MAPE,R2] = calculateMetrics(actual,predicted)

actual = actual(:);
predicted = predicted(:);

errorValues = actual-predicted;

MAE = mean(abs(errorValues));

RMSE = sqrt(mean(errorValues.^2));

validMAPE = abs(actual) > eps;

MAPE = mean( ...
    abs(errorValues(validMAPE)) ./ ...
    abs(actual(validMAPE))) * 100;

SSres = sum(errorValues.^2);

SStot = sum((actual-mean(actual)).^2);

if SStot > 0

    R2 = 1-(SSres/SStot);

else

    R2 = NaN;

end

end