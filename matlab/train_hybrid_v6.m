function model = train_hybrid_v6(varargin)
%TRAIN_HYBRID_V6  Hybrid 15-min load forecaster + peak-alert operating point.
%
%   model = train_hybrid_v6()
%   model = train_hybrid_v6('TargetRecall',0.90,'RidgeLambda',1)
%
%   FORECAST   weekday x time-of-day lookup (learned from training data)
%              + Ridge regression on the 72 V6 features and the lookup value,
%              fitted to the residual the lookup cannot explain.
%              No neural network: stable, fast, and in the walk-forward
%              benchmark it beat ANN V6 on average error.
%
%   PEAK ALERT peak = load >= 90th percentile of the training targets.
%              Models trained for average error flatten peaks, so the alert
%              fires when  forecast >= peakThreshold - margin.  The margin is
%              the smallest value that reaches 'TargetRecall' on the VALIDATION
%              split, so the test split stays untouched. Raise TargetRecall to
%              miss fewer peaks at the price of more false alarms.
%
%   REQUIRES   data/processed/ann_dataset_v6_forecast.mat  (run setup_project)
%   OUTPUT     models/industrial_load_hybrid_v6.mat
%              results/hybrid_v6/hybrid_v6_test_predictions.csv
%              results/hybrid_v6/hybrid_v6_summary.csv

p = inputParser;
addParameter(p,'TargetRecall',0.80);
addParameter(p,'RidgeLambda',1.0);
addParameter(p,'PeakPercentile',90);
parse(p,varargin{:});
opt = p.Results;

root = fileparts(fileparts(mfilename('fullpath')));
dataFile = fullfile(root,'data','processed','ann_dataset_v6_forecast.mat');
modelDir = fullfile(root,'models');
outDir   = fullfile(root,'results','hybrid_v6');
if ~isfile(dataFile)
    error('train_hybrid_v6:noData','Missing %s. Run setup_project first.',dataFile);
end
if ~isfolder(modelDir), mkdir(modelDir); end
if ~isfolder(outDir),   mkdir(outDir);   end

%% Data (same chronological 70/15/15 split as ANN V6)
S = load(dataFile);
Xtr = S.XTrain'; Ytr = S.YTrain(:); Ttr = S.targetTimeTrain(:);
Xva = S.XValidation'; Yva = S.YValidation(:); Tva = S.targetTimeValidation(:);
Xte = S.XTest'; Yte = S.YTest(:); Tte = S.targetTimeTest(:);
inTe = S.timeTest(:);
fprintf('Train %d | Validation %d | Test %d | Features %d\n', ...
    numel(Ytr),numel(Yva),numel(Yte),size(Xtr,2));

%% 1) weekday x time-of-day lookup (training data only)
slotTr = slotIndex(Ttr);
slotMean = accumarray(slotTr,Ytr,[672 1],@mean,NaN);
fallback = mean(Ytr);
slotMean(isnan(slotMean)) = fallback;

%% 2) Ridge on the residual
Htr = [Xtr slotMean(slotTr)];
mu = mean(Htr,1); sd = std(Htr,0,1); sd(sd==0) = 1;
Ztr = (Htr-mu)./sd;
res = Ytr - slotMean(slotTr);
resMean = mean(res);
w = (Ztr'*Ztr + opt.RidgeLambda*eye(size(Ztr,2))) \ (Ztr'*(res-resMean));

model = struct('slotMean',slotMean,'fallback',fallback,'mu',mu,'sd',sd, ...
    'w',w,'resMean',resMean,'lambda',opt.RidgeLambda);

%% 3) peak threshold and alert margin (validation split)
sortedY = sort(Ytr);
peakThreshold = sortedY(max(1,ceil(opt.PeakPercentile/100*numel(sortedY))));
fcVal = predictHybrid(model,Xva,Tva);
margin = NaN;
for m = 0:0.5:100
    if peakStats(Yva,fcVal >= peakThreshold-m,peakThreshold) >= opt.TargetRecall
        margin = m; break
    end
