function industrial_ai_dashboard_pro
%INDUSTRIAL_AI_DASHBOARD_PRO  Modern dark-theme results dashboard.
%
%   industrial_ai_dashboard_pro
%
%   Tabs
%     Overview          KPI cards + actual vs forecast with peak threshold,
%                       scrollable time window, missed peaks marked in red
%     Model Comparison  walk-forward benchmark: ANN V6 vs baselines vs hybrids
%     Peak Alerts       recall / precision / false alarms per day
%     Error Analysis    error histogram, error by hour, error by load level
%
%   Reads only result files, so it opens instantly and needs no trained
%   model in memory. Run setup_project first (and benchmark_walkforward /
%   python/peak_alerting.py for the comparison and peak tabs).
%   Requires MATLAB R2020a+ (uifigure, uigridlayout).

projectRoot = fileparts(fileparts(mfilename('fullpath')));
D = loadResults(projectRoot);
C = palette();

if D.hasPred, statusText = 'RESULTS LOADED'; statusColor = C.green;
else,         statusText = 'NO RESULTS'; statusColor = C.red;
end

% Size from the screen and keep the title bar (minimise / close / drag) visible:
% leave ~90 px at the top and ~60 px at the bottom for title bar and taskbar.
scr = get(groot,'ScreenSize');
figW = min(1280,round(0.84*scr(3)));
figH = min(760,scr(4)-150);
figX = max(1,round((scr(3)-figW)/2));
figY = max(60,scr(4)-figH-90);
fig = uifigure('Name','Industrial AI Load Management','Color',C.bg, ...
    'Position',[figX figY figW figH]);
try, movegui(fig,'onscreen'); catch, end
drawnow;

root = uigridlayout(fig,[4 1],'RowHeight',{64,40,'1x',32},'ColumnWidth',{'1x'}, ...
    'Padding',[24 16 24 14],'RowSpacing',12,'BackgroundColor',C.bg);

%% ---------------- header ----------------
hdr = uigridlayout(root,[2 2],'RowHeight',{'1x','1x'},'ColumnWidth',{'1x',340}, ...
    'Padding',[0 0 0 0],'RowSpacing',0,'BackgroundColor',C.bg);
hdr.Layout.Row = 1;
lbl = uilabel(hdr,'Text','Industrial AI Load Management','FontSize',22, ...
    'FontWeight','bold','FontColor',C.text);
lbl.Layout.Row = 1; lbl.Layout.Column = 1;
lbl = uilabel(hdr,'Text', ...
    '15-minute-ahead load forecasting   |   peak alerting   |   model benchmarking', ...
    'FontSize',12,'FontColor',C.muted);
lbl.Layout.Row = 2; lbl.Layout.Column = 1;
winBar = uigridlayout(hdr,[1 4],'ColumnWidth',{'1x',52,52,56},'RowHeight',{'1x'}, ...
    'Padding',[0 8 0 8],'ColumnSpacing',8,'BackgroundColor',C.bg);
winBar.Layout.Row = [1 2]; winBar.Layout.Column = 2;
chip = uilabel(winBar,'Text',statusText,'HorizontalAlignment','center', ...
    'FontWeight','bold','FontSize',11,'FontColor',[0.05 0.08 0.12], ...
    'BackgroundColor',statusColor);
chip.Layout.Column = 1;
btn = uibutton(winBar,'Text','Min','FontWeight','bold','BackgroundColor',C.panel2, ...
    'FontColor',C.text,'ButtonPushedFcn',@(~,~) setWindow('minimized'));
btn.Layout.Column = 2;
btn = uibutton(winBar,'Text','Max','FontWeight','bold','BackgroundColor',C.panel2, ...
    'FontColor',C.text,'ButtonPushedFcn',@(~,~) toggleMax());
btn.Layout.Column = 3;
btn = uibutton(winBar,'Text','Close','FontWeight','bold','BackgroundColor',C.red, ...
    'FontColor',[0.05 0.08 0.12],'ButtonPushedFcn',@(~,~) delete(fig));
