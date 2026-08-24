function check_v5_feature_correlation
%% ============================================================
% CHECK ANN V5 FEATURE-TARGET CORRELATION
%% ============================================================

clc;

projectRoot = fileparts(fileparts(mfilename('fullpath')));

datasetFile = fullfile( ...
    projectRoot, ...
    'data', ...
    'processed', ...
    'ann_dataset_v5.mat');

fprintf('\n');
fprintf('============================================================\n');
fprintf('          ANN V5 FEATURE CORRELATION ANALYSIS\n');
fprintf('============================================================\n\n');

D = load(datasetFile);

X = D.XTrain;
Y = D.YTrain(:);

%% ------------------------------------------------------------
% FEATURE NAMES
%% ------------------------------------------------------------

if isfield(D,'featureTable')

    FT = D.featureTable;

    if istable(FT)

        featureNames = FT.Properties.VariableNames;

        if numel(featureNames) == 72
            fprintf('[PASS] Feature names found from featureTable\n');
        else
            featureNames = ...
                arrayfun(@(x)sprintf('Feature_%02d',x), ...
                1:72,'UniformOutput',false);
        end

    else

        featureNames = ...
            arrayfun(@(x)sprintf('Feature_%02d',x), ...
            1:72,'UniformOutput',false);

    end

else

    featureNames = ...
        arrayfun(@(x)sprintf('Feature_%02d',x), ...
        1:72,'UniformOutput',false);

end

%% ------------------------------------------------------------
% CORRELATION
%% ------------------------------------------------------------

correlations = zeros(72,1);

for k = 1:72

    x = X(k,:)';

    if std(x) > 0

        C = corrcoef(x,Y);

        correlations(k) = C(1,2);

    else

        correlations(k) = NaN;

    end

end

absoluteCorrelation = abs(correlations);

%% ------------------------------------------------------------
% SORT
%% ------------------------------------------------------------

[sortedCorrelation,order] = ...
    sort(absoluteCorrelation,'descend');

%% ------------------------------------------------------------
% DISPLAY TOP FEATURES
%% ------------------------------------------------------------

fprintf('\n');
fprintf('============================================================\n');
fprintf('       TOP 15 FEATURE-TARGET CORRELATIONS\n');
fprintf('============================================================\n\n');

fprintf('%-5s %-45s %-15s\n', ...
    'Rank','Feature','Correlation');

fprintf('%s\n',repmat('-',1,70));

for i = 1:min(15,72)

    idx = order(i);

    fprintf( ...
        '%-5d %-45s %+.6f\n', ...
        i, ...
        featureNames{idx}, ...
        correlations(idx));

end

%% ------------------------------------------------------------
% VERY HIGH CORRELATION FEATURES
%% ------------------------------------------------------------

fprintf('\n');
fprintf('============================================================\n');
fprintf('             HIGH CORRELATION FEATURES\n');
fprintf('============================================================\n');

highMask = absoluteCorrelation >= 0.99;

highIndices = find(highMask);

if isempty(highIndices)

    fprintf('[PASS] No feature has correlation >= 0.99\n');

else

    fprintf('\nFeatures with |correlation| >= 0.99:\n\n');

    for i = 1:numel(highIndices)

        idx = highIndices(i);

        fprintf( ...
            '%-45s %+.6f\n', ...
            featureNames{idx}, ...
            correlations(idx));

    end

end

%% ------------------------------------------------------------
% SAVE RESULTS
%% ------------------------------------------------------------

correlationTable = table( ...
    featureNames(:), ...
    correlations, ...
    absoluteCorrelation, ...
    'VariableNames', ...
    {'Feature','Correlation','AbsoluteCorrelation'});

correlationTable = sortrows( ...
    correlationTable, ...
    'AbsoluteCorrelation', ...
    'descend');

resultFolder = fullfile( ...
    projectRoot, ...
    'results', ...
    'ann_v5_verification');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

resultFile = fullfile( ...
    resultFolder, ...
    'ann_v5_feature_correlation.csv');

writetable( ...
    correlationTable, ...
    resultFile);

fprintf('\n');
fprintf('Results saved:\n');
fprintf('%s\n',resultFile);

fprintf('\n');
fprintf('============================================================\n');
fprintf('              CORRELATION ANALYSIS FINISHED\n');
fprintf('============================================================\n\n');

end