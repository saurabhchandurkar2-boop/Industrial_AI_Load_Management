function train_ann_v5
%% ============================================================
% TRAIN ANN V5
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
%
% V5 = 72 FEATURES
% V4 baseline (47) + 25 advanced features
%
% V4 model is NOT modified.
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 ANN V5 MODEL TRAINING\n');
fprintf('============================================================\n\n');

%% ============================================================
% PROJECT PATHS
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

datasetFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v5.mat');

modelFolder = fullfile( ...
    projectRoot, ...
    'models');

resultFolder = fullfile( ...
    projectRoot, ...
    'results', ...
    'ann_v5_training');

modelFile = fullfile( ...
    modelFolder, ...
    'industrial_load_ann_v5.mat');

if ~exist(modelFolder,'dir')
    mkdir(modelFolder);
end

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

%% ============================================================
% CHECK DATASET
%% ============================================================

if ~isfile(datasetFile)

    error( ...
        'ANN V5 dataset not found:\n%s', ...
        datasetFile);

end

fprintf('Loading ANN V5 dataset...\n');

D = load(datasetFile);

fprintf('[PASS] ANN V5 dataset loaded\n');

%% ============================================================
% REQUIRED VARIABLES
%% ============================================================

requiredVariables = { ...
    'XTrain','YTrain', ...
    'XValidation','YValidation', ...
    'XTest','YTest'};

for i = 1:numel(requiredVariables)

    if ~isfield(D,requiredVariables{i})

        error( ...
            'Required variable missing: %s', ...
            requiredVariables{i});

    end

end

XTrain = D.XTrain;
YTrain = D.YTrain;

XValidation = D.XValidation;
YValidation = D.YValidation;

XTest = D.XTest;
YTest = D.YTest;

%% ============================================================
% FEATURE CHECK
%% ============================================================

numFeatures = size(XTrain,1);

fprintf('\n');
fprintf('============================================================\n');
fprintf('                  V5 DATASET INFORMATION\n');
fprintf('============================================================\n');

fprintf('Input features : %d\n',numFeatures);
fprintf('Training       : %d records\n',size(XTrain,2));
fprintf('Validation     : %d records\n',size(XValidation,2));
fprintf('Testing        : %d records\n',size(XTest,2));

if numFeatures ~= 72

    error( ...
        'Expected 72 V5 features but found %d.', ...
        numFeatures);

end

fprintf('[PASS] Exactly 72 V5 features confirmed\n');

%% ============================================================
% TARGET ORIENTATION
%% ============================================================

YTrain = YTrain(:)';
YValidation = YValidation(:)';
YTest = YTest(:)';

%% ============================================================
% NORMALIZATION
%
% IMPORTANT:
% PS is fitted ONLY using training data.
% This prevents validation/testing data leakage.
%% ============================================================

fprintf('\nApplying input normalization...\n');

[XTrainNorm,PS] = mapminmax(XTrain);

XValidationNorm = ...
    mapminmax('apply',XValidation,PS);

XTestNorm = ...
    mapminmax('apply',XTest,PS);

fprintf('[PASS] Input normalization completed\n');

%% ============================================================
% TARGET NORMALIZATION
%% ============================================================

[YTrainNorm,YPS] = mapminmax(YTrain);

%% ============================================================
% NETWORK ARCHITECTURE
%% ============================================================

fprintf('\nCreating ANN V5 architecture...\n');

hiddenLayerSize = [64 32 16];

net = fitnet( ...
    hiddenLayerSize, ...
    'trainscg');

%% ============================================================
% NETWORK CONFIGURATION
%% ============================================================

net.name = ...
    'Industrial Load Prediction ANN V5';

net.divideFcn = 'dividetrain';

net.performFcn = 'mse';

net.trainParam.epochs = 1000;

net.trainParam.max_fail = 25;

net.trainParam.min_grad = 1e-7;

net.trainParam.showWindow = true;

net.trainParam.showCommandLine = true;

%% ============================================================
% TRAINING DATA
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 STARTING ANN V5 TRAINING\n');
fprintf('============================================================\n');

tic;

[net,tr] = train( ...
    net, ...
    XTrainNorm, ...
    YTrainNorm);

trainingTime = toc;

fprintf('\nTraining completed.\n');
fprintf('Training time: %.2f seconds\n',trainingTime);

%% ============================================================
% PREDICTIONS
%% ============================================================

fprintf('\nGenerating predictions...\n');