btn.Layout.Column = 4;

%% ---------------- tabs (custom dark tab bar, no native white borders) ----------------
tabBar = uigridlayout(root,[1 5],'ColumnWidth',{130,170,130,150,'1x'},'RowHeight',{'1x'}, ...
    'Padding',[0 0 0 0],'ColumnSpacing',8,'BackgroundColor',C.bg);
tabBar.Layout.Row = 2;
content = uigridlayout(root,[1 1],'Padding',[0 0 0 0],'BackgroundColor',C.bg);
content.Layout.Row = 3;

tabOverview = uigridlayout(content,[1 1],'Padding',[0 0 0 0],'BackgroundColor',C.bg);
tabCompare  = uigridlayout(content,[1 1],'Padding',[0 0 0 0],'BackgroundColor',C.bg);
tabPeaks    = uigridlayout(content,[1 1],'Padding',[0 0 0 0],'BackgroundColor',C.bg);
tabErrors   = uigridlayout(content,[1 1],'Padding',[0 0 0 0],'BackgroundColor',C.bg);
tabPanels = {tabOverview,tabCompare,tabPeaks,tabErrors};
for k = 1:4
    tabPanels{k}.Layout.Row = 1; tabPanels{k}.Layout.Column = 1;
end
tabNames = {'Overview','Model Comparison','Peak Alerts','Error Analysis'};
tabBtns = gobjects(1,4);
for k = 1:4
    tabBtns(k) = uibutton(tabBar,'Text',tabNames{k},'FontWeight','bold','FontSize',13, ...
        'ButtonPushedFcn',@(~,~) selectTab(k));
    tabBtns(k).Layout.Column = k;
end

%% ---------------- footer ----------------
foot = uilabel(root,'Text',D.footer,'FontSize',11,'FontColor',C.muted, ...
    'VerticalAlignment','center');
foot.Layout.Row = 4;

%% ================= OVERVIEW =================
g = uigridlayout(tabOverview,[3 1],'RowHeight',{112,'1x',48},'ColumnWidth',{'1x'}, ...
    'Padding',[8 14 26 12],'RowSpacing',18,'BackgroundColor',C.bg);

kg = uigridlayout(g,[1 5],'ColumnWidth',repmat({'1x'},1,5),'RowHeight',{'1x'}, ...
    'Padding',[0 0 0 0],'ColumnSpacing',18,'BackgroundColor',C.bg);
kg.Layout.Row = 1;
kpiCard(kg,1,'Test MAE',D.kpiMAE,['kW, ' D.modelName],C.cyan,26,C);
kpiCard(kg,2,'Test R2',D.kpiR2,[D.modelName ', 15 min ahead'],C.cyan,26,C);
kpiCard(kg,3,'Best avg error',D.kpiBest,D.kpiBestSub,C.green,14,C);
kpiCard(kg,4,'Best peak recall',D.kpiPeak,D.kpiPeakSub,C.orange,15,C);
kpiCard(kg,5,'Horizon','15 min','one step ahead',C.text,26,C);

axTrend = uiaxes(g);
axTrend.Layout.Row = 2;

cg = uigridlayout(g,[1 4],'ColumnWidth',{100,'1x',80,120},'RowHeight',{'1x'}, ...
    'Padding',[8 0 8 0],'ColumnSpacing',30,'BackgroundColor',C.bg);
cg.Layout.Row = 3;
lbl = uilabel(cg,'Text','Window start','FontColor',C.muted); lbl.Layout.Column = 1;
sld = uislider(cg,'Limits',[0 100],'Value',0,'MajorTicks',[],'MinorTicks',[]);
sld.Layout.Column = 2;
lbl = uilabel(cg,'Text','Window','FontColor',C.muted,'HorizontalAlignment','right');
lbl.Layout.Column = 3;
dd = uidropdown(cg,'Items',{'1 day','3 days','7 days','14 days'}, ...
    'ItemsData',[96 288 672 1344],'Value',672);
