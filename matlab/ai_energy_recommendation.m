function [status,recommendation,priority] = ...
    ai_energy_recommendation(currentLoad,predictedLoad)

%% ============================================================
% AI ENERGY MANAGEMENT RECOMMENDATION ENGINE
% ANN V6 Forecast Decision Support
%% ============================================================

loadChange = predictedLoad - currentLoad;

%% Determine operating condition

if predictedLoad >= 500

    status = 'CRITICAL';

    recommendation = ...
        'Immediately reduce non-essential loads and inspect high-load equipment.';

    priority = 'HIGH';

elseif predictedLoad >= 450

    status = 'WARNING';

    recommendation = ...
        'Monitor major loads and consider shifting non-critical operations.';

    priority = 'MEDIUM';

elseif loadChange > 30

    status = 'RISING';

    recommendation = ...
        'Load is increasing rapidly. Monitor motors, compressors and pumps.';

    priority = 'MEDIUM';

elseif loadChange < -30

    status = 'FALLING';

    recommendation = ...
        'Load is decreasing. Suitable period for planned energy-intensive operations.';

    priority = 'LOW';

else

    status = 'NORMAL';

    recommendation = ...
        'Load condition is stable. Continue normal industrial operation.';

    priority = 'LOW';

end

end