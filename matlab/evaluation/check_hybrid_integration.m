function ok = check_hybrid_integration
%CHECK_HYBRID_INTEGRATION  Three PASS/FAIL checks for the hybrid master controller.
%
%   1. build_v6_features gives the same 72 numbers as the saved training dataset.
%   2. predict_hybrid_v6 reproduces the saved test predictions.
%   3. The master controller opens and runs a few steps with no error.
%
%   Run:  check_hybrid_integration

root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
ok = true;

csvFile   = fullfile(root,'data','simulated','industrial_electrical_dataset_v2.csv');
dsFile    = fullfile(root,'data','processed','ann_dataset_v6_forecast.mat');
modelFile = fullfile(root,'models','industrial_load_hybrid_v6.mat');
predFile  = fullfile(root,'results','hybrid_v6','hybrid_v6_test_predictions.csv');

for f = {csvFile,dsFile,modelFile,predFile}
    if ~isfile(f{1})
        fprintf('[FAIL] Missing file: %s\n       Run setup_project and train_hybrid_v6 first.\n',f{1});
        ok = false; return
    end
end

data = sortrows(readtable(csvFile),'time');

res3 = '';   % marker: v2
%% Test 3 (run first: the controller calls clc and clears the screen)
try
    close all force
    industrial_ai_master_controller;
    drawnow;
    fig = findall(groot,'Type','figure','Name','Industrial AI Master Controller');
    btn = findall(fig,'Type','uibutton','Text','NEXT 15 MIN');
    if isempty(btn), error('Controller window or NEXT button not found'); end
    for k = 1:5
        btn.ButtonPushedFcn(btn,[]);
        drawnow;
    end
    pl = findall(fig,'Type','uilabel');
    txt = string({pl.Text});
    if any(contains(txt,' kW') & ~contains(txt,'---'))
        res3 = '[PASS] 3. Master controller ran 5 steps with no error';
    else
        error('no forecast shown after 5 steps');
    end
    close(fig);
catch err
    res3 = ['[FAIL] 3. ' err.message]; ok = false;
end

fprintf('\n=== Hybrid integration check ===\n');
fprintf('%s\n',res3);

%% Test 1: features match the training dataset
try
    X = build_v6_features(data);
    S = load(dsFile);
    Xsaved = [S.XTrain S.XValidation S.XTest]';
    valid = all(isfinite(X),2);
    valid(end) = false;                       % last row has no T+15 target
    Xv = X(valid,:);
    if ~isequal(size(Xv),size(Xsaved))
        error('size %s vs saved %s',mat2str(size(Xv)),mat2str(size(Xsaved)));
    end
    d = max(abs(Xv(:)-Xsaved(:)));
    if d < 1e-8
        fprintf('[PASS] 1. Features match the training data (max difference %.2g)\n',d);
    else
        fprintf('[FAIL] 1. Features differ from the training data (max difference %.4g)\n',d);
        ok = false;
    end
catch err
    fprintf('[FAIL] 1. %s\n',err.message); ok = false;
end

%% Test 2: forecasts match the saved test predictions
try
    M = load(modelFile); model = M.model;
    P = readtable(predFile);
    n = min(200,height(P));
    pick = round(linspace(1,height(P),n))';
    T = P.ForecastTime(pick);
    idx = zeros(n,1);
    for k = 1:n
        idx(k) = find(data.time == T(k),1);   % ForecastTime in the CSV is the issue time T
    end
    fc = predict_hybrid_v6(X(idx,:),T+minutes(15),model);   % target time = T + 15 min
    d = max(abs(fc - P.Predicted_kW(pick)));
    if d < 1e-3
        fprintf('[PASS] 2. Forecasts match saved predictions (%d samples, max difference %.2g kW)\n',n,d);
    else
        fprintf('[FAIL] 2. Forecasts differ from saved predictions (max difference %.4g kW)\n',d);
        ok = false;
    end
catch err
    fprintf('[FAIL] 2. %s\n',err.message); ok = false;
end

if ok, fprintf('=== ALL CHECKS PASSED ===\n\n'); else, fprintf('=== SOME CHECKS FAILED - send me this output ===\n\n'); end
end