dd.Layout.Column = 4;
sld.ValueChangingFcn = @(~,e) refreshTrend(e.Value);
sld.ValueChangedFcn  = @(~,~) refreshTrend();
dd.ValueChangedFcn   = @(~,~) refreshTrend();

refreshTrend();
selectTab(1);

%% ================= MODEL COMPARISON =================
g = uigridlayout(tabCompare,[2 2],'RowHeight',{'1x',64},'ColumnWidth',{'1x','1x'}, ...
    'Padding',[8 14 26 12],'RowSpacing',18,'ColumnSpacing',18,'BackgroundColor',C.bg);
axCmp = uiaxes(g); axCmp.Layout.Row = 1; axCmp.Layout.Column = 1;
if isempty(D.cmp)
    emptyNote(axCmp,'No benchmark yet - run benchmark_walkforward',C);
else
    names = D.cmp.Model; mae = D.cmp.MAE_mean; n = numel(mae);
    [~,o] = sort(mae,'descend');
    col = zeros(n,3);
    for k = 1:n
        if contains(names{k},'Hybrid'),      col(k,:) = C.green;
        elseif contains(names{k},'ANN'),     col(k,:) = C.cyan;
        else,                                col(k,:) = C.slate;
        end
    end
    b = barh(axCmp,1:n,mae(o),0.62);
    b.FaceColor = 'flat'; b.CData = col(o,:); b.EdgeColor = 'none'; b.BaseValue = 1;
    axCmp.YTick = 1:n; axCmp.YTickLabel = cellfun(@prettyName,names(o),'UniformOutput',false);
    axCmp.XScale = 'log'; axCmp.XLim = [1 max(mae)*1.6];
    text(axCmp,mae(o)*1.06,(1:n)',compose('%.1f',mae(o)),'Color',C.text, ...
        'VerticalAlignment','middle','FontSize',11);
    styleAx(axCmp,'MAE in kW (lower is better)',C);
    xlabel(axCmp,'MAE (kW)','Color',C.muted);
end
if isempty(D.cmp)
    tg2 = uigridlayout(g,[1 1],'BackgroundColor',C.panel);
    uilabel(tg2,'Text','No benchmark yet - run benchmark_walkforward', ...
        'FontColor',C.muted,'HorizontalAlignment','center');
else
    c = D.cmp; nr = height(c);
    tg2 = uigridlayout(g,[nr+1 6],'RowHeight',repmat({30},1,nr+1), ...
        'ColumnWidth',{'2.6x','0.9x','0.9x','1.1x','1x','0.9x'},'Padding',[10 10 10 10], ...
        'RowSpacing',2,'ColumnSpacing',4,'BackgroundColor',C.panel);
    hdrs = {'Model','MAE','RMSE','R2','Recall','Skill'};
    al = {'left','right','right','right','right','right'};
    for j = 1:6
        cellLbl = uilabel(tg2,'Text',hdrs{j},'FontWeight','bold','FontSize',11, ...
            'FontColor',C.muted,'BackgroundColor',C.panel2,'HorizontalAlignment',al{j});
        cellLbl.Layout.Row = 1; cellLbl.Layout.Column = j;
    end
    for k = 1:nr
        if mod(k,2) == 1, rowBg = C.panel; else, rowBg = C.panel2; end
        if k == 1, rowFg = C.green; else, rowFg = C.text; end
        vals = {prettyName(c.Model{k}), sprintf('%.2f',c.MAE_mean(k)), ...
            sprintf('%.2f',c.RMSE_mean(k)), sprintf('%.4f',c.R2_mean(k)), ...
            sprintf('%.2f',c.PeakRecall_mean(k)), sprintf('%.2f',c.SkillVsPersistence(k))};
        for j = 1:6
            cellLbl = uilabel(tg2,'Text',vals{j},'FontSize',11,'FontColor',rowFg, ...
                'BackgroundColor',rowBg,'HorizontalAlignment',al{j});
            cellLbl.Layout.Row = k+1; cellLbl.Layout.Column = j;
        end
    end
