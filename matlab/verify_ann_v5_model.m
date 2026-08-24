function verify_ann_v5_model
%% ============================================================
% ANN V5 MODEL VERIFICATION
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
%
% Purpose:
% 1. Verify V5 model
% 2. Verify 72-feature dataset
% 3. Verify dimensions
% 4. Verify normalization
% 5. Reproduce V5 performance
% 6. Check NaN/Inf
% 7. Check possible target leakage
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 ANN V5 MODEL VERIFICATION\n');
fprintf('============================================================\n\n');

%% ============================================================
% PROJECT PATHS
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

modelFile = fullfile( ...
    projectRoot,'models','industrial_load_ann_v5.mat');

datasetFile = fullfile( ...
    projectRoot,'data','processed','ann_dataset_v5.mat');

resultFolder = fullfile( ...
    projectRoot,'results','ann_v5_verification');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

%% ============================================================
% CHECK FILES
%% ============================================================

fprintf('Checking ANN V5 model...\n');

if isfile(modelFile)
    fprintf('[PASS] ANN V5 model found\n');
else
    error('ANN V5 model not found:\n%s',modelFile);
end

fprintf('Checking ANN V5 dataset...\n');

if isfile(datasetFile)
    fprintf('[PASS] ANN V5 dataset found\n');
else
    error('ANN V5 dataset not found:\n%s',datasetFile);
end

%% ============================================================
% LOAD MODEL
%% ============================================================

fprintf('\nLoading ANN V5 model...\n');

M = load(modelFile);

if ~isfield(M,'net')
    error('ANN V5 model does not contain net.');
end

if ~isfield(M,'PS')
    error('ANN V5 model does not contain PS.');
end

if ~isfield(M,'YPS')
    error('ANN V5 model does not contain YPS.');
end

net = M.net;
PS = M.PS;
YPS = M.YPS;

fprintf('[PASS] net found\n');
fprintf('[PASS] PS found\n');
fprintf('[PASS] YPS found\n');

%% ============================================================
% CHECK INPUT SIZE
%% ============================================================

numFeatures = net.inputs{1}.size;

fprintf('\nANN input features: %d\n',numFeatures);

if numFeatures == 72
    fprintf('[PASS] ANN uses exactly 72 features\n');
else
    error( ...
        'Expected 72 ANN inputs but found %d.', ...
        numFeatures);
end

%% ============================================================
% LOAD DATASET
%% ============================================================

fprintf('\nLoading ANN V5 dataset...\n');

D = load(datasetFile);

requiredVariables = { ...
    'XTrain','YTrain', ...
    'XValidation','YValidation', ...
    'XTest','YTest'};

for i = 1:numel(requiredVariables)

    if ~isfield(D,requiredVariables{i})

        error( ...
            'Missing dataset variable: %s', ...
            requiredVariables{i});

    end

end

XTrain = D.XTrain;
YTrain = D.YTrain;

XValidation = D.XValidation;
YValidation = D.YValidation;

XTest = D.XTest;
YTest = D.YTest;

fprintf('[PASS] Required dataset variables found\n');

%% ============================================================
% DATASET DIMENSIONS
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                  V5 DATASET VERIFICATION\n');
fprintf('============================================================\n');

fprintf('Training    : %d records\n',size(XTrain,2));
fprintf('Validation  : %d records\n',size(XValidation,2));
fprintf('Testing     : %d records\n',size(XTest,2));

if size(XTrain,1) ~= 72
    error('Training dataset does not contain 72 features.');
end

if size(XValidation,1) ~= 72
    error('Validation dataset does not contain 72 features.');
end

if size(XTest,1) ~= 72
    error('Testing dataset does not contain 72 features.');
end

fprintf('[PASS] Training dimensions verified\n');
fprintf('[PASS] Validation dimensions verified\n');
fprintf('[PASS] Testing dimensions verified\n');

%% ============================================================
% RECORD COUNT CHECK
%% ============================================================

totalRecords = ...
    size(XTrain,2) + ...
    size(XValidation,2) + ...
    size(XTest,2);

fprintf('\nTotal records: %d\n',totalRecords);

if totalRecords == 35040
    fprintf('[PASS] Total dataset records = 35040\n');
else
    fprintf( ...
        '[WARNING] Total records = %d, expected 35040\n', ...
        totalRecords);
end

%% ============================================================
% TARGET DIMENSIONS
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

fprintf('[PASS] Target dimensions verified\n');

%% ============================================================
% NUMERIC VALIDITY
%% ============================================================

fprintf('\nChecking numerical validity...\n');

if any(~isfinite(XTrain(:)))
    error('NaN or Inf detected in XTrain.');
end

if any(~isfinite(XValidation(:)))
    error('NaN or Inf detected in XValidation.');