predictionTrainNorm = ...
    net(XTrainNorm);

predictionValidationNorm = ...
    net(XValidationNorm);

predictionTestNorm = ...
    net(XTestNorm);

%% ============================================================
% REVERSE NORMALIZATION
%% ============================================================

predictionTrain = ...
    mapminmax('reverse', ...
    predictionTrainNorm,YPS);

predictionValidation = ...
    mapminmax('reverse', ...
    predictionValidationNorm,YPS);

predictionTest = ...
    mapminmax('reverse', ...
    predictionTestNorm,YPS);

predictionTrain = predictionTrain(:)';

predictionValidation = predictionValidation(:)';

predictionTest = predictionTest(:)';

%% ============================================================
% PERFORMANCE METRICS
%% ============================================================

[maeTrain,rmseTrain,mapeTrain,r2Train] = ...
    calculateMetrics(YTrain,predictionTrain);

[maeValidation,rmseValidation,mapeValidation,r2Validation] = ...
    calculateMetrics(YValidation,predictionValidation);

[maeTest,rmseTest,mapeTest,r2Test] = ...
    calculateMetrics(YTest,predictionTest);

%% ============================================================
% DISPLAY PERFORMANCE
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                    ANN V5 PERFORMANCE\n');
fprintf('============================================================\n');

fprintf('\nTRAINING\n');
fprintf('MAE  : %.4f kW\n',maeTrain);
fprintf('RMSE : %.4f kW\n',rmseTrain);
fprintf('MAPE : %.4f %%\n',mapeTrain);
fprintf('R^2  : %.4f\n',r2Train);

fprintf('\nVALIDATION\n');
fprintf('MAE  : %.4f kW\n',maeValidation);
fprintf('RMSE : %.4f kW\n',rmseValidation);
fprintf('MAPE : %.4f %%\n',mapeValidation);
fprintf('R^2  : %.4f\n',r2Validation);

fprintf('\nTESTING\n');
fprintf('MAE  : %.4f kW\n',maeTest);
fprintf('RMSE : %.4f kW\n',rmseTest);
fprintf('MAPE : %.4f %%\n',mapeTest);
fprintf('R^2  : %.4f\n',r2Test);

%% ============================================================
% SAVE MODEL
%% ============================================================

fprintf('\nSaving ANN V5 model...\n');

trainingInfo = struct;

trainingInfo.Model = 'Industrial Load Prediction ANN V5';

trainingInfo.Features = numFeatures;

trainingInfo.HiddenLayers = hiddenLayerSize;

trainingInfo.TrainingAlgorithm = 'trainscg';

trainingInfo.Epochs = net.trainParam.epochs;

trainingInfo.TrainingTimeSeconds = trainingTime;

trainingInfo.TrainingMAE = maeTrain;
trainingInfo.TrainingRMSE = rmseTrain;
trainingInfo.TrainingMAPE = mapeTrain;
trainingInfo.TrainingR2 = r2Train;

trainingInfo.ValidationMAE = maeValidation;
trainingInfo.ValidationRMSE = rmseValidation;
trainingInfo.ValidationMAPE = mapeValidation;
trainingInfo.ValidationR2 = r2Validation;

trainingInfo.TestMAE = maeTest;
trainingInfo.TestRMSE = rmseTest;
trainingInfo.TestMAPE = mapeTest;
trainingInfo.TestR2 = r2Test;

save( ...
    modelFile, ...
    'net', ...
    'PS', ...
    'YPS', ...
    'tr', ...
    'trainingInfo', ...
    '-v7.3');

fprintf('[PASS] ANN V5 model saved\n');

%% ============================================================
% PERFORMANCE SUMMARY CSV
%% ============================================================

datasetName = { ...
    'Training'; ...
    'Validation'; ...
    'Testing'};

MAE = [ ...
    maeTrain; ...
    maeValidation; ...
    maeTest];

RMSE = [ ...
    rmseTrain; ...
    rmseValidation; ...
    rmseTest];

MAPE = [ ...
    mapeTrain; ...
    mapeValidation; ...
    mapeTest];

R2 = [ ...
    r2Train; ...
    r2Validation; ...
    r2Test];

performanceTable = table( ...
    datasetName, ...
    MAE, ...
    RMSE, ...
    MAPE, ...
    R2);

summaryFile = fullfile( ...
    resultFolder, ...
    'ann_v5_training_summary.csv');

writetable( ...
    performanceTable, ...
    summaryFile);

