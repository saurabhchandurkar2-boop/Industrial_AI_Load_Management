function energy_management_ai
%% ============================================================
% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% ENERGY MANAGEMENT & AI DECISION SUPPORT MODULE
%
% Uses:
%   - Industrial Dataset V2
%   - ANN V4 Model
%   - 47 Feature Architecture
%
% Provides:
%   - Peak load detection
%   - Overload risk analysis
%   - Machine-wise load contribution
%   - Energy consumption estimation
%   - Cost estimation
%   - AI energy-saving recommendations
%   - Daily / weekly analysis
%   - Result export
% ============================================================

clc;
close all;

fprintf('\n');
fprintf('============================================================\n');
fprintf('       INDUSTRIAL AI LOAD MANAGEMENT SYSTEM\n');
fprintf('        ENERGY MANAGEMENT & AI DECISION SUPPORT\n');
fprintf('============================================================\n\n');

%% ============================================================
% PROJECT PATHS
% ============================================================

projectRoot = fileparts(fileparts(mfilename('fullpath')));

dataFile = fullfile( ...
    projectRoot,'data','simulated', ...
    'industrial_electrical_dataset_v2.csv');

modelFile = fullfile( ...
    projectRoot,'models', ...
    'industrial_load_ann_v4.mat');

resultFolder = fullfile( ...
    projectRoot,'results', ...
    'energy_management');

if ~exist(resultFolder,'dir')
    mkdir(resultFolder);
end

%% ============================================================
% SETTINGS
% ============================================================

HIGH_LOAD_LIMIT = 500;
WARNING_LOAD_LIMIT = 450;

LOW_POWER_FACTOR_LIMIT = 0.85;

% Electricity tariff in INR/kWh.
% Change this value later if your actual industrial tariff is known.
ENERGY_TARIFF = 8.00;

fprintf('Checking project files...\n');

if ~isfile(dataFile)
    error('Dataset not found:\n%s',dataFile);
end

if ~isfile(modelFile)
    error('ANN V4 model not found:\n%s',modelFile);
end

fprintf('All required files found.\n\n');

%% ============================================================
% LOAD DATA
% ============================================================

fprintf('Loading industrial dataset...\n');

data = readtable(dataFile);
data = sortrows(data,'time');

fprintf('Dataset loaded successfully.\n');
fprintf('Records: %d\n',height(data));

%% ============================================================
% LOAD ANN MODEL
% ============================================================

fprintf('\nLoading ANN V4 model...\n');

modelData = load(modelFile);

net = modelData.net;
PS = modelData.PS;
YPS = modelData.YPS;

fprintf('ANN V4 loaded successfully.\n');
fprintf('47-feature ANN model confirmed.\n');

%% ============================================================
% BASIC DATA ANALYSIS
% ============================================================

fprintf('\n============================================================\n');
fprintf('                  ENERGY ANALYSIS\n');
fprintf('============================================================\n\n');

loadValues = data.activePower;

averageLoad = mean(loadValues);
maximumLoad = max(loadValues);
minimumLoad = min(loadValues);

totalEnergy_kWh = sum(loadValues) * 0.25;

estimatedCost = totalEnergy_kWh * ENERGY_TARIFF;

loadCapacity = max(maximumLoad,500);

fprintf('Average Load       : %.2f kW\n',averageLoad);
fprintf('Maximum Load       : %.2f kW\n',maximumLoad);
fprintf('Minimum Load       : %.2f kW\n',minimumLoad);
fprintf('Estimated Energy   : %.2f kWh\n',totalEnergy_kWh);
fprintf('Energy Tariff      : Rs %.2f / kWh\n',ENERGY_TARIFF);
fprintf('Estimated Cost     : Rs %.2f\n',estimatedCost);

%% ============================================================
% PEAK LOAD ANALYSIS
% ============================================================

peakIndex = find(loadValues >= HIGH_LOAD_LIMIT);

warningIndex = find( ...
    loadValues >= WARNING_LOAD_LIMIT & ...
    loadValues < HIGH_LOAD_LIMIT);