end
tg2.Layout.Row = 1; tg2.Layout.Column = 2;
note = uilabel(g,'Text',wrapText(D.cmpInsight,100),'WordWrap','on','FontSize',12,'FontColor',C.text, ...
    'BackgroundColor',C.panel);
note.Layout.Row = 2; note.Layout.Column = [1 2];

%% ================= PEAK ALERTS =================
g = uigridlayout(tabPeaks,[2 2],'RowHeight',{'1x',64},'ColumnWidth',{'1.4x','1x'}, ...
    'Padding',[8 14 26 12],'RowSpacing',18,'ColumnSpacing',18,'BackgroundColor',C.bg);
ax1 = uiaxes(g); ax1.Layout.Row = 1; ax1.Layout.Column = 1;
ax2 = uiaxes(g); ax2.Layout.Row = 1; ax2.Layout.Column = 2;
if isempty(D.peak)
    emptyNote(ax1,'No peak results - run python/peak_alerting.py',C);
    emptyNote(ax2,'',C);
else
    P = D.peak; n = height(P);
    b = bar(ax1,1:n,[P.Recall P.Precision],0.8);
    b(1).FaceColor = C.cyan; b(2).FaceColor = C.orange;
    b(1).EdgeColor = 'none'; b(2).EdgeColor = 'none';
    ax1.XTick = 1:n; ax1.XTickLabel = P.Model; ax1.XTickLabelRotation = 18;
    ax1.YLim = [0 1.05];
    legend(ax1,{'Peaks caught (recall)','Alerts that were real (precision)'}, ...
        'TextColor',C.text,'Color',C.panel,'EdgeColor',C.grid,'Location','northeast');
    styleAx(ax1,'Peak detection: top 10% of load',C);
    b2 = bar(ax2,1:n,P.FalseAlarmsPerDay,0.6);
    b2.FaceColor = C.red; b2.EdgeColor = 'none';
    ax2.XTick = 1:n; ax2.XTickLabel = P.Model; ax2.XTickLabelRotation = 18;
    styleAx(ax2,'False alarms per day',C);
end
note = uilabel(g,'Text',wrapText(D.peakInsight,100),'WordWrap','on','FontSize',12,'FontColor',C.text, ...
    'BackgroundColor',C.panel);
note.Layout.Row = 2; note.Layout.Column = [1 2];

%% ================= ERROR ANALYSIS =================
g = uigridlayout(tabErrors,[1 3],'RowHeight',{'1x'},'ColumnWidth',{'1x','1x','1x'}, ...
    'Padding',[8 14 26 12],'ColumnSpacing',18,'BackgroundColor',C.bg);
axA = uiaxes(g); axA.Layout.Column = 1;
axB = uiaxes(g); axB.Layout.Column = 2;
axC = uiaxes(g); axC.Layout.Column = 3;
if ~D.hasPred
    emptyNote(axA,'No predictions yet - run setup_project',C);
    emptyNote(axB,'',C); emptyNote(axC,'',C);
else
    e = D.err;
    histogram(axA,e,45,'FaceColor',C.cyan,'EdgeColor','none','FaceAlpha',0.9);
    styleAx(axA,sprintf('Forecast error (mean %.2f kW)',mean(e)),C);
    xlabel(axA,'Actual - forecast (kW)','Color',C.muted);

    if D.hasTime
        h = hour(D.time);
        v = accumarray(h+1,abs(e),[24 1],@mean,NaN);
        bar(axB,0:23,v,0.75,'FaceColor',C.green,'EdgeColor','none');
        axB.XLim = [-1 24];
    else
        emptyNote(axB,'No timestamps in results',C);
    end
    styleAx(axB,'Mean absolute error by hour of day',C);
    xlabel(axB,'Hour (forecast issued)','Color',C.muted);

    a = D.actual; srt = sort(a); nn = numel(a);
    bin = ones(nn,1);
    for k = 1:4
        bin = bin + (a > srt(max(1,ceil(k/5*nn))));
    end
    v = accumarray(bin,abs(e),[5 1],@mean,NaN);
    bar(axC,1:5,v,0.7,'FaceColor',C.orange,'EdgeColor','none');
    axC.XTick = 1:5; axC.XTickLabel = {'Lowest','Low','Mid','High','Highest'};
    styleAx(axC,'Mean absolute error by load level',C);
    xlabel(axC,'Actual load quintile','Color',C.muted);
