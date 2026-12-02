function [forecast,alert] = predict_hybrid_v6(X,targetTime,model)
%PREDICT_HYBRID_V6  Forecast and peak alert from the trained hybrid model.
%
%   [forecast,alert] = predict_hybrid_v6(X,targetTime)
%   [forecast,alert] = predict_hybrid_v6(X,targetTime,model)
%
%   X          samples x 72 V6 feature matrix (same columns as ANN V6)
%   targetTime datetime of the forecast target (T + 15 min), one per row
%   model      struct from train_hybrid_v6 (loaded from models/ if omitted)
%
%   forecast   predicted plant load in kW
%   alert      true where a peak is expected (forecast >= threshold - margin)

if nargin < 3
    root = fileparts(fileparts(mfilename('fullpath')));
    f = fullfile(root,'models','industrial_load_hybrid_v6.mat');
    if ~isfile(f), error('Train first: train_hybrid_v6'); end
    S = load(f); model = S.model;
end
targetTime = targetTime(:);
s = (weekday(targetTime)-1)*96 + hour(targetTime)*4 + floor(minute(targetTime)/15) + 1;
base = model.slotMean(s);
Z = ([X base]-model.mu)./model.sd;
forecast = base + Z*model.w + model.resMean;
alert = forecast >= model.peakThreshold - model.margin;
end