%% ============================================================
% SAVE PREDICTIONS
%% ============================================================

predictionTable = table( ...
    YTest(:), ...
    predictionTest(:), ...
    YTest(:)-predictionTest(:), ...
    'VariableNames', ...
    {'ActualLoad_kW', ...
     'PredictedLoad_kW', ...
     'Error_kW'});

predictionFile = fullfile( ...
    resultFolder, ...
    'ann_v5_test_predictions.csv');

writetable( ...
    predictionTable, ...
    predictionFile);

%% ============================================================
% SAVE MATLAB RESULTS
%% ============================================================

resultsFile = fullfile( ...
    resultFolder, ...
    'ann_v5_training_results.mat');

save( ...
    resultsFile, ...
    'performanceTable', ...
    'predictionTable', ...
    'trainingInfo', ...
    'trainingTime', ...
    '-v7.3');

%% ============================================================
% PLOT 1
% ACTUAL VS PREDICTED
%% ============================================================

figure( ...
    'Name','ANN V5 - Actual vs Predicted', ...
    'Color','w');

plot( ...
    YTest, ...
    'LineWidth',1.2);

hold on;

plot( ...
    predictionTest, ...
    'LineWidth',1.2);

hold off;

grid on;

xlabel('Testing Sample');

ylabel('Load (kW)');

title( ...
    sprintf('ANN V5 Actual vs Predicted | R^2 = %.4f',r2Test));

legend( ...
    'Actual', ...
    'Predicted', ...
    'Location','best');

saveas( ...
    gcf, ...
    fullfile( ...
    resultFolder, ...
    'ann_v5_actual_vs_predicted.png'));

%% ============================================================
% PLOT 2
% ERROR DISTRIBUTION
%% ============================================================

errors = ...
    YTest-predictionTest;

figure( ...
    'Name','ANN V5 - Error Distribution', ...
    'Color','w');

histogram(errors,30);

grid on;

xlabel('Prediction Error (kW)');

ylabel('Frequency');

title('ANN V5 Testing Error Distribution');

saveas( ...
    gcf, ...
    fullfile( ...
    resultFolder, ...
    'ann_v5_error_distribution.png'));

%% ============================================================
% PLOT 3
% PERFORMANCE COMPARISON
%% ============================================================

figure( ...
    'Name','ANN V5 Performance', ...
    'Color','w');

bar([MAE RMSE]);

grid on;

xlabel('Dataset');

ylabel('Error (kW)');

title('ANN V5 MAE and RMSE');

set(gca, ...
    'XTick',1:3, ...
    'XTickLabel',datasetName);

legend( ...
    'MAE', ...
    'RMSE', ...
    'Location','best');

saveas( ...
    gcf, ...
    fullfile( ...
    resultFolder, ...
    'ann_v5_error_metrics.png'));

%% ============================================================
% FINAL OUTPUT
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                  ANN V5 TRAINING FINISHED\n');
fprintf('============================================================\n');

fprintf('\nGenerated model:\n');
fprintf('%s\n',modelFile);

fprintf('\nGenerated results:\n');
fprintf('1. ann_v5_training_summary.csv\n');
fprintf('2. ann_v5_test_predictions.csv\n');
fprintf('3. ann_v5_actual_vs_predicted.png\n');
fprintf('4. ann_v5_error_distribution.png\n');
fprintf('5. ann_v5_error_metrics.png\n');
fprintf('6. ann_v5_training_results.mat\n');

fprintf('\nResults folder:\n');
fprintf('%s\n',resultFolder);

fprintf('\n============================================================\n');
fprintf('             ANN V5 READY FOR COMPARISON\n');
fprintf('============================================================\n\n');

end


%% ============================================================
% METRICS FUNCTION
%% ============================================================

function [MAE,RMSE,MAPE,R2] = calculateMetrics(actual,predicted)

actual = actual(:);
predicted = predicted(:);

errorValue = actual-predicted;

MAE = mean(abs(errorValue));

RMSE = sqrt(mean(errorValue.^2));

nonZeroMask = abs(actual) > 1e-6;

MAPE = mean( ...
    abs(errorValue(nonZeroMask)) ./ ...
    abs(actual(nonZeroMask))) * 100;

SSres = sum(errorValue.^2);

SStot = sum( ...
    (actual-mean(actual)).^2);

if SStot == 0

    R2 = NaN;

else

    R2 = 1-(SSres/SStot);

end

end