end

%% ================= nested callbacks =================
    function selectTab(k)
        for j = 1:4
            if j == k
                tabPanels{j}.Visible = 'on';
                tabBtns(j).BackgroundColor = C.cyan;
                tabBtns(j).FontColor = [0.05 0.08 0.12];
            else
                tabPanels{j}.Visible = 'off';
                tabBtns(j).BackgroundColor = C.panel;
                tabBtns(j).FontColor = C.muted;
            end
        end
    end

    function setWindow(state)
        try, fig.WindowState = state; catch, end
    end

    function toggleMax()
        try
            if strcmp(fig.WindowState,'maximized')
                fig.WindowState = 'normal';
            else
                fig.WindowState = 'maximized';
            end
        catch
        end
    end

    function refreshTrend(pct)
        if ~D.hasPred
            emptyNote(axTrend,'No predictions yet - run setup_project',C);
            return
        end
        if nargin < 1, pct = sld.Value; end
        nAll = numel(D.actual);
        w = dd.Value;
        if w >= nAll
            i0 = 1;
        else
            i0 = 1 + round(pct/100*(nAll-w));
        end
        idx = i0:min(nAll,i0+w-1);
        x = D.x(idx);
        cla(axTrend);
        hold(axTrend,'on');
        plot(axTrend,x,D.actual(idx),'Color',C.muted,'LineWidth',1.3,'DisplayName','Actual');
        plot(axTrend,x,D.pred(idx),'Color',C.cyan,'LineWidth',1.8,'DisplayName','Forecast');
        plot(axTrend,[x(1) x(end)],[D.thr D.thr],'--','Color',C.orange, ...
            'LineWidth',1.2,'DisplayName','Peak threshold (P90)');
        miss = idx(D.actual(idx) >= D.thr & D.pred(idx) < D.thr);
        if ~isempty(miss)
            scatter(axTrend,D.x(miss),D.actual(miss),34,C.red,'filled', ...
                'DisplayName','Missed peak');
        end
        hold(axTrend,'off');
        legend(axTrend,'show','TextColor',C.text,'Color',C.panel,'EdgeColor',C.grid, ...
            'Location','northoutside','Orientation','horizontal');
        styleAx(axTrend,[D.modelName ' forecast vs actual plant load'],C);
        ylabel(axTrend,'Active power (kW)','Color',C.muted);
        axis(axTrend,'tight');
    end
end

%% ======================================================================
%  Helpers
%% ======================================================================
function C = palette()
C.bg     = [0.055 0.075 0.115];
C.panel  = [0.095 0.125 0.185];
C.panel2 = [0.115 0.150 0.215];
C.grid   = [0.25 0.30 0.40];
C.text   = [0.92 0.94 0.97];
C.muted  = [0.60 0.67 0.77];
C.cyan   = [0.22 0.74 0.97];
C.green  = [0.30 0.82 0.58];
C.orange = [0.98 0.63 0.22];
C.red    = [0.95 0.36 0.36];
C.slate  = [0.42 0.50 0.64];
end

function styleAx(ax,titleText,C)
ax.Color = C.panel;
try, ax.BackgroundColor = C.panel; catch, end
ax.XColor = C.muted; ax.YColor = C.muted;
ax.GridColor = [1 1 1]; ax.GridAlpha = 0.12;
ax.XGrid = 'on'; ax.YGrid = 'on'; ax.Box = 'off';
ax.FontSize = 11;
title(ax,titleText,'Color',C.text,'FontWeight','bold','FontSize',13);
end

