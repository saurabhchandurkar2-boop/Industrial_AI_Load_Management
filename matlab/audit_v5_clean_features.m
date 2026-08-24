function audit_v5_clean_features
%% ============================================================
% ANN V5 CLEAN FEATURE AUDIT
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
%
% Purpose:
% - Identify highly correlated V5 CLEAN features
% - Check whether features are derived from activePower
% - Check direct mathematical relationships
% - Separate legitimate measurements from target-derived features
% - Produce a final leakage-risk report
%
% IMPORTANT:
% This script does NOT modify any model or dataset.
%% ============================================================

clc;

fprintf('\n');
fprintf('============================================================\n');
fprintf('             ANN V5 CLEAN FEATURE AUDIT\n');
fprintf('============================================================\n\n');

%% ============================================================
% PROJECT PATHS
%% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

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
% LOAD DATASET
%% ============================================================

fprintf('Loading ANN V5 CLEAN dataset...\n');

if ~isfile(datasetFile)
    error('Dataset not found:\n%s',datasetFile);
end

D = load(datasetFile);

fprintf('[PASS] Clean V5 dataset loaded\n');

%% ============================================================
% REQUIRED VARIABLES
%% ============================================================

requiredVariables = { ...
    'XTrain', ...
    'YTrain', ...
    'XValidation', ...
    'YValidation', ...
    'XTest', ...
    'YTest', ...
    'featureTable'};

for i = 1:numel(requiredVariables)

    if ~isfield(D,requiredVariables{i})

        error( ...
            'Required variable "%s" not found.', ...
            requiredVariables{i});

    end

end

fprintf('[PASS] Required variables found\n');

%% ============================================================
% COMBINE DATA
%% ============================================================

X = [ ...
    D.XTrain, ...
    D.XValidation, ...
    D.XTest];

Y = [ ...
    D.YTrain, ...
    D.YValidation, ...
    D.YTest];

fprintf('\nTotal records : %d\n',size(X,2));
fprintf('Total features: %d\n',size(X,1));

%% ============================================================
% FEATURE NAMES
%% ============================================================

featureCount = size(X,1);

featureNames = D.featureTable.FeatureName;

if numel(featureNames) ~= featureCount

    error( ...
        'Feature table contains %d names but dataset contains %d features.', ...
        numel(featureNames), ...
        featureCount);

end

%% ============================================================
% CORRELATION ANALYSIS
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('          FEATURE-TARGET CORRELATION AUDIT\n');
fprintf('============================================================\n');

correlations = zeros(featureCount,1);

for i = 1:featureCount

    correlations(i) = corr( ...
        X(i,:)', ...
        Y(:), ...
        'Rows','complete');

end

absoluteCorrelation = abs(correlations);

[maxCorrelation,maxIndex] = max(absoluteCorrelation);

fprintf('\nHighest correlation:\n');
fprintf('%s = %+0.6f\n', ...
    featureNames{maxIndex}, ...
    correlations(maxIndex));

%% ============================================================
% TOP 15 FEATURES
%% ============================================================

[~,sortIndex] = ...
    sort(absoluteCorrelation,'descend');

topCount = min(15,featureCount);

fprintf('\n');
fprintf('============================================================\n');
fprintf('             TOP 15 CORRELATED FEATURES\n');
fprintf('============================================================\n');

fprintf('\n');
fprintf('%-6s %-38s %-15s\n', ...
    'Rank','Feature','Correlation');

fprintf('------------------------------------------------------------\n');

for r = 1:topCount

    idx = sortIndex(r);

    fprintf( ...
        '%-6d %-38s %+0.6f\n', ...
        r, ...
        featureNames{idx}, ...
        correlations(idx));

end

%% ============================================================
% HIGH CORRELATION FEATURES
%% ============================================================

highThreshold = 0.99;

highMask = absoluteCorrelation >= highThreshold;

highIndices = find(highMask);

fprintf('\n');
fprintf('============================================================\n');
fprintf('          FEATURES WITH |CORRELATION| >= 0.99\n');
fprintf('============================================================\n');

if isempty(highIndices)

    fprintf('\n[PASS] No features exceed the 0.99 threshold.\n');

