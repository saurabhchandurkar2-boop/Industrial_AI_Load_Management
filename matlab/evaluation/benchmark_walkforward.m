function results = benchmark_walkforward(varargin)
%BENCHMARK_WALKFORWARD  Walk-forward benchmark of ANN V6 against baselines.
%
%   results = benchmark_walkforward()
%   results = benchmark_walkforward('NumFolds',5,'Seeds',1:5)
%
%   WHY THIS EXISTS
%   A single 70/15/15 split reports one number on one season. This script
%   uses expanding-window (walk-forward) validation: train on the past,
%   test on the next block, move forward, repeat. Each fold is scored for
%   the ANN (several random seeds) and for simple baselines, so the ANN's
%   value is shown relative to something, with a spread, not as a lone R2.
%
%   MODELS
%     Persistence             load at T (sum of the six machine kW inputs)
%     Seasonal naive 24 h/7 d the load one day / one week before the target
%     Slot mean               train-set mean per (weekday x 15-min slot)
%     Ridge (72 features)     closed-form regularised linear model
%     ANN V6 [32 16]          same architecture/trainer as train_ann_v6_forecast
%
%   REQUIRES  data/processed/ann_dataset_v6_forecast.mat
%             (run setup_project, or prepare_ann_data_v6_forecast)
%             Deep Learning Toolbox for the ANN (baselines run without it:
%             pass 'RunANN',false).
%
%   OUTPUT    results/benchmark_walkforward/*.csv and *.png

p = inputParser;
addParameter(p,'NumFolds',5);
addParameter(p,'InitialTrainFraction',0.50);
addParameter(p,'Seeds',1:5);
addParameter(p,'PeakPercentile',90);
addParameter(p,'RidgeLambda',1.0);
addParameter(p,'RunANN',true);
parse(p,varargin{:});
opt = p.Results;

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
dataFile = fullfile(projectRoot,'data','processed','ann_dataset_v6_forecast.mat');
outDir   = fullfile(projectRoot,'results','benchmark_walkforward');
if ~isfolder(outDir), mkdir(outDir); end
if ~isfile(dataFile)
    error('benchmark_walkforward:noData', ...
        'Missing %s. Run setup_project first.', dataFile);
end

%% Load and re-assemble the chronological series (samples x features)
S = load(dataFile);
X = [S.XTrain, S.XValidation, S.XTest]';
Y = [S.YTrain(:); S.YValidation(:); S.YTest(:)];
tgtTime = [S.targetTimeTrain(:); S.targetTimeValidation(:); S.targetTimeTest(:)];
N = numel(Y);

% Feature columns 3:8 are the six machine kW readings at time T, so their
% sum is the plant load at T. NOTE: this means "load at T" IS available to
% the model even though lag features start at T-15 min.
loadNow = sum(X(:,3:8),2);

% Weekday x 15-minute slot index of the TARGET time (1..672)
slot = (weekday(tgtTime)-1)*96 + hour(tgtTime)*4 + floor(minute(tgtTime)/15) + 1;

%% Fold layout
n0  = floor(opt.InitialTrainFraction*N);
blk = floor((N-n0)/opt.NumFolds);
fprintf('Walk-forward: %d samples, %d folds, test block = %d steps (%.1f days)\n', ...
    N,opt.NumFolds,blk,blk/96);

rows = {};   % each row: Model, Fold, Seed, MAE, RMSE, MAPE, R2, PeakRecall, PeakPrecision

for k = 1:opt.NumFolds
    tr = 1:(n0+(k-1)*blk);
    te = (n0+(k-1)*blk+1):(n0+k*blk);
    thr = prctile(Y(tr),opt.PeakPercentile);

    % --- baselines --------------------------------------------------
    rows(end+1,:) = score('Persistence (load at T)',k,0,Y(te),loadNow(te),thr); %#ok<AGROW>
    rows(end+1,:) = score('Seasonal naive (24 h)',k,0,Y(te),Y(te-96),thr);
    rows(end+1,:) = score('Seasonal naive (7 d)',k,0,Y(te),Y(te-672),thr);

    slotMean = accumarray(slot(tr),Y(tr),[672 1],@mean,NaN);
    slotMean(isnan(slotMean)) = mean(Y(tr));
    rows(end+1,:) = score('Slot mean (weekday x time)',k,0,Y(te),slotMean(slot(te)),thr);

    rows(end+1,:) = score('Ridge (72 features)',k,0,Y(te), ...
        ridgePredict(X(tr,:),Y(tr),X(te,:),opt.RidgeLambda),thr);

    % --- residual hybrids: slot-mean forecast + model of what it misses --
    smTr = slotMean(slot(tr)); smTe = slotMean(slot(te));
    Htr = [X(tr,:) smTr];      Hte = [X(te,:) smTe];
    rows(end+1,:) = score('Hybrid: slot mean + Ridge residual',k,0,Y(te), ...
        smTe + ridgePredict(Htr,Y(tr)-smTr,Hte,opt.RidgeLambda),thr);

    % --- ANN, several seeds -----------------------------------------
    if opt.RunANN
        for s = opt.Seeds
            yhat = annPredict(X(tr,:),Y(tr),X(te,:),s);
            rows(end+1,:) = score('ANN V6 [32 16]',k,s,Y(te),yhat,thr);
            yhat = smTe + annPredict(Htr,Y(tr)-smTr,Hte,s);
            rows(end+1,:) = score('Hybrid: slot mean + ANN residual',k,s,Y(te),yhat,thr);
        end
    end
    fprintf('  fold %d/%d done\n',k,opt.NumFolds);
end

%% Tabulate
T = cell2table(rows,'VariableNames', ...
    {'Model','Fold','Seed','MAE','RMSE','MAPE','R2','PeakRecall','PeakPrecision'});
writetable(T,fullfile(outDir,'walkforward_all_folds.csv'));

models = unique(T.Model,'stable');
metricNames = {'MAE','RMSE','MAPE','R2','PeakRecall','PeakPrecision'};
Sm = table(models,'VariableNames',{'Model'});
for m = 1:numel(metricNames)
    mu = zeros(numel(models),1); sd = mu;
    for i = 1:numel(models)
        v = T.(metricNames{m})(strcmp(T.Model,models{i}));
        mu(i) = mean(v); sd(i) = std(v);
    end
    Sm.([metricNames{m} '_mean']) = mu;
    Sm.([metricNames{m} '_std'])  = sd;
end
iPers = strcmp(Sm.Model,'Persistence (load at T)');
Sm.SkillVsPersistence = 1 - Sm.RMSE_mean ./ Sm.RMSE_mean(iPers);
Sm = sortrows(Sm,'RMSE_mean');
writetable(Sm,fullfile(outDir,'walkforward_summary.csv'));

fprintf('\n'); disp(Sm(:,{'Model','MAE_mean','MAE_std','RMSE_mean','R2_mean','PeakRecall_mean','SkillVsPersistence'}));

%% Plot
fig = figure('Visible','off','Position',[100 100 900 450]);
bar(categorical(Sm.Model,Sm.Model),Sm.MAE_mean); hold on;
errorbar(1:numel(models),Sm.MAE_mean,Sm.MAE_std,'k.','LineWidth',1.2);
ylabel('MAE (kW)'); title('15-min-ahead load forecast: walk-forward MAE (mean \pm std over folds/seeds)');
grid on; xtickangle(20);
exportOrSave(fig,fullfile(outDir,'walkforward_mae.png'));
close(fig);

results = struct('perFold',T,'summary',Sm);
fprintf('Saved to %s\n',outDir);
end

%% ------------------------------------------------------------------
function row = score(name,fold,seed,y,yhat,thr)
y = y(:); yhat = yhat(:);
e = yhat-y;
mae  = mean(abs(e));
rmse = sqrt(mean(e.^2));
mape = 100*mean(abs(e)./max(abs(y),1));
r2   = 1 - sum(e.^2)/sum((y-mean(y)).^2);
ap = y>=thr; pp = yhat>=thr;
tp = sum(ap&pp); fp = sum(~ap&pp); fn = sum(ap&~pp);
rec  = tp/max(tp+fn,1);
prec = tp/max(tp+fp,1);
row = {name,fold,seed,mae,rmse,mape,r2,rec,prec};
end

function yhat = ridgePredict(Xtr,Ytr,Xte,lambda)
mu = mean(Xtr,1); sd = std(Xtr,0,1); sd(sd==0) = 1;
Z  = (Xtr-mu)./sd;  Zt = (Xte-mu)./sd;
ym = mean(Ytr);
w  = (Z'*Z + lambda*eye(size(Z,2))) \ (Z'*(Ytr-ym));
yhat = Zt*w + ym;
end

function yhat = annPredict(Xtr,Ytr,Xte,seed)
rng(seed);
nVal = floor(0.15*size(Xtr,1));      % last 15% of the TRAIN window = validation
nTr  = size(Xtr,1)-nVal;
[XtrN,ps]  = mapminmax(Xtr',-1,1);   % scaling fitted on training window only
[YtrN,pys] = mapminmax(Ytr',-1,1);
net = fitnet([32 16],'trainscg');
net.layers{1}.transferFcn = 'tansig';
net.layers{2}.transferFcn = 'tansig';
net.inputs{1}.processFcns  = {};     % already normalised above
net.outputs{end}.processFcns = {};
net.divideFcn = 'divideind';
net.divideParam.trainInd = 1:nTr;
net.divideParam.valInd   = nTr+1:nTr+nVal;
net.divideParam.testInd  = [];
net.trainParam.epochs = 300;
net.trainParam.max_fail = 25;
net.trainParam.showWindow = false;
net.trainParam.showCommandLine = false;
net = train(net,XtrN,YtrN);
yN = net(mapminmax('apply',Xte',ps));
yhat = mapminmax('reverse',yN,pys)';
end

function exportOrSave(fig,file)
try
    exportgraphics(fig,file,'Resolution',150);
catch
    saveas(fig,file);
end
end
