%% INDUSTRIAL AI LOAD MANAGEMENT SYSTEM
% Industrial Electrical Dataset Generator - Version 2
% Multi-machine industrial plant
% 15-minute measurements
% Plant-level load forecasting dataset

clc;
clear;
close all;

fprintf('\n=============================================\n');
fprintf(' INDUSTRIAL DATASET V2 GENERATOR\n');
fprintf('=============================================\n');

%% Project paths

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));

outputFolder = fullfile( ...
    projectRoot, ...
    'data', ...
    'simulated');

if ~exist(outputFolder,'dir')
    mkdir(outputFolder);
end

%% Dataset configuration

rng(42);

startDate = datetime(2025,1,1,0,0,0);
endDate   = datetime(2025,12,31,23,45,0);

sampleTime = minutes(15);

time = (startDate:sampleTime:endDate)';

N = length(time);

%% Plant configuration

plantName = repmat("PLANT_A",N,1);

%% Time information

hourValue = hour(time);
minuteValue = minute(time);

dayOfWeek = weekday(time);

dayOfYear = day(time,'dayofyear');

isWeekend = dayOfWeek == 1 | dayOfWeek == 7;

isWorkingHour = ...
    hourValue >= 8 & hourValue < 18 & ~isWeekend;

isShift1 = ...
    hourValue >= 6 & hourValue < 14 & ~isWeekend;

isShift2 = ...
    hourValue >= 14 & hourValue < 22 & ~isWeekend;

isNight = ...
    ~isShift1 & ~isShift2;

%% Production level

productionLoad = zeros(N,1);

workingIndex = isWorkingHour;

productionLoad(workingIndex) = ...
    75 ...
    + 12*sin((hourValue(workingIndex)-8)/10*pi) ...
    + 5*randn(sum(workingIndex),1);

nonWorkingIndex = ~workingIndex;

productionLoad(nonWorkingIndex) = ...
    20 + 4*randn(sum(nonWorkingIndex),1);

productionLoad = max(0,min(100,productionLoad));

%% Temperature

temperature = ...
    29 ...
    + 5*sin(2*pi*(hourValue-14)/24) ...
    + 3*sin(2*pi*dayOfYear/365) ...
    + 1.5*randn(N,1);

%% Base machine ratings

motor1Rating = 150;
motor2Rating = 180;
compressorRating = 120;
pumpRating = 80;
hvacRating = 100;
lightingRating = 40;

%% Machine operating factors

motor1Factor = zeros(N,1);
motor2Factor = zeros(N,1);
compressorFactor = zeros(N,1);
pumpFactor = zeros(N,1);
hvacFactor = zeros(N,1);
lightingFactor = zeros(N,1);

%% Motor Line 1

motor1Factor(isShift1 | isShift2) = ...
    0.55 + 0.35*productionLoad(isShift1 | isShift2)/100;

motor1Factor(isNight) = 0.08;

%% Motor Line 2

motor2Factor(isShift1 | isShift2) = ...
    0.50 + 0.40*productionLoad(isShift1 | isShift2)/100;

motor2Factor(isNight) = 0.06;

%% Compressor

compressorFactor(isWorkingHour) = ...
    0.45 + 0.40*productionLoad(isWorkingHour)/100;

compressorFactor(~isWorkingHour) = 0.18;

%% Pump

pumpFactor(isWorkingHour) = ...
    0.35 + 0.35*productionLoad(isWorkingHour)/100;

pumpFactor(~isWorkingHour) = 0.12;

%% HVAC

temperatureEffect = ...
    max(0,temperature-24)/15;

hvacFactor = ...
    0.25 + 0.50*temperatureEffect;

hvacFactor(~isWorkingHour) = ...
    0.15 + 0.20*temperatureEffect(~isWorkingHour);

%% Lighting

lightingFactor(isWorkingHour) = 0.75;

lightingFactor(~isWorkingHour) = 0.25;

%% Add realistic operating variation

motor1Factor = motor1Factor .* ...
    (1 + 0.04*randn(N,1));

motor2Factor = motor2Factor .* ...
    (1 + 0.04*randn(N,1));

compressorFactor = compressorFactor .* ...
    (1 + 0.05*randn(N,1));

pumpFactor = pumpFactor .* ...
    (1 + 0.05*randn(N,1));

hvacFactor = hvacFactor .* ...
    (1 + 0.05*randn(N,1));

lightingFactor = lightingFactor .* ...
    (1 + 0.03*randn(N,1));

%% Limit operating factors

motor1Factor = max(0,min(1,motor1Factor));
motor2Factor = max(0,min(1,motor2Factor));
compressorFactor = max(0,min(1,compressorFactor));
pumpFactor = max(0,min(1,pumpFactor));
hvacFactor = max(0,min(1,hvacFactor));
lightingFactor = max(0,min(1,lightingFactor));