else

    fprintf('\n');

    for i = 1:numel(highIndices)

        idx = highIndices(i);

        fprintf( ...
            '%-5d %-38s %+0.6f\n', ...
            idx, ...
            featureNames{idx}, ...
            correlations(idx));

    end

end

%% ============================================================
% FEATURE CLASSIFICATION
%
% We classify features based on their names.
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('              FEATURE SOURCE CLASSIFICATION\n');
fprintf('============================================================\n');

for i = 1:numel(highIndices)

    idx = highIndices(i);

    name = lower(featureNames{idx});

    if contains(name,'lag')

        sourceType = ...
            'Historical load feature';

    elseif contains(name,'mean') || ...
           contains(name,'max') || ...
           contains(name,'min') || ...
           contains(name,'std') || ...
           contains(name,'deviation') || ...
           contains(name,'volatility')

        sourceType = ...
            'Statistical / historical feature';

    elseif contains(name,'averagecurrent')

        sourceType = ...
            'Direct electrical measurement';

    elseif contains(name,'averagevoltage')

        sourceType = ...
            'Direct electrical measurement';

    elseif contains(name,'current')

        sourceType = ...
            'Electrical measurement';

    elseif contains(name,'voltage')

        sourceType = ...
            'Electrical measurement';

    elseif contains(name,'load')

        sourceType = ...
            'Load-related feature';

    elseif contains(name,'power')

        sourceType = ...
            'Power-related feature';

    else

        sourceType = ...
            'Derived / other feature';

    end

    fprintf( ...
        '%-38s -> %s\n', ...
        featureNames{idx}, ...
        sourceType);

end

%% ============================================================
% CHECK DIRECT TARGET EQUALITY
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('             DIRECT TARGET MATCH CHECK\n');
fprintf('============================================================\n');

directMatch = false(featureCount,1);

for i = 1:featureCount

    directMatch(i) = ...
        isequal(X(i,:),Y);

end

directMatchIndices = find(directMatch);

if isempty(directMatchIndices)

    fprintf('\n[PASS] No feature is exactly equal to target.\n');

else

    fprintf('\n[WARNING] Direct target match detected:\n');

    for i = 1:numel(directMatchIndices)

        idx = directMatchIndices(i);

        fprintf( ...
            '%d - %s\n', ...
            idx, ...
            featureNames{idx});

    end

end

%% ============================================================
% CHECK LINEAR FIT
%
% A high correlation can still be legitimate.
% We calculate R^2 for every feature.
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('             LINEAR RELATIONSHIP ANALYSIS\n');
fprintf('============================================================\n');

linearR2 = zeros(featureCount,1);

for i = 1:featureCount

    x = X(i,:)';
    y = Y(:);

    valid = ...
        isfinite(x) & ...
        isfinite(y);

    x = x(valid);
    y = y(valid);

    if numel(x) < 2

        linearR2(i) = NaN;

    else

        p = polyfit(x,y,1);

        yFit = polyval(p,x);

        SSres = sum((y-yFit).^2);

        SStot = sum((y-mean(y)).^2);

        if SStot > 0

            linearR2(i) = ...
                1-(SSres/SStot);

        else

            linearR2(i) = NaN;

        end

    end

end

[maxR2,maxR2Index] = max(linearR2);

fprintf('\nHighest linear R^2:\n');
fprintf('%s = %.8f\n', ...
    featureNames{maxR2Index}, ...
    maxR2);

%% ============================================================
% FEATURE VARIANCE CHECK
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                FEATURE VARIANCE CHECK\n');
fprintf('============================================================\n');

featureStd = std(X,0,2);

constantFeatures = ...
    find(featureStd < 1e-12);

if isempty(constantFeatures)

    fprintf('\n[PASS] No constant features detected.\n');

else

    fprintf('\n[WARNING] Constant features detected:\n');

    for i = 1:numel(constantFeatures)

        idx = constantFeatures(i);

        fprintf( ...
            '%d - %s\n', ...
            idx, ...
            featureNames{idx});

    end

end

%% ============================================================
% SPECIFIC CHECK: AVERAGE CURRENT
%
% This is important because averageCurrent had ~0.999 correlation.
%% ============================================================