end
if isnan(margin), margin = 100; end
model.peakThreshold = peakThreshold;
model.margin = margin;
model.targetRecall = opt.TargetRecall;
fprintf('Peak threshold %.1f kW | alert margin %.1f kW (target recall %.0f%% on validation)\n', ...
    peakThreshold,margin,100*opt.TargetRecall);

%% Evaluate on the untouched test split
fcSlot = slotMean(slotIndex(Tte));
fcHyb  = predictHybrid(model,Xte,Tte);
alert  = fcHyb >= peakThreshold-margin;
days   = numel(Yte)/96;

names = {'Slot mean (lookup)';'Hybrid (lookup + Ridge)'};
fcs   = {fcSlot,fcHyb};
mae = zeros(2,1); rmse = mae; r2 = mae;
for k = 1:2
    e = fcs{k}-Yte;
    mae(k) = mean(abs(e)); rmse(k) = sqrt(mean(e.^2));
    r2(k) = 1-sum(e.^2)/sum((Yte-mean(Yte)).^2);
end
[rec,prec,fa] = peakStats(Yte,alert,peakThreshold);
fa = fa/days;
recNo = peakStats(Yte,fcHyb >= peakThreshold,peakThreshold);

fprintf('\n%-28s %8s %8s %8s\n','Test split','MAE kW','RMSE kW','R2');
for k = 1:2
    fprintf('%-28s %8.2f %8.2f %8.4f\n',names{k},mae(k),rmse(k),r2(k));
end
fprintf('\nPeak alert on test: recall %.0f%% (%.0f%% without margin) | precision %.0f%% | false alarms %.1f per day\n', ...
    100*rec,100*recNo,100*prec,fa);

% Compare with the plain ANN V6 test predictions if they exist
v6 = fullfile(root,'results','ann_v6_forecast_training','ann_v6_forecast_test_predictions.csv');
if isfile(v6)
    try
        V = readtable(v6);
        if height(V) == numel(Yte)
            fprintf('ANN V6 (same test split)     %8.2f %8.2f %8.4f\n', ...
                mean(abs(V.Error_kW)),sqrt(mean(V.Error_kW.^2)), ...
                1-sum(V.Error_kW.^2)/sum((Yte-mean(Yte)).^2));
        end
    catch
    end
end

%% Save
model.trainedOn = datestr(now); %#ok<TNOW1,DATST>
save(fullfile(modelDir,'industrial_load_hybrid_v6.mat'),'model');

T = table(inTe,Yte,fcHyb,Yte-fcHyb,alert,'VariableNames', ...
    {'ForecastTime','Actual_kW','Predicted_kW','Error_kW','PeakAlert'});
writetable(T,fullfile(outDir,'hybrid_v6_test_predictions.csv'));
Sm = table(names,mae,rmse,r2,'VariableNames',{'Model','MAE_kW','RMSE_kW','R2'});
Sm.PeakRecall = [peakStats(Yte,fcSlot >= peakThreshold,peakThreshold); rec];
Sm.PeakPrecision = nan(2,1); Sm.FalseAlarmsPerDay = nan(2,1);
Sm.PeakPrecision(2) = prec; Sm.FalseAlarmsPerDay(2) = fa;
writetable(Sm,fullfile(outDir,'hybrid_v6_summary.csv'));
fprintf('\nSaved model and results to models\\ and results\\hybrid_v6\\\n');
end

%% ---------------------------------------------------------------
function fc = predictHybrid(model,X,targetTime)
s = slotIndex(targetTime);
base = model.slotMean(s);
Z = ([X base]-model.mu)./model.sd;
fc = base + Z*model.w + model.resMean;
end

function s = slotIndex(t)
% weekday x 15-minute slot of the TARGET time, 1..672 (Sunday first)
s = (weekday(t)-1)*96 + hour(t)*4 + floor(minute(t)/15) + 1;
end

function [recall,precision,falseAlarms] = peakStats(y,flag,thr)
ap = y >= thr;
tp = sum(ap & flag); fp = sum(~ap & flag); fn = sum(ap & ~flag);
recall = tp/max(tp+fn,1);
precision = tp/max(tp+fp,1);
falseAlarms = fp;
end