end

if any(~isfinite(XTest(:)))
    error('NaN or Inf detected in XTest.');
end

if any(~isfinite(YTrain(:)))
    error('NaN or Inf detected in YTrain.');
end

if any(~isfinite(YValidation(:)))
    error('NaN or Inf detected in YValidation.');
end

if any(~isfinite(YTest(:)))
    error('NaN or Inf detected in YTest.');
end

fprintf('[PASS] No NaN/Inf values detected\n');

%% ============================================================
% NORMALIZATION CHECK
%% ============================================================

fprintf('\nChecking normalization...\n');

XTrainNorm = mapminmax( ...
    'apply', ...
    XTrain, ...
    PS);

XValidationNorm = mapminmax( ...
    'apply', ...
    XValidation, ...
    PS);

XTestNorm = mapminmax( ...
    'apply', ...
    XTest, ...
    PS);

fprintf('[PASS] Training normalization\n');
fprintf('[PASS] Validation normalization\n');
fprintf('[PASS] Testing normalization\n');

%% ============================================================
% PREDICTION
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 RUNNING V5 VERIFICATION\n');
fprintf('============================================================\n');

fprintf('\nRunning training prediction...\n');

predTrainNorm = net(XTrainNorm);

fprintf('[PASS] Training prediction completed\n');

fprintf('Running validation prediction...\n');

predValidationNorm = net(XValidationNorm);

fprintf('[PASS] Validation prediction completed\n');

fprintf('Running testing prediction...\n');

predTestNorm = net(XTestNorm);

fprintf('[PASS] Testing prediction completed\n');

%% ============================================================
% REVERSE NORMALIZATION
%% ============================================================

predTrain = mapminmax( ...
    'reverse', ...
    predTrainNorm, ...
    YPS);

predValidation = mapminmax( ...
    'reverse', ...
    predValidationNorm, ...
    YPS);

predTest = mapminmax( ...
    'reverse', ...
    predTestNorm, ...
    YPS);

%% ============================================================
% METRICS
%% ============================================================

[maeTrain,rmseTrain,mapeTrain,r2Train] = ...
    calculateMetrics(YTrain,predTrain);

[maeValidation,rmseValidation,mapeValidation,r2Validation] = ...
    calculateMetrics(YValidation,predValidation);

[maeTest,rmseTest,mapeTest,r2Test] = ...
    calculateMetrics(YTest,predTest);

%% ============================================================
% DISPLAY
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                    V5 VERIFIED PERFORMANCE\n');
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
% V4 BASELINE COMPARISON
%% ============================================================

v4MAE = 7.7514;
v4RMSE = 10.6844;
v4MAPE = 4.3719;
v4R2 = 0.9963;

maeImprovement = ...
    (v4MAE-maeTest)/v4MAE*100;

rmseImprovement = ...
    (v4RMSE-rmseTest)/v4RMSE*100;

mapeImprovement = ...
    (v4MAPE-mapeTest)/v4MAPE*100;

fprintf('\n');
fprintf('============================================================\n');
fprintf('                  V4 vs V5 COMPARISON\n');
fprintf('============================================================\n');

fprintf('\n                 V4          V5\n');
fprintf('MAE          %.4f      %.4f kW\n',v4MAE,maeTest);
fprintf('RMSE         %.4f      %.4f kW\n',v4RMSE,rmseTest);
fprintf('MAPE         %.4f      %.4f %%\n',v4MAPE,mapeTest);
fprintf('R^2          %.4f      %.4f\n',v4R2,r2Test);

fprintf('\nMAE improvement  : %.2f %%\n',maeImprovement);
fprintf('RMSE improvement : %.2f %%\n',rmseImprovement);
fprintf('MAPE improvement : %.2f %%\n',mapeImprovement);

%% ============================================================
% TARGET LEAKAGE BASIC CHECK
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                TARGET LEAKAGE CHECK\n');
fprintf('============================================================\n');

fprintf('\nChecking feature statistics...\n');

featureMin = min(XTrain,[],2);
featureMax = max(XTrain,[],2);

constantFeatures = ...
    find(abs(featureMax-featureMin) < 1e-12);

if isempty(constantFeatures)

    fprintf('[PASS] No constant features detected\n');

else

    fprintf( ...
        '[WARNING] %d constant features detected\n', ...
        numel(constantFeatures));

end

%% ============================================================
% CHECK TRAINING TARGET RELATIONSHIP
%
% Extremely high direct correlation can indicate a feature
% is effectively the target itself.
%% ============================================================

targetTrain = YTrain(:);

correlations = zeros(72,1);

for k = 1:72

    feature = XTrain(k,:)';

    if std(feature) > 0

        C = corrcoef(feature,targetTrain);

        if all(size(C) == [2 2])

            correlations(k) = C(1,2);

        end

    end

