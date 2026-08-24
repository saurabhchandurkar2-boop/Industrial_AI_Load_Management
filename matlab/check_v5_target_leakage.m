function check_v5_target_leakage
%% ============================================================
% ANN V5 TARGET LEAKAGE INVESTIGATION
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
%
% Purpose:
% Identify whether any V5 feature directly or indirectly contains
% information derived from the target activePower.
%
% IMPORTANT:
% This script DOES NOT modify the V5 dataset or model.
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('             ANN V5 TARGET LEAKAGE INVESTIGATION\n');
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

resultFolder = fullfile( ...
    projectRoot, ...
    'results', ...
    'ann_v5_verification');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

%% ============================================================
% LOAD DATASET
%% ============================================================

fprintf('Loading ANN V5 dataset...\n');

D = load(datasetFile);

X = D.XTrain;
Y = D.YTrain(:);

featureTable = D.featureTable;

fprintf('[PASS] ANN V5 dataset loaded\n');
fprintf('[PASS] Training matrix: %d x %d\n',size(X,1),size(X,2));
fprintf('[PASS] Target vector: %d samples\n',numel(Y));

%% ============================================================
% FEATURE NAMES
%% ============================================================

featureNames = cell(72,1);

for k = 1:72

    featureNames{k} = ...
        featureTable.FeatureName{k};

end

%% ============================================================
% CORRELATION
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('             FEATURE-TARGET CORRELATION\n');
fprintf('============================================================\n');

correlation = zeros(72,1);

for k = 1:72

    x = X(k,:)';

    if std(x) > 0

        C = corrcoef(x,Y);

        correlation(k) = C(1,2);

    else

        correlation(k) = NaN;

    end

end

absoluteCorrelation = abs(correlation);

[sortedCorrelation,order] = ...
    sort(absoluteCorrelation,'descend');

fprintf('\n');
fprintf('%-5s %-40s %-15s\n', ...
    'Rank','Feature','Correlation');

fprintf('%s\n',repmat('-',1,65));

for k = 1:72

    idx = order(k);

    fprintf( ...
        '%-5d %-40s %+.6f\n', ...
        k, ...
        featureNames{idx}, ...
        correlation(idx));

end

%% ============================================================
% TARGET STATISTICS
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                  TARGET STATISTICS\n');
fprintf('============================================================\n');

fprintf('Target minimum : %.4f kW\n',min(Y));
fprintf('Target maximum : %.4f kW\n',max(Y));
fprintf('Target mean    : %.4f kW\n',mean(Y));
fprintf('Target std     : %.4f kW\n',std(Y));

%% ============================================================
% DIRECT EQUALITY TEST
%
% This is the most important basic test.
% If a feature equals the target, it is direct leakage.
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                  DIRECT LEAKAGE TEST\n');
fprintf('============================================================\n');

directLeakage = false(72,1);
differenceRMS = zeros(72,1);

for k = 1:72

    feature = X(k,:)';

    difference = feature-Y;

    differenceRMS(k) = sqrt(mean(difference.^2));

    if max(abs(difference)) < 1e-10

        directLeakage(k) = true;

    end

end

directIndices = find(directLeakage);

if isempty(directIndices)

    fprintf('[PASS] No feature is identical to the target\n');

else

    fprintf('[FAIL] DIRECT TARGET LEAKAGE FOUND\n\n');

    for k = 1:numel(directIndices)

        idx = directIndices(k);

        fprintf( ...
            'Feature %d = %s\n', ...
            idx, ...
            featureNames{idx});

    end

end

%% ============================================================
% LINEAR TRANSFORMATION TEST
%
% Checks whether:
%
% target ≈ a * feature + b
%
% This catches features that are essentially a scaled or shifted
% copy of the target.
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('              LINEAR TRANSFORMATION TEST\n');
fprintf('============================================================\n');

linearR2 = zeros(72,1);

for k = 1:72

    x = X(k,:)';

    if std(x) == 0

        linearR2(k) = NaN;

        continue;

    end

    A = [x ones(size(x))];

    coefficients = A\Y;

    prediction = A*coefficients;

    SSres = sum((Y-prediction).^2);

    SStot = sum((Y-mean(Y)).^2);

    linearR2(k) = ...
        1-(SSres/SStot);

end

[sortedR2,orderR2] = ...
    sort(linearR2,'descend');

fprintf('\nTop 10 linear relationships:\n\n');

fprintf('%-5s %-40s %-15s\n', ...
    'Rank','Feature','Linear R^2');

