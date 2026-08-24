%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% Industrial Electrical Dataset Generator
% Version 1.0

clc;
clear;
close all;

%% Project paths

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

outputFolder = fullfile(projectRoot, 'data', 'simulated');

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

%% Dataset configuration

rng(42);                         % Reproducible dataset

startDate = datetime(2025,1,1,0,0,0);
endDate   = datetime(2025,12,31,23,45,0);

sampleTime = minutes(15);

time = (startDate:sampleTime:endDate)';

N = length(time);

%% Industrial plant configuration

plants = ["Plant_A"];

sections = ["Production"; "Utilities"; "HVAC"; "Auxiliary"];

machines = [ ...
    "Motor_Line_1"
    "Motor_Line_2"
    "Compressor_1"
    "Pump_1"
    "HVAC_System"
    "Lighting_System"
    ];

numMachines = length(machines);

%% Create machine assignments

machineID = randi(numMachines, N, 1);

machineName = machines(machineID);

sectionID = zeros(N,1);

for i = 1:N

    switch machineID(i)

        case {1,2}
            sectionID(i) = 1;

        case {3,4}
            sectionID(i) = 2;

        case 5
            sectionID(i) = 3;

        case 6
            sectionID(i) = 4;

    end

end

sectionName = sections(sectionID);

plantName = repmat(plants, N, 1);

%% Time-related features

hour = hour(time);
dayOfWeek = weekday(time);

isWorkingHour = (hour >= 8 & hour < 18);

isWeekend = (dayOfWeek == 1 | dayOfWeek == 7);

%% Production load

productionLoad = zeros(N,1);

productionLoad(isWorkingHour & ~isWeekend) = ...
    70 + 20*sin((hour(isWorkingHour & ~isWeekend)-8)/10*pi) ...
    + 8*randn(sum(isWorkingHour & ~isWeekend),1);

productionLoad(~isWorkingHour | isWeekend) = ...
    20 + 5*randn(sum(~isWorkingHour | isWeekend),1);

productionLoad = max(0,min(100,productionLoad));

%% Environmental temperature

temperature = ...
    28 ...
    + 6*sin(2*pi*(hour-14)/24) ...
    + 4*sin(2*pi*(day(time,'dayofyear'))/365) ...
    + 1.5*randn(N,1);

%% Base electrical parameters

voltageNominal = 415;

voltageL1 = voltageNominal + 3*randn(N,1);
voltageL2 = voltageNominal + 3*randn(N,1);
voltageL3 = voltageNominal + 3*randn(N,1);

%% Machine power ratings

machineRating = [ ...
    150;    % Motor line 1
    180;    % Motor line 2
    120;    % Compressor
    80;     % Pump
    100;    % HVAC
    40      % Lighting
    ];

%% Active power

activePower = zeros(N,1);

for i = 1:N

    rating = machineRating(machineID(i));

    if productionLoad(i) > 0

        basePower = rating * ...
            (0.25 + 0.75*productionLoad(i)/100);

    else

        basePower = rating * 0.10;

    end

    activePower(i) = basePower + ...
        rating*0.05*randn;

end

activePower = max(activePower,1);

%% Reactive power

powerFactor = ...
    0.82 ...
    + 0.10*(productionLoad/100) ...
    + 0.02*randn(N,1);

powerFactor = max(0.70,min(0.99,powerFactor));

reactivePower = activePower .* ...
    tan(acos(powerFactor));

%% Apparent power

apparentPower = sqrt( ...
    activePower.^2 + reactivePower.^2);

%% Three-phase current

currentAverage = ...
    apparentPower*1000 ./ ...
    (sqrt(3)*voltageNominal);

currentL1 = currentAverage .* ...
    (1 + 0.02*randn(N,1));

currentL2 = currentAverage .* ...
    (1 + 0.02*randn(N,1));

currentL3 = currentAverage .* ...
    (1 + 0.02*randn(N,1));

%% Frequency

frequency = 50 + 0.03*randn(N,1);

%% Energy calculation

energyInterval = activePower * ...
    minutes(sampleTime)/(60);

cumulativeEnergy = cumsum(energyInterval);

%% Machine operating status

machineStatus = strings(N,1);

for i = 1:N

    if productionLoad(i) > 30
        machineStatus(i) = "RUNNING";
    else
        machineStatus(i) = "IDLE";
    end

end

%% Voltage imbalance

voltageImbalance = ...
    (max([voltageL1'; voltageL2'; voltageL3'])' - ...
     min([voltageL1'; voltageL2'; voltageL3'])') ...
     ./ voltageNominal * 100;

%% Current imbalance

currentImbalance = ...
    (max([currentL1'; currentL2'; currentL3'])' - ...
     min([currentL1'; currentL2'; currentL3'])') ...
     ./ max(currentAverage,1) * 100;

%% Harmonic indicators

THD_V = 1.5 + 0.5*randn(N,1);
THD_I = 3.0 + 1.0*randn(N,1);

THD_V = max(0,THD_V);
THD_I = max(0,THD_I);

%% Abnormal event generation

anomalyFlag = zeros(N,1);

numAnomalies = round(0.01*N);

anomalyIndex = randperm(N,numAnomalies);

anomalyFlag(anomalyIndex) = 1;

activePower(anomalyIndex) = ...
    activePower(anomalyIndex) .* ...
    (1.30 + 0.20*rand(numAnomalies,1));

currentL1(anomalyIndex) = ...
    currentL1(anomalyIndex) .* 1.20;

currentL2(anomalyIndex) = ...
    currentL2(anomalyIndex) .* 1.20;

currentL3(anomalyIndex) = ...
    currentL3(anomalyIndex) .* 1.20;

%% Recalculate electrical quantities after anomalies

reactivePower = activePower .* ...
    tan(acos(powerFactor));

apparentPower = sqrt( ...
    activePower.^2 + reactivePower.^2);

%% Create table

IndustrialData = table( ...
    time, ...
    plantName, ...
    sectionName, ...
    machineName, ...
    hour, ...
    dayOfWeek, ...
    temperature, ...
    productionLoad, ...
    voltageL1, ...
    voltageL2, ...
    voltageL3, ...
    currentL1, ...
    currentL2, ...
    currentL3, ...
    activePower, ...
    reactivePower, ...
    apparentPower, ...
    powerFactor, ...
    frequency, ...
    energyInterval, ...
    cumulativeEnergy, ...
    machineStatus, ...
    voltageImbalance, ...
    currentImbalance, ...
    THD_V, ...
    THD_I, ...
    anomalyFlag);

%% Save dataset

outputFile = fullfile( ...
    outputFolder, ...
    'industrial_electrical_dataset.csv');

writetable(IndustrialData,outputFile);

%% Display information

fprintf('\n=============================================\n');
fprintf(' INDUSTRIAL DATASET GENERATION COMPLETED\n');
fprintf('=============================================\n');

fprintf('Number of records : %d\n',height(IndustrialData));
fprintf('Number of variables: %d\n',width(IndustrialData));

fprintf('\nDataset saved to:\n%s\n',outputFile);

fprintf('\nAnomalous records: %d\n',sum(anomalyFlag));

%% Basic visualization

figure;

plot(time,activePower);

grid on;

xlabel('Time');
ylabel('Active Power (kW)');

title('Industrial Electrical Load - Simulated');

%% End