
function test_ann_v6_forecast_performance

clc;
close all;

fprintf('\n');
fprintf('============================================================\n');
fprintf('       ANN V6 15-MINUTE FORECAST PERFORMANCE TEST\n');
fprintf('============================================================\n\n');

projectRoot = fileparts(fileparts(mfilename('fullpath')));

modelFile = fullfile(projectRoot,'models', ...
    'industrial_load_ann_v6_forecast.mat');

datasetFile = fullfile(projectRoot,'data','processed', ...
    'ann_dataset_v6_forecast.mat');

resultsFolder = fullfile(projectRoot,'results', ...
    'ann_v6_forecast_performance_test');

if ~exist(resultsFolder,'dir')
    mkdir(resultsFolder);
end

fprintf('Checking required files...\n');

if ~isfile(modelFile)
    error('ANN V6 model not found.');
end

fprintf('[PASS] ANN V6 model found\n');

if ~isfile(datasetFile)
    error('ANN V6 dataset not found.');
end

fprintf('[PASS] ANN V6 dataset found\n');

fprintf('\nLoading ANN V6 model...\n');

M = load(modelFile);

if ~isfield(M,'net')
    error('Variable net not found.');
end

if ~isfield(M,'PS')
    error('Variable PS not found.');
end

if ~isfield(M,'YPS')
    error('Variable YPS not found.');
end

net = M.net;
PS = M.PS;
YPS = M.YPS;

fprintf('[PASS] net found\n');
fprintf('[PASS] PS found\n');
fprintf('[PASS] YPS found\n');

inputFeatures = net.inputs{1}.size;

fprintf('\nANN input features: %d\n',inputFeatures);

if inputFeatures ~= 72
    error('Expected 72 features but found %d.',inputFeatures);
end

fprintf('[PASS] Exactly 72 features confirmed\n');

fprintf('\nLoading V6 forecast dataset...\n');

D = load(datasetFile);

requiredVariables = { ...
    'XTrain','YTrain', ...
    'XValidation','YValidation', ...
    'XTest','YTest'};

for k = 1:numel(requiredVariables)

    if ~isfield(D,requiredVariables{k})
        error('Missing variable: %s',requiredVariables{k});
    end

end

fprintf('[PASS] Required dataset variables found\n');

XTest = D.XTest;
YTest = D.YTest(:);

fprintf('\n');
fprintf('============================================================\n');
fprintf('                    TEST DATA\n');
fprintf('============================================================\n');

fprintf('Test records  : %d\n',size(XTest,2));
fprintf('Input features: %d\n',size(XTest,1));

if size(XTest,1) ~= 72
    error('Test dataset does not contain 72 features.');
end

if size(XTest,2) ~= numel(YTest)
    error('Test input and target dimensions do not match.');
end

fprintf('[PASS] Test dimensions verified\n');

fprintf('\nChecking numerical validity...\n');

if any(~isfinite(XTest(:)))
    error('NaN or Inf detected in XTest.');
end

if any(~isfinite(YTest))
    error('NaN or Inf detected in YTest.');
end

fprintf('[PASS] No NaN or Inf values detected\n');

fprintf('\n');
fprintf('============================================================\n');
fprintf('             APPLYING INPUT NORMALIZATION\n');
fprintf('============================================================\n');

XTestNormalized = mapminmax('apply',XTest,PS);

fprintf('[PASS] Input normalization applied\n');

fprintf('\nGenerating 15-minute-ahead forecasts...\n');

YTestNormalized = net(XTestNormalized);

fprintf('[PASS] Forecast generation completed\n');

fprintf('Denormalizing predictions...\n');

YTestPred = mapminmax('reverse',YTestNormalized,YPS);

YTestPred = YTestPred(:);

fprintf('[PASS] Predictions converted to kW\n');

errorValue = YTestPred - YTest;

MAE = mean(abs(errorValue));

RMSE = sqrt(mean(errorValue.^2));

safeActual = YTest;
safeActual(abs(safeActual) < 1e-6) = 1e-6;

MAPE = mean(abs(errorValue)./abs(safeActual))*100;

SSres = sum((YTest-YTestPred).^2);

SStot = sum((YTest-mean(YTest)).^2);

R2 = 1-(SSres/SStot);

bias = mean(errorValue);

maxAbsoluteError = max(abs(errorValue));

fprintf('\n');
fprintf('============================================================\n');
fprintf('              V6 TEST PERFORMANCE\n');
fprintf('============================================================\n');

fprintf('\nMAE  : %.4f kW\n',MAE);
fprintf('RMSE : %.4f kW\n',RMSE);
fprintf('MAPE : %.4f %%\n',MAPE);
fprintf('R2   : %.4f\n',R2);
fprintf('Bias : %.4f kW\n',bias);
fprintf('Max Error : %.4f kW\n',maxAbsoluteError);

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 LOAD CONDITION TEST\n');
fprintf('============================================================\n');

lowThreshold = prctile(YTest,33.3333);
highThreshold = prctile(YTest,66.6667);

lowMask = YTest < lowThreshold;

mediumMask = ...
    YTest >= lowThreshold & ...
    YTest <= highThreshold;

highMask = YTest > highThreshold;

lowMAE = mean(abs(YTestPred(lowMask)-YTest(lowMask)));

mediumMAE = mean(abs( ...
    YTestPred(mediumMask)-YTest(mediumMask)));

highMAE = mean(abs( ...
    YTestPred(highMask)-YTest(highMask)));