averageCurrentIndex = ...
    find(strcmpi(featureNames,'averageCurrent'),1);

if ~isempty(averageCurrentIndex)

    averageCurrent = ...
        X(averageCurrentIndex,:)';

    target = Y(:);

    fprintf('\n');
    fprintf('============================================================\n');
    fprintf('             AVERAGE CURRENT ANALYSIS\n');
    fprintf('============================================================\n');

    r = corr( ...
        averageCurrent, ...
        target, ...
        'Rows','complete');

    p = polyfit(averageCurrent,target,1);

    predictedFromCurrent = ...
        polyval(p,averageCurrent);

    residual = ...
        target-predictedFromCurrent;

    R2current = ...
        1-(sum(residual.^2) / ...
        sum((target-mean(target)).^2));

    fprintf('\nCorrelation : %.8f\n',r);
    fprintf('Linear R^2  : %.8f\n',R2current);
    fprintf('Slope       : %.8f\n',p(1));
    fprintf('Intercept   : %.8f\n',p(2));

    fprintf('\nAverage current is an electrical measurement.\n');
    fprintf('High correlation alone does NOT prove leakage.\n');

end

%% ============================================================
% SAVE AUDIT TABLE
%% ============================================================

auditTable = table( ...
    (1:featureCount)', ...
    featureNames, ...
    correlations, ...
    absoluteCorrelation, ...
    linearR2, ...
    featureStd, ...
    directMatch, ...
    'VariableNames', ...
    {'FeatureNumber', ...
     'FeatureName', ...
     'Correlation', ...
     'AbsoluteCorrelation', ...
     'LinearR2', ...
     'StandardDeviation', ...
     'DirectTargetMatch'});

auditTable = ...
    sortrows( ...
    auditTable, ...
    'AbsoluteCorrelation', ...
    'descend');

auditFile = fullfile( ...
    resultsFolder, ...
    'ann_v5_clean_feature_audit.csv');

writetable(auditTable,auditFile);

fprintf('\n[PASS] Feature audit CSV saved\n');

%% ============================================================
% SAVE MAT FILE
%% ============================================================

matFile = fullfile( ...
    resultsFolder, ...
    'ann_v5_clean_feature_audit.mat');

save( ...
    matFile, ...
    'auditTable', ...
    'correlations', ...
    'absoluteCorrelation', ...
    'linearR2', ...
    'featureStd', ...
    'directMatch', ...
    '-v7.3');

fprintf('[PASS] Feature audit MAT saved\n');

%% ============================================================
% FINAL RISK ASSESSMENT
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 LEAKAGE RISK ASSESSMENT\n');
fprintf('============================================================\n');

if ~isempty(directMatchIndices)

    fprintf('\n[HIGH RISK]\n');
    fprintf('A feature directly matches the target.\n');
    fprintf('The model should NOT be promoted to final use.\n');

elseif maxCorrelation >= 0.999

    fprintf('\n[REVIEW REQUIRED]\n');
    fprintf('Very high feature-target correlation detected.\n');
    fprintf('No direct target match was found.\n');
    fprintf('Review the high-correlation features before final deployment.\n');

elseif maxCorrelation >= 0.99

    fprintf('\n[MODERATE REVIEW]\n');
    fprintf('Some features have high target correlation.\n');
    fprintf('No direct target match was found.\n');

else

    fprintf('\n[LOW RISK]\n');
    fprintf('No unusually high feature-target correlation detected.\n');

end

%% ============================================================
% FINAL OUTPUT
%% ============================================================

fprintf('\n');
fprintf('============================================================\n');
fprintf('             FEATURE AUDIT FINISHED\n');
fprintf('============================================================\n');

fprintf('\nGenerated files:\n');
fprintf('1. ann_v5_clean_feature_audit.csv\n');
fprintf('2. ann_v5_clean_feature_audit.mat\n');

fprintf('\nResults folder:\n');
fprintf('%s\n',resultsFolder);

fprintf('\n============================================================\n');
fprintf('        SEND THE COMPLETE MATLAB OUTPUT FOR REVIEW\n');
fprintf('============================================================\n\n');

end