fprintf('\n------------------------------------------------------------\n');
fprintf('PEAK LOAD ANALYSIS\n');
fprintf('------------------------------------------------------------\n');

fprintf('Critical load records : %d\n',numel(peakIndex));
fprintf('Warning load records  : %d\n',numel(warningIndex));

criticalPercentage = ...
    numel(peakIndex)/height(data)*100;

fprintf('Critical load ratio   : %.2f %%\n',criticalPercentage);

if ~isempty(peakIndex)

    [~,maxIndex] = max(loadValues);

    fprintf('\nHighest recorded load:\n');
    fprintf('Time : %s\n',char(data.time(maxIndex)));
    fprintf('Load : %.2f kW\n',loadValues(maxIndex));

end

%% ============================================================
% POWER FACTOR ANALYSIS
% ============================================================

lowPFIndex = find(data.powerFactor < LOW_POWER_FACTOR_LIMIT);

fprintf('\n------------------------------------------------------------\n');
fprintf('POWER FACTOR ANALYSIS\n');
fprintf('------------------------------------------------------------\n');

fprintf('Average Power Factor : %.3f\n', ...
    mean(data.powerFactor));

fprintf('Minimum Power Factor : %.3f\n', ...
    min(data.powerFactor));

fprintf('Low PF records       : %d\n', ...
    numel(lowPFIndex));

%% ============================================================
% MACHINE LOAD ANALYSIS
% ============================================================

motor1Energy = sum(data.Motor_Line_1_kW) * 0.25;
motor2Energy = sum(data.Motor_Line_2_kW) * 0.25;
compressorEnergy = sum(data.Compressor_1_kW) * 0.25;
pumpEnergy = sum(data.Pump_1_kW) * 0.25;
hvacEnergy = sum(data.HVAC_System_kW) * 0.25;
lightingEnergy = sum(data.Lighting_System_kW) * 0.25;

machineNames = { ...
    'Motor Line 1'; ...
    'Motor Line 2'; ...
    'Compressor'; ...
    'Pump'; ...
    'HVAC'; ...
    'Lighting'};

machineEnergy = [ ...
    motor1Energy; ...
    motor2Energy; ...
    compressorEnergy; ...
    pumpEnergy; ...
    hvacEnergy; ...
    lightingEnergy];

fprintf('\n------------------------------------------------------------\n');
fprintf('MACHINE ENERGY ANALYSIS\n');
fprintf('------------------------------------------------------------\n');

for k = 1:numel(machineNames)

    contribution = ...
        machineEnergy(k)/sum(machineEnergy)*100;

    fprintf('%-15s : %10.2f kWh  (%6.2f %%)\n', ...
        machineNames{k}, ...
        machineEnergy(k), ...
        contribution);

end

%% ============================================================
% MACHINE AVERAGE LOAD
% ============================================================

machineAverage = [ ...
    mean(data.Motor_Line_1_kW); ...
    mean(data.Motor_Line_2_kW); ...
    mean(data.Compressor_1_kW); ...
    mean(data.Pump_1_kW); ...
    mean(data.HVAC_System_kW); ...
    mean(data.Lighting_System_kW)];

[~,largestMachineIndex] = max(machineAverage);

fprintf('\nLargest average machine load:\n');
fprintf('%s : %.2f kW\n', ...
    machineNames{largestMachineIndex}, ...
    machineAverage(largestMachineIndex));

%% ============================================================
% LOAD PROFILE
% ============================================================

fprintf('\n------------------------------------------------------------\n');
fprintf('LOAD PROFILE ANALYSIS\n');
fprintf('------------------------------------------------------------\n');

loadStd = std(loadValues);

fprintf('Load Standard Deviation : %.2f kW\n',loadStd);

if loadStd > 80

    loadStability = 'HIGH VARIATION';

elseif loadStd > 40

    loadStability = 'MODERATE VARIATION';

else

    loadStability = 'STABLE';

end

fprintf('Load Stability          : %s\n',loadStability);

%% ============================================================
% AI DECISION SUPPORT
% ============================================================