fprintf('\nLow load MAE    : %.4f kW\n',lowMAE);
fprintf('Medium load MAE : %.4f kW\n',mediumMAE);
fprintf('High load MAE   : %.4f kW\n',highMAE);

fprintf('\n');
fprintf('============================================================\n');
fprintf('                   PEAK LOAD TEST\n');
fprintf('============================================================\n');

peakThreshold = prctile(YTest,90);

peakMask = YTest >= peakThreshold;

peakMAE = mean(abs( ...
    YTestPred(peakMask)-YTest(peakMask)));

peakRMSE = sqrt(mean( ...
    (YTestPred(peakMask)-YTest(peakMask)).^2));

fprintf('\n90th percentile : %.4f kW\n',peakThreshold);
fprintf('Peak records    : %d\n',sum(peakMask));
fprintf('Peak MAE        : %.4f kW\n',peakMAE);
fprintf('Peak RMSE       : %.4f kW\n',peakRMSE);

fprintf('\n');
fprintf('============================================================\n');
fprintf('                 PERFORMANCE ASSESSMENT\n');
fprintf('============================================================\n');

passMAE = MAE <= 10;
passMAPE = MAPE <= 5;
passR2 = R2 >= 0.99;

if passMAE
    fprintf('[PASS] MAE <= 10 kW\n');
else
    fprintf('[REVIEW] MAE > 10 kW\n');
end

if passMAPE
    fprintf('[PASS] MAPE <= 5 %%\n');
else
    fprintf('[REVIEW] MAPE > 5 %%\n');
end

if passR2
    fprintf('[PASS] R2 >= 0.99\n');
else
    fprintf('[REVIEW] R2 < 0.99\n');
end

performancePass = passMAE && passMAPE && passR2;

if performancePass
    fprintf('\n[PASS] ANN V6 meets project performance criteria.\n');
else
    fprintf('\n[REVIEW] ANN V6 requires investigation.\n');
end

summaryFile = fullfile(resultsFolder, ...
    'ann_v6_forecast_performance_test_summary.csv');

summaryTable = table( ...
    MAE,RMSE,MAPE,R2,bias,maxAbsoluteError, ...
    lowMAE,mediumMAE,highMAE, ...
    peakMAE,peakRMSE,performancePass, ...
    'VariableNames',{ ...
    'MAE_kW', ...
    'RMSE_kW', ...
    'MAPE_percent', ...
    'R2', ...
    'MeanBias_kW', ...
    'MaximumError_kW', ...
    'LowLoadMAE_kW', ...
    'MediumLoadMAE_kW', ...
    'HighLoadMAE_kW', ...
    'PeakLoadMAE_kW', ...
    'PeakLoadRMSE_kW', ...
    'PerformancePass'});

writetable(summaryTable,summaryFile);

fprintf('\n[PASS] Performance summary saved\n');

resultsFile = fullfile(resultsFolder, ...
    'ann_v6_forecast_performance_test_results.mat');

save(resultsFile, ...
    'YTest', ...
    'YTestPred', ...
    'errorValue', ...
    'MAE', ...
    'RMSE', ...
    'MAPE', ...
    'R2', ...
    'bias', ...
    'maxAbsoluteError', ...
    'lowThreshold', ...
    'highThreshold', ...
    'lowMAE', ...
    'mediumMAE', ...
    'highMAE', ...
    'peakThreshold', ...
    'peakMAE', ...
    'peakRMSE', ...
    'performancePass');

fprintf('[PASS] Detailed results saved\n');

fprintf('\nGenerating actual vs predicted graph...\n');

figure('Visible','off');

plot(YTest,'LineWidth',1);
hold on;
plot(YTestPred,'LineWidth',1);

grid on;

xlabel('Test Sample');
ylabel('Active Power (kW)');

title('ANN V6 15-Minute Forecast');

legend('Actual T+15 Load', ...
    'Predicted T+15 Load', ...
    'Location','best');

graphFile = fullfile(resultsFolder, ...
    'ann_v6_forecast_performance_test.png');

saveas(gcf,graphFile);

close(gcf);

fprintf('[PASS] Performance graph saved\n');

fprintf('\nGenerating error distribution graph...\n');

figure('Visible','off');

histogram(errorValue,40);

grid on;

xlabel('Prediction Error (kW)');
ylabel('Frequency');

title('ANN V6 Forecast Error Distribution');

errorGraphFile = fullfile(resultsFolder, ...
    'ann_v6_forecast_error_distribution_test.png');

saveas(gcf,errorGraphFile);

close(gcf);

fprintf('[PASS] Error distribution graph saved\n');

fprintf('\n');
fprintf('============================================================\n');
fprintf('       ANN V6 PERFORMANCE TEST FINISHED\n');
fprintf('============================================================\n');

fprintf('\nFINAL RESULTS\n');

fprintf('MAE  : %.4f kW\n',MAE);
fprintf('RMSE : %.4f kW\n',RMSE);
fprintf('MAPE : %.4f %%\n',MAPE);
fprintf('R2   : %.4f\n',R2);

fprintf('\nForecast horizon: 15 minutes\n');

fprintf('\nResults folder:\n');
fprintf('%s\n',resultsFolder);

fprintf('\n============================================================\n');

if performancePass
    fprintf('       ANN V6 PERFORMANCE TEST PASSED\n');
else
    fprintf('       ANN V6 PERFORMANCE TEST REQUIRES REVIEW\n');
end

fprintf('============================================================\n\n');

end