%% Machine active power

Motor_Line_1_kW = ...
    motor1Rating .* motor1Factor;

Motor_Line_2_kW = ...
    motor2Rating .* motor2Factor;

Compressor_1_kW = ...
    compressorRating .* compressorFactor;

Pump_1_kW = ...
    pumpRating .* pumpFactor;

HVAC_System_kW = ...
    hvacRating .* hvacFactor;

Lighting_System_kW = ...
    lightingRating .* lightingFactor;

%% Small random measurement variation

Motor_Line_1_kW = ...
    max(0,Motor_Line_1_kW + 3*randn(N,1));

Motor_Line_2_kW = ...
    max(0,Motor_Line_2_kW + 3*randn(N,1));

Compressor_1_kW = ...
    max(0,Compressor_1_kW + 2*randn(N,1));

Pump_1_kW = ...
    max(0,Pump_1_kW + 1.5*randn(N,1));

HVAC_System_kW = ...
    max(0,HVAC_System_kW + 1.5*randn(N,1));

Lighting_System_kW = ...
    max(0,Lighting_System_kW + 0.5*randn(N,1));

%% Total plant active power

activePower = ...
    Motor_Line_1_kW ...
    + Motor_Line_2_kW ...
    + Compressor_1_kW ...
    + Pump_1_kW ...
    + HVAC_System_kW ...
    + Lighting_System_kW;

%% Power factor

powerFactor = ...
    0.88 ...
    + 0.06*(productionLoad/100) ...
    - 0.02*(temperatureEffect) ...
    + 0.015*randn(N,1);

powerFactor = max(0.75,min(0.99,powerFactor));

%% Reactive power

reactivePower = ...
    activePower .* tan(acos(powerFactor));

%% Apparent power

apparentPower = ...
    sqrt(activePower.^2 + reactivePower.^2);

%% Three-phase voltage

voltageNominal = 415;

voltageL1 = ...
    voltageNominal + 2.5*randn(N,1);

voltageL2 = ...
    voltageNominal + 2.5*randn(N,1);

voltageL3 = ...
    voltageNominal + 2.5*randn(N,1);

%% Three-phase current

currentAverage = ...
    apparentPower*1000 ./ ...
    (sqrt(3)*voltageNominal);

currentL1 = ...
    currentAverage .* (1 + 0.015*randn(N,1));

currentL2 = ...
    currentAverage .* (1 + 0.015*randn(N,1));

currentL3 = ...
    currentAverage .* (1 + 0.015*randn(N,1));

%% Frequency

frequency = ...
    50 + 0.02*randn(N,1);

%% Voltage imbalance

voltageMaximum = ...
    max([voltageL1 voltageL2 voltageL3],[],2);

voltageMinimum = ...
    min([voltageL1 voltageL2 voltageL3],[],2);

voltageImbalance = ...
    (voltageMaximum-voltageMinimum) ...
    ./ voltageNominal * 100;

%% Current imbalance

currentMaximum = ...
    max([currentL1 currentL2 currentL3],[],2);

currentMinimum = ...
    min([currentL1 currentL2 currentL3],[],2);

currentImbalance = ...
    (currentMaximum-currentMinimum) ...
    ./ max(currentAverage,1) * 100;

%% THD indicators

THD_V = max(0,1.5 + 0.3*randn(N,1));

THD_I = max(0,3.0 + 0.7*randn(N,1));

%% Energy consumption

energyInterval_kWh = ...
    activePower * 0.25;

cumulativeEnergy_kWh = ...
    cumsum(energyInterval_kWh);

%% Plant operating status

machineStatus = strings(N,1);

machineStatus(isWorkingHour) = "RUNNING";

machineStatus(~isWorkingHour) = "PARTIAL_LOAD";

%% Machine count

activeMachineCount = zeros(N,1);

activeMachineCount = ...
    (Motor_Line_1_kW > 20) ...
    + (Motor_Line_2_kW > 20) ...
    + (Compressor_1_kW > 15) ...
    + (Pump_1_kW > 10) ...
    + (HVAC_System_kW > 10) ...
    + (Lighting_System_kW > 5);

%% Abnormal operating events

anomalyFlag = zeros(N,1);

anomalyType = repmat("NORMAL",N,1);

numberOfAnomalies = round(0.015*N);

anomalyIndex = randperm(N,numberOfAnomalies);