function emptyNote(ax,msg,C)
cla(ax);
ax.Color = C.panel;
try, ax.BackgroundColor = C.panel; catch, end
ax.XTick = []; ax.YTick = []; ax.XColor = 'none'; ax.YColor = 'none';
if ~isempty(msg)
    text(ax,0.5,0.5,msg,'Units','normalized','HorizontalAlignment','center', ...
        'Color',C.muted,'FontSize',14,'Interpreter','none');
end
end

function kpiCard(parent,col,titleText,valueText,subText,accent,fs,C)
p = uipanel(parent,'BackgroundColor',C.panel,'BorderType','none');
p.Layout.Column = col;
g = uigridlayout(p,[3 1],'RowHeight',{22,'1x',22},'ColumnWidth',{'1x'}, ...
    'Padding',[18 12 14 12],'RowSpacing',0,'BackgroundColor',C.panel);
uilabel(g,'Text',upper(titleText),'FontSize',11,'FontWeight','bold','FontColor',C.muted);
uilabel(g,'Text',valueText,'FontSize',fs,'FontWeight','bold','FontColor',accent);
uilabel(g,'Text',subText,'FontSize',11,'FontColor',C.muted);
end

function D = loadResults(root)
rf = fullfile(root,'results');
D = struct('modelName','ANN V6','hasPred',false,'hasTime',false,'x',[],'time',[],'actual',[],'pred',[], ...
    'err',[],'thr',NaN,'kpiMAE','n/a','kpiR2','n/a','kpiBest','n/a','kpiBestSub','run benchmark', ...
    'kpiPeak','n/a','kpiPeakSub','run peak test','cmp',[],'peak',[], ...
    'cmpInsight','Run benchmark_walkforward to compare ANN V6 with baselines.', ...
    'peakInsight','Run python/peak_alerting.py to see peak-detection results.', ...
    'footer','');

% --- test predictions ---
f = fullfile(rf,'ann_v6_forecast_training','ann_v6_forecast_test_predictions.csv');
% a trained hybrid model (train_hybrid_v6) takes priority over plain ANN V6
fh = fullfile(rf,'hybrid_v6','hybrid_v6_test_predictions.csv');
if isfile(fh), f = fh; D.modelName = 'Hybrid'; end
if isfile(f)
    T = readtable(f);
    vn = T.Properties.VariableNames;
    if all(ismember({'Actual_kW','Predicted_kW'},vn))
        D.hasPred = true;
        D.actual = T.Actual_kW; D.pred = T.Predicted_kW; D.err = D.actual - D.pred;
        s = sort(D.actual); D.thr = s(max(1,ceil(0.9*numel(s))));
        D.x = (1:numel(D.actual))';
        if ismember('ForecastTime',vn)
            t = T.ForecastTime;
            if ~isdatetime(t)
                try, t = datetime(t); catch, t = []; end
            end
            if isdatetime(t) && ~any(isnat(t))
                D.time = t; D.x = t; D.hasTime = true;
            end
        end
        D.kpiMAE = sprintf('%.2f',mean(abs(D.err)));
        D.kpiR2  = sprintf('%.4f',1-sum(D.err.^2)/sum((D.actual-mean(D.actual)).^2));
    end
end

% --- training summary overrides KPIs with the stored test figures ---
f = fullfile(rf,'ann_v6_forecast_training','ann_v6_forecast_training_summary.csv');
if isfile(f) && strcmp(D.modelName,'ANN V6')
    try
        S = readtable(f);
        r = strcmpi(strtrim(string(S.Dataset)),'Testing');
        if any(r)
            D.kpiMAE = sprintf('%.2f',S.MAE_kW(find(r,1)));
            D.kpiR2  = sprintf('%.4f',S.R2(find(r,1)));
        end
    catch
    end