fprintf('%s\n',repmat('-',1,65));

for k = 1:10

    idx = orderR2(k);

    fprintf( ...
        '%-5d %-40s %.8f\n', ...
        k, ...
        featureNames{idx}, ...
        linearR2(idx));

end

%% ============================================================
% ROLLING / CURRENT LOAD FEATURE CHECK
%
% Features containing "load" or "current" deserve special review.
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('             LOAD / CURRENT FEATURE REVIEW\n');
fprintf('============================================================\n');

for k = 1:72

    name = lower(featureNames{k});

    if contains(name,'load') || ...
            contains(name,'current') || ...
            contains(name,'power')

        fprintf( ...
            '%2d  %-40s Corr = %+.6f | Linear R^2 = %.6f\n', ...
            k, ...
            featureNames{k}, ...
            correlation(k), ...
            linearR2(k));

    end

end

%% ============================================================
% BASIC LEAKAGE CLASSIFICATION
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 LEAKAGE ASSESSMENT\n');
fprintf('============================================================\n');

highCorrelation = ...
    find(absoluteCorrelation >= 0.99);

highLinearR2 = ...
    find(linearR2 >= 0.99);

if ~isempty(directIndices)

    fprintf('\n[FAIL] Direct target leakage detected.\n');
    fprintf('V5 MUST NOT be considered final.\n');

elseif any(linearR2 >= 0.999999)

    fprintf('\n[WARNING] Feature is almost a mathematical copy of target.\n');
    fprintf('Manual feature-generation review REQUIRED.\n');

elseif ~isempty(highCorrelation)

    fprintf('\n[WARNING] Highly correlated features detected.\n');
    fprintf('Correlation alone does NOT prove leakage.\n');
    fprintf('Physical and temporal feature relationships must be reviewed.\n');

else

    fprintf('\n[PASS] No obvious target leakage detected by basic tests.\n');

end

%% ============================================================
% SAVE RESULTS
%% ============================================================

leakageTable = table( ...
    (1:72)', ...
    featureNames, ...
    correlation, ...
    absoluteCorrelation, ...
    linearR2, ...
    differenceRMS, ...
    directLeakage, ...
    'VariableNames', ...
    {'FeatureNumber', ...
     'FeatureName', ...
     'Correlation', ...
     'AbsoluteCorrelation', ...
     'LinearR2', ...
     'DifferenceRMS', ...
     'DirectTargetMatch'});

leakageTable = sortrows( ...
    leakageTable, ...
    'AbsoluteCorrelation', ...
    'descend');

outputFile = fullfile( ...
    resultFolder, ...
    'ann_v5_target_leakage_analysis.csv');

writetable( ...
    leakageTable, ...
    outputFile);

%% ============================================================
% SAVE MAT FILE
%% ============================================================

leakageResults = struct;

leakageResults.FeatureNames = featureNames;

leakageResults.Correlation = correlation;

leakageResults.AbsoluteCorrelation = ...
    absoluteCorrelation;

leakageResults.LinearR2 = linearR2;

leakageResults.DifferenceRMS = ...
    differenceRMS;

leakageResults.DirectLeakage = ...
    directLeakage;

leakageResults.HighCorrelationFeatures = ...
    highCorrelation;

leakageResults.HighLinearR2Features = ...
    highLinearR2;

save( ...
    fullfile( ...
    resultFolder, ...
    'ann_v5_target_leakage_analysis.mat'), ...
    'leakageResults');

%% ============================================================
% FINAL OUTPUT
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('             LEAKAGE INVESTIGATION FINISHED\n');
fprintf('============================================================\n');

fprintf('\nGenerated files:\n');

fprintf('1. ann_v5_target_leakage_analysis.csv\n');
fprintf('2. ann_v5_target_leakage_analysis.mat\n');

fprintf('\nResults folder:\n');
fprintf('%s\n',resultFolder);

fprintf('\n============================================================\n');
fprintf('                 IMPORTANT RESULTS\n');
fprintf('============================================================\n');

fprintf('\nHighest correlation feature:\n');

idx = order(1);

fprintf( ...
    '%s = %.6f\n', ...
    featureNames{idx}, ...
    correlation(idx));

fprintf('\nHighest linear R^2 feature:\n');

idx2 = orderR2(1);

fprintf( ...
    '%s = %.8f\n', ...
    featureNames{idx2}, ...
    linearR2(idx2));

fprintf('\nDirect target matches: %d\n', ...
    numel(directIndices));

fprintf('\n============================================================\n\n');

end