for i = 1:length(anomalyIndex)

    index = anomalyIndex(i);

    eventType = randi(4);

    switch eventType

        case 1

            % Motor overload-like event

            Motor_Line_1_kW(index) = ...
                Motor_Line_1_kW(index)*1.35;

            anomalyType(index) = ...
                "MOTOR_OVERLOAD_PATTERN";

        case 2

            % Compressor abnormal consumption

            Compressor_1_kW(index) = ...
                Compressor_1_kW(index)*1.45;

            anomalyType(index) = ...
                "COMPRESSOR_ABNORMAL_PATTERN";

        case 3

            % Voltage abnormality

            voltageL1(index) = ...
                voltageL1(index)*0.94;

            anomalyType(index) = ...
                "VOLTAGE_ABNORMALITY";

        case 4

            % Sudden plant load increase

            activePower(index) = ...
                activePower(index)*1.30;

            anomalyType(index) = ...
                "SUDDEN_LOAD_INCREASE";

    end

    anomalyFlag(index) = 1;

end

%% Recalculate total power after machine events

activePower = ...
    Motor_Line_1_kW ...
    + Motor_Line_2_kW ...
    + Compressor_1_kW ...
    + Pump_1_kW ...
    + HVAC_System_kW ...
    + Lighting_System_kW;

%% Recalculate reactive and apparent power

reactivePower = ...
    activePower .* tan(acos(powerFactor));

apparentPower = ...
    sqrt(activePower.^2 + reactivePower.^2);

%% Recalculate current

currentAverage = ...
    apparentPower*1000 ./ ...
    (sqrt(3)*voltageNominal);

currentL1 = ...
    currentAverage .* (1 + 0.015*randn(N,1));

currentL2 = ...
    currentAverage .* (1 + 0.015*randn(N,1));

currentL3 = ...
    currentAverage .* (1 + 0.015*randn(N,1));

%% Create dataset table

IndustrialDataV2 = table( ...
    time, ...
    plantName, ...
    hourValue, ...
    minuteValue, ...
    dayOfWeek, ...
    dayOfYear, ...
    isWeekend, ...
    isWorkingHour, ...
    isShift1, ...
    isShift2, ...
    temperature, ...
    productionLoad, ...
    Motor_Line_1_kW, ...
    Motor_Line_2_kW, ...
    Compressor_1_kW, ...
    Pump_1_kW, ...
    HVAC_System_kW, ...
    Lighting_System_kW, ...
    activePower, ...
    reactivePower, ...
    apparentPower, ...
    voltageL1, ...
    voltageL2, ...
    voltageL3, ...
    currentL1, ...
    currentL2, ...
    currentL3, ...
    powerFactor, ...
    frequency, ...
    energyInterval_kWh, ...
    cumulativeEnergy_kWh, ...
    voltageImbalance, ...
    currentImbalance, ...
    THD_V, ...
    THD_I, ...
    activeMachineCount, ...
    machineStatus, ...
    anomalyFlag, ...
    anomalyType);

%% Save V2 dataset

outputFile = fullfile( ...
    outputFolder, ...
    'industrial_electrical_dataset_v2.csv');

writetable(IndustrialDataV2,outputFile);

%% Display information

fprintf('\n=============================================\n');
fprintf(' DATASET V2 GENERATED SUCCESSFULLY\n');
fprintf('=============================================\n');

fprintf('\nRecords   : %d\n',height(IndustrialDataV2));

fprintf('Variables : %d\n',width(IndustrialDataV2));

fprintf('\nTotal plant load range:\n');

fprintf('Minimum: %.2f kW\n',min(activePower));

fprintf('Maximum: %.2f kW\n',max(activePower));

fprintf('Average: %.2f kW\n',mean(activePower));

fprintf('\nAnomalous records: %d\n',sum(anomalyFlag));

fprintf('\nDataset saved to:\n');

fprintf('%s\n',outputFile);

%% Plot plant load

figure;

plot(time,activePower);

grid on;

xlabel('Time');

ylabel('Total Plant Load (kW)');

title('Industrial Plant Total Electrical Load - Dataset V2');

%% Plot machine contributions

figure;

plot(time,Motor_Line_1_kW);

hold on;

plot(time,Motor_Line_2_kW);

plot(time,Compressor_1_kW);

plot(time,Pump_1_kW);

plot(time,HVAC_System_kW);

plot(time,Lighting_System_kW);

grid on;

xlabel('Time');

ylabel('Power (kW)');

title('Individual Industrial Machine Loads');

legend( ...
    'Motor Line 1', ...
    'Motor Line 2', ...
    'Compressor', ...
    'Pump', ...
    'HVAC', ...
    'Lighting');

%% Plot production vs total load

figure;

plot(time,productionLoad);

hold on;

plot(time,activePower);

grid on;

xlabel('Time');

ylabel('Value');

title('Production Load vs Total Electrical Load');

legend('Production Load (%)','Electrical Load (kW)');

%% Final message

fprintf('\n=============================================\n');
fprintf(' INDUSTRIAL DATASET V2 READY\n');
fprintf('=============================================\n');