end

% --- model comparison: MATLAB result first, Python-generated fallback ---
bf = fullfile(rf,'benchmark_walkforward');
src = '';
f1 = fullfile(bf,'walkforward_summary.csv');
f2 = fullfile(bf,'dashboard_model_comparison.csv');
if isfile(f1), cf = f1; src = 'MATLAB walk-forward benchmark';
elseif isfile(f2), cf = f2; src = 'Python walk-forward benchmark (run benchmark_walkforward for MATLAB)';
else, cf = '';
end
if ~isempty(cf)
    try
        c = readtable(cf);
        c.Model = cellstr(string(c.Model));
        c = sortrows(c,'MAE_mean');
        D.cmp = c;
        D.kpiBest = shortName(c.Model{1});
        D.kpiBestSub = sprintf('MAE %.2f kW (lowest)',c.MAE_mean(1));
        [~,ip] = max(c.PeakRecall_mean);
        D.cmpInsight = sprintf(['Lowest average error: %s (MAE %.2f kW).   Highest peak recall: %s (%.0f%%).   ' ...
            'Compare any model with the weekday x time lookup: a high R2 alone does not show learning beyond the shift schedule.   Source: %s.'], ...
            c.Model{1},c.MAE_mean(1),c.Model{ip},100*c.PeakRecall_mean(ip),src);
    catch
        D.cmp = [];
    end
end

% --- peak alerting ---
f = fullfile(bf,'python_peak_alerting_all_folds.csv');
if isfile(f)
    try
        R = readtable(f);
        R.Model = cellstr(string(R.Model));
        m = unique(R.Model,'stable');
        m = m(~contains(m,'q90 + tuned margin'));
        n = numel(m);
        P = table(m,zeros(n,1),zeros(n,1),zeros(n,1),zeros(n,1), ...
            'VariableNames',{'Model','Recall','Precision','F1','FalseAlarmsPerDay'});
        for k = 1:n
            r = strcmp(R.Model,m{k});
            P.Recall(k) = mean(R.Recall(r)); P.Precision(k) = mean(R.Precision(r));
            P.F1(k) = mean(R.F1(r)); P.FalseAlarmsPerDay(k) = mean(R.FalseAlarmsPerDay(r));
        end
        P = sortrows(P,'Recall','descend');
        D.peak = P;
        D.kpiPeak = sprintf('%.0f%%',100*P.Recall(1));
        D.kpiPeakSub = shortName(P.Model{1});
        D.peakInsight = ['Peak = top 10% of load. Higher recall means fewer missed peaks but more false alarms. ' ...
            'Precision stays near 0.3 for every model because random noise decides which single 15-minute intervals cross the limit; ' ...
            'choose the operating point by the cost of a missed peak versus a false alarm.'];
    catch
        D.peak = [];
    end
end

D.footer = 'Simulated plant data (seeded). Forecast = load at T+15 min.   Industrial AI Load Management System';
end

function t = shortName(name)
t = strrep(name,'Hybrid: slot mean + ','Hybrid+');
t = strrep(t,' residual','');
t = strrep(t,'Slot mean (weekday x time)','Weekday x time lookup');
end

function t = prettyName(name)
t = strrep(name,'Hybrid: slot mean + ','Hybrid + ');
t = strrep(t,' residual','');
t = strrep(t,'Slot mean (weekday x time)','Weekday x time lookup');
t = strrep(t,'Persistence (load at T)','Persistence');
end

function lines = wrapText(txt,w)
words = strsplit(char(txt),' ');
lines = {}; cur = '';
for i = 1:numel(words)
    if isempty(cur)
        cand = words{i};
    else
        cand = [cur ' ' words{i}];
    end
    if numel(cand) > w && ~isempty(cur)
        lines{end+1} = cur; cur = words{i}; %#ok<AGROW>
    else
        cur = cand;
    end
end
if ~isempty(cur), lines{end+1} = cur; end
end