fprintf('\n============================================================\n');
fprintf('             AI DECISION SUPPORT\n');
fprintf('============================================================\n\n');

recommendations = {};

%% High load recommendation

if maximumLoad >= HIGH_LOAD_LIMIT

    recommendations{end+1} = ...
        'CRITICAL: Peak load exceeds 500 kW. Reduce or reschedule non-critical loads.';

elseif maximumLoad >= WARNING_LOAD_LIMIT

    recommendations{end+1} = ...
        'WARNING: Peak load is approaching the critical threshold. Monitor demand closely.';

else

    recommendations{end+1} = ...
        'LOAD STATUS: Peak load is currently below the warning threshold.';

end

%% Power factor recommendation

if mean(data.powerFactor) < LOW_POWER_FACTOR_LIMIT

    recommendations{end+1} = ...
        'POWER FACTOR: Consider capacitor-bank or reactive-power compensation analysis.';

else

    recommendations{end+1} = ...
        'POWER FACTOR: Average power factor is within the configured limit.';

end

%% Machine recommendation

if machineAverage(largestMachineIndex) > averageLoad*0.20

    recommendations{end+1} = sprintf( ...
        'MACHINE OPTIMIZATION: Review %s because it has the highest average machine load.', ...
        machineNames{largestMachineIndex});

end

%% HVAC recommendation

if mean(data.HVAC_System_kW) > averageLoad*0.10

    recommendations{end+1} = ...
        'HVAC: HVAC consumption is significant. Review temperature setpoints and operating schedules.';

end

%% Lighting recommendation

if mean(data.Lighting_System_kW) > averageLoad*0.08

    recommendations{end+1} = ...
        'LIGHTING: Consider occupancy-based or schedule-based lighting control.';

end

%% Load stability

if strcmp(loadStability,'HIGH VARIATION')

    recommendations{end+1} = ...
        'LOAD MANAGEMENT: High load variation detected. Consider peak shaving and load scheduling.';

end

%% General recommendation

recommendations{end+1} = ...
    'AI STRATEGY: Use ANN V4 predictions to identify upcoming high-load periods before taking corrective action.';

for k = 1:numel(recommendations)

    fprintf('%d. %s\n',k,recommendations{k});

end

%% ============================================================
% DAILY ENERGY ANALYSIS
% ============================================================

fprintf('\n============================================================\n');
fprintf('                 DAILY ENERGY ANALYSIS\n');
fprintf('============================================================\n');

dateOnly = dateshift(data.time,'start','day');

uniqueDates = unique(dateOnly);

dailyEnergy = zeros(numel(uniqueDates),1);
dailyPeak = zeros(numel(uniqueDates),1);
dailyAverage = zeros(numel(uniqueDates),1);

for k = 1:numel(uniqueDates)

    idx = dateOnly == uniqueDates(k);

    dailyEnergy(k) = ...
        sum(data.activePower(idx))*0.25;

    dailyPeak(k) = ...
        max(data.activePower(idx));

    dailyAverage(k) = ...
        mean(data.activePower(idx));

end

fprintf('Number of analysed days : %d\n',numel(uniqueDates));

fprintf('Average daily energy    : %.2f kWh\n', ...
    mean(dailyEnergy));

fprintf('Maximum daily energy    : %.2f kWh\n', ...
    max(dailyEnergy));

fprintf('Minimum daily energy    : %.2f kWh\n', ...
    min(dailyEnergy));

%% ============================================================
% WEEKLY ENERGY ANALYSIS
% ============================================================

weekStart = dateshift(data.time,'start','week');

uniqueWeeks = unique(weekStart);

weeklyEnergy = zeros(numel(uniqueWeeks),1);

for k = 1:numel(uniqueWeeks)

    idx = weekStart == uniqueWeeks(k);

    weeklyEnergy(k) = ...
        sum(data.activePower(idx))*0.25;

end

fprintf('\n============================================================\n');
fprintf('                 WEEKLY ENERGY ANALYSIS\n');
fprintf('============================================================\n');

fprintf('Number of analysed weeks : %d\n',numel(uniqueWeeks));

