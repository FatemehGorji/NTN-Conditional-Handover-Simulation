clc;
clear;
close all;

%% STEP 1: Satellite and cell parameters

satellite_altitude = 600;    % km
satellite_speed = 7.56;      % km/s
beam_diameter = 50;         % km
carrier_frequency = 2;     % GHz
bandwidth = 20;             % MHz
number_of_UEs = 1;

cells = {'A', 'B', 'C', 'D'};


%% STEP 2: Calculate cell crossing time

crossing_time = beam_diameter / satellite_speed;

fprintf('Satellite altitude: %d km\n', satellite_altitude);
fprintf('Satellite speed: %.2f km/s\n', satellite_speed);
fprintf('Cell crossing time: %.2f seconds\n', crossing_time);


%% STEP 3: Count handovers

handover_count = 0;

fprintf('\nHANDOVER SEQUENCE\n');

for i = 1:length(cells)-1

    source = cells{i};
    target = cells{i+1};

    handover_time = i * crossing_time;

    fprintf('Handover: %s -> %s\n', source, target);
    fprintf('Time: %.2f seconds\n', handover_time);

    handover_count = handover_count + 1;

end

fprintf('Total handovers: %d\n', handover_count);


%% STEP 4: Define signaling messages

signaling_messages = {
    'Measurement Report'
    'Handover Request'
    'Handover ACK'
    'RRC Reconfiguration'
    'RRC Reconfiguration Complete'
    'Synchronization'
    'Handover Success'
};

fprintf('\nSignaling events per handover: %d\n', ...
    length(signaling_messages));


%% STEP 5: Baseline Conditional Handover

baseline_signaling = 0;

fprintf('\nBASELINE CHO\n');

for i = 1:length(cells)-1

    source = cells{i};
    target = cells{i+1};

    fprintf('\nHandover: %s -> %s\n', source, target);

    for j = 1:length(signaling_messages)

        fprintf('%s\n', signaling_messages{j});

        baseline_signaling = baseline_signaling + 1;

    end

end

fprintf('\nTotal baseline signaling: %d\n', ...
    baseline_signaling);


%% STEP 6: Proposed multi-tier CHO

proposed_signaling = 0;

stored_configurations = {};

serving_cell = cells{1};

fprintf('\nPROPOSED MULTI-TIER CHO\n');

% One shared measurement report (assumption)

fprintf('Measurement Report\n');

proposed_signaling = proposed_signaling + 1;


% Prepare future candidate cells

for i = 2:length(cells)

    target = cells{i};

    fprintf('Handover Request: %s -> %s\n', ...
        serving_cell, target);

    proposed_signaling = proposed_signaling + 1;

    fprintf('Handover ACK: %s -> %s\n', ...
        target, serving_cell);

    proposed_signaling = proposed_signaling + 1;

    stored_configurations{end+1} = target;

end


% Deliver configurations together

fprintf('RRC Reconfiguration\n');

proposed_signaling = proposed_signaling + 1;

fprintf('RRC Reconfiguration Complete\n');

proposed_signaling = proposed_signaling + 1;

disp('Stored configurations:');
disp(stored_configurations);


% Execute handovers

for i = 1:length(cells)-1

    source = serving_cell;
    target = cells{i+1};

    if ismember(target, stored_configurations)

        fprintf('\nHandover: %s -> %s\n', ...
            source, target);

        fprintf('Using stored configuration for %s\n', ...
            target);

        fprintf('Synchronization\n');

        proposed_signaling = proposed_signaling + 1;

        % Assume successful target access

        serving_cell = target;

        fprintf('Handover Success\n');

        proposed_signaling = proposed_signaling + 1;

        % Remove used configuration

        index = strcmp(stored_configurations, target);

        stored_configurations(index) = [];

        fprintf('Current serving cell: %s\n', ...
            serving_cell);

    end

end

fprintf('\nTotal proposed signaling: %d\n', ...
    proposed_signaling);


%% STEP 7: Calculate signaling reduction

reduction = ...
    ((baseline_signaling - proposed_signaling) ...
    / baseline_signaling) * 100;

paper_reduction = 33.34;

difference = paper_reduction - reduction;

fprintf('\nFINAL RESULTS\n');

fprintf('Total handovers: %d\n', handover_count);

fprintf('Baseline signaling: %d\n', baseline_signaling);

fprintf('Proposed signaling: %d\n', proposed_signaling);

fprintf('Saved signaling events: %d\n', ...
    baseline_signaling - proposed_signaling);

fprintf('Signaling reduction: %.2f %%\n', reduction);

fprintf('Paper reported reduction: %.2f %%\n', ...
    paper_reduction);

fprintf('Difference: %.2f percentage points\n', ...
    difference);


%% STEP 8: Plot signaling overhead

figure;

bar([baseline_signaling, proposed_signaling]);

xticklabels({'Baseline CHO', 'Proposed CHO'});

ylabel('Number of signaling events');

xlabel('Handover algorithm');

title('Signaling Overhead Comparison');

grid on;


%% STEP 9: Compare with the paper

figure;

bar([reduction, paper_reduction]);

xticklabels({'Our model', 'Research paper'});

ylabel('Signaling reduction (%)');

title('Comparison with the Research Paper');

ylim([0 50]);

grid on;