end

maxCorrelation = max(abs(correlations));

fprintf( ...
    'Maximum absolute feature-target correlation: %.6f\n', ...
    maxCorrelation);

if maxCorrelation >= 0.999999

    fprintf('\n[WARNING] Extremely high feature-target correlation detected.\n');
    fprintf('Review the corresponding V5 feature before declaring V5 final.\n');

elseif maxCorrelation >= 0.99

    fprintf('\n[WARNING] Very high feature-target correlation detected.\n');
    fprintf('Manual leakage review is recommended.\n');

else

    fprintf('[PASS] No near-perfect feature-target correlation detected\n');

end

%% ============================================================
% SAVE VERIFICATION SUMMARY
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

verificationTable = table( ...
    datasetName, ...
    MAE, ...
    RMSE, ...
    MAPE, ...
    R2);

summaryFile = fullfile( ...
    resultFolder, ...
    'ann_v5_verification_summary.csv');

writetable( ...
    verificationTable, ...
    summaryFile);

%% ============================================================
% SAVE MATLAB RESULTS
%% ============================================================

verificationResults = struct;

verificationResults.Features = 72;

verificationResults.TotalRecords = totalRecords;

verificationResults.TrainingRecords = size(XTrain,2);

verificationResults.ValidationRecords = size(XValidation,2);

verificationResults.TestingRecords = size(XTest,2);

verificationResults.TrainingMAE = maeTrain;
verificationResults.TrainingRMSE = rmseTrain;
verificationResults.TrainingMAPE = mapeTrain;
verificationResults.TrainingR2 = r2Train;

verificationResults.ValidationMAE = maeValidation;
verificationResults.ValidationRMSE = rmseValidation;
verificationResults.ValidationMAPE = mapeValidation;
verificationResults.ValidationR2 = r2Validation;

verificationResults.TestMAE = maeTest;
verificationResults.TestRMSE = rmseTest;
verificationResults.TestMAPE = mapeTest;
verificationResults.TestR2 = r2Test;

verificationResults.V4TestMAE = v4MAE;
verificationResults.V4TestRMSE = v4RMSE;
verificationResults.V4TestMAPE = v4MAPE;
verificationResults.V4TestR2 = v4R2;

verificationResults.MAEImprovementPercent = maeImprovement;

verificationResults.RMSEImprovementPercent = rmseImprovement;

verificationResults.MAPEImprovementPercent = mapeImprovement;

verificationResults.MaxFeatureTargetCorrelation = ...
    maxCorrelation;

save( ...
    fullfile( ...
    resultFolder, ...
    'ann_v5_verification_results.mat'), ...
    'verificationResults');

%% ============================================================
% ACTUAL VS PREDICTED
%% ============================================================

figure( ...
    'Name','ANN V5 Verification', ...
    'Color','w');

plot(YTest, ...
    'LineWidth',1.2);

hold on;

plot(predTest, ...
    'LineWidth',1.2);

hold off;

grid on;

xlabel('Testing Sample');

ylabel('Load (kW)');

title( ...
    sprintf( ...
    'ANN V5 Verification | Test R^2 = %.4f', ...
    r2Test));

legend( ...
    'Actual', ...
    'Predicted', ...
    'Location','best');

saveas( ...
    gcf, ...
    fullfile( ...
    resultFolder, ...
    'ann_v5_verification_actual_vs_predicted.png'));

%% ============================================================
% FINAL
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('              ANN V5 MODEL VERIFICATION FINISHED\n');
fprintf('============================================================\n');

fprintf('\nGenerated files:\n');
fprintf('1. ann_v5_verification_summary.csv\n');
fprintf('2. ann_v5_verification_results.mat\n');
fprintf('3. ann_v5_verification_actual_vs_predicted.png\n');

fprintf('\nResults folder:\n');
fprintf('%s\n',resultFolder);

fprintf('\n============================================================\n');
fprintf('             REVIEW THE LEAKAGE CHECK RESULT\n');
fprintf('============================================================\n\n');

end


%% ============================================================
% METRICS FUNCTION
%% ============================================================

function [MAE,RMSE,MAPE,R2] = calculateMetrics(actual,predicted)

actual = actual(:);
predicted = predicted(:);

err = actual-predicted;

MAE = mean(abs(err));

RMSE = sqrt(mean(err.^2));

valid = abs(actual) > 1e-6;

MAPE = mean( ...
    abs(err(valid))./ ...
    abs(actual(valid))) * 100;

SSres = sum(err.^2);

SStot = sum( ...
    (actual-mean(actual)).^2);

if SStot == 0

    R2 = NaN;

else

    R2 = 1-(SSres/SStot);

end

end