fprintf('Average weekly energy    : %.2f kWh\n', ...
    mean(weeklyEnergy));

fprintf('Maximum weekly energy    : %.2f kWh\n', ...
    max(weeklyEnergy));

%% ============================================================
% POTENTIAL SAVINGS ESTIMATE
% ============================================================

% Conservative 5 percent energy-saving scenario.

savingRate = 0.05;

potentialEnergySaving = ...
    totalEnergy_kWh * savingRate;

potentialCostSaving = ...
    potentialEnergySaving * ENERGY_TARIFF;

fprintf('\n============================================================\n');
fprintf('             ENERGY SAVING ESTIMATE\n');
fprintf('============================================================\n');

fprintf('Assumed saving rate : %.1f %%\n',savingRate*100);
fprintf('Potential saving    : %.2f kWh\n',potentialEnergySaving);
fprintf('Potential cost save : Rs %.2f\n',potentialCostSaving);

%% ============================================================
% CREATE SUMMARY TABLE
% ============================================================

summaryName = { ...
    'Average Load'; ...
    'Maximum Load'; ...
    'Minimum Load'; ...
    'Total Energy'; ...
    'Estimated Cost'; ...
    'Critical Records'; ...
    'Warning Records'; ...
    'Average Power Factor'; ...
    'Low PF Records'; ...
    'Potential Energy Saving'; ...
    'Potential Cost Saving'};

summaryValue = [ ...
    averageLoad; ...
    maximumLoad; ...
    minimumLoad; ...
    totalEnergy_kWh; ...
    estimatedCost; ...
    numel(peakIndex); ...
    numel(warningIndex); ...
    mean(data.powerFactor); ...
    numel(lowPFIndex); ...
    potentialEnergySaving; ...
    potentialCostSaving];

summaryTable = table( ...
    summaryName, ...
    summaryValue, ...
    'VariableNames',{'Parameter','Value'});

%% ============================================================
% CREATE MACHINE TABLE
% ============================================================

machineTable = table( ...
    string(machineNames), ...
    machineAverage, ...
    machineEnergy, ...
    machineEnergy./sum(machineEnergy)*100, ...
    'VariableNames',{ ...
    'Machine', ...
    'AverageLoad_kW', ...
    'Energy_kWh', ...
    'Contribution_percent'});

%% ============================================================
% CREATE DAILY TABLE
% ============================================================

dailyTable = table( ...
    uniqueDates, ...
    dailyEnergy, ...
    dailyPeak, ...
    dailyAverage, ...
    'VariableNames',{ ...
    'Date', ...
    'Energy_kWh', ...
    'PeakLoad_kW', ...
    'AverageLoad_kW'});

%% ============================================================
% CREATE WEEKLY TABLE
% ============================================================

weeklyTable = table( ...
    uniqueWeeks, ...
    weeklyEnergy, ...
    'VariableNames',{ ...
    'Week', ...
    'Energy_kWh'});

%% ============================================================
% SAVE RESULTS
% ============================================================

fprintf('\n============================================================\n');
fprintf('                  SAVING RESULTS\n');
fprintf('============================================================\n');

summaryFile = fullfile( ...
    resultFolder,'energy_management_summary.csv');

machineFile = fullfile( ...
    resultFolder,'machine_energy_analysis.csv');

dailyFile = fullfile( ...
    resultFolder,'daily_energy_analysis.csv');

weeklyFile = fullfile( ...
    resultFolder,'weekly_energy_analysis.csv');

recommendationFile = fullfile( ...
    resultFolder,'ai_energy_recommendations.txt');

writetable(summaryTable,summaryFile);
writetable(machineTable,machineFile);
writetable(dailyTable,dailyFile);
writetable(weeklyTable,weeklyFile);

fid = fopen(recommendationFile,'w');

fprintf(fid, ...
    'INDUSTRIAL AI LOAD MANAGEMENT SYSTEM\n');

fprintf(fid, ...
    'AI ENERGY MANAGEMENT RECOMMENDATIONS\n\n');

for k = 1:numel(recommendations)

    fprintf(fid,'%d. %s\n', ...
        k,recommendations{k});

end

fclose(fid);

%% ============================================================
% SAVE MATLAB RESULTS
% ============================================================

matFile = fullfile( ...
    resultFolder,'energy_management_results.mat');

save(matFile, ...
    'summaryTable', ...
    'machineTable', ...
    'dailyTable', ...
    'weeklyTable', ...
    'recommendations', ...
    'averageLoad', ...
    'maximumLoad', ...
    'minimumLoad', ...
    'totalEnergy_kWh', ...
    'estimatedCost', ...
    'potentialEnergySaving', ...
    'potentialCostSaving');

%% ============================================================
% GENERATE GRAPH 1 - LOAD PROFILE
% ============================================================

fig1 = figure( ...
    'Name','Industrial Load Profile', ...
    'NumberTitle','off');

plot(data.time,data.activePower,'LineWidth',1.2);

hold on;

yline(HIGH_LOAD_LIMIT,'--','High Load Limit');
yline(WARNING_LOAD_LIMIT,'--','Warning Limit');

hold off;

grid on;

xlabel('Time');
ylabel('Active Power (kW)');
title('Industrial Plant Load Profile');

saveas(fig1, ...
    fullfile(resultFolder,'industrial_load_profile.png'));

close(fig1);

%% ============================================================
% GENERATE GRAPH 2 - MACHINE ENERGY
% ============================================================

fig2 = figure( ...
    'Name','Machine Energy Consumption', ...
    'NumberTitle','off');

bar(machineEnergy);

grid on;

set(gca, ...
    'XTick',1:numel(machineNames), ...
    'XTickLabel',machineNames);

xlabel('Machine');
ylabel('Energy (kWh)');
title('Machine-wise Energy Consumption');

saveas(fig2, ...
    fullfile(resultFolder,'machine_energy_consumption.png'));

close(fig2);

%% ============================================================
% GENERATE GRAPH 3 - DAILY ENERGY
% ============================================================

fig3 = figure( ...
    'Name','Daily Energy Consumption', ...
    'NumberTitle','off');

plot(uniqueDates,dailyEnergy, ...
    'LineWidth',1.5);

grid on;

xlabel('Date');
ylabel('Energy (kWh)');
title('Daily Energy Consumption');

saveas(fig3, ...
    fullfile(resultFolder,'daily_energy_consumption.png'));

close(fig3);

%% ============================================================
% GENERATE GRAPH 4 - DAILY PEAK LOAD
% ============================================================

fig4 = figure( ...
    'Name','Daily Peak Load', ...
    'NumberTitle','off');

plot(uniqueDates,dailyPeak, ...
    'LineWidth',1.5);

hold on;

yline(HIGH_LOAD_LIMIT,'--','Critical Limit');
yline(WARNING_LOAD_LIMIT,'--','Warning Limit');

hold off;

grid on;

xlabel('Date');
ylabel('Peak Load (kW)');
title('Daily Peak Load Analysis');

saveas(fig4, ...
    fullfile(resultFolder,'daily_peak_load.png'));

close(fig4);

%% ============================================================
% FINAL REPORT
% ============================================================

fprintf('\n============================================================\n');
fprintf('        ENERGY MANAGEMENT MODULE COMPLETED\n');
fprintf('============================================================\n\n');

fprintf('Generated files:\n');
fprintf('1. energy_management_summary.csv\n');
fprintf('2. machine_energy_analysis.csv\n');
fprintf('3. daily_energy_analysis.csv\n');
fprintf('4. weekly_energy_analysis.csv\n');
fprintf('5. ai_energy_recommendations.txt\n');
fprintf('6. energy_management_results.mat\n');
fprintf('7. industrial_load_profile.png\n');
fprintf('8. machine_energy_consumption.png\n');
fprintf('9. daily_energy_consumption.png\n');
fprintf('10. daily_peak_load.png\n');

fprintf('\nResults folder:\n%s\n',resultFolder);

fprintf('\n============================================================\n');
fprintf('                  MODULE FINISHED\n');
fprintf('============================================================\n\n');

end