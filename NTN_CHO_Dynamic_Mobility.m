
clear;
clc;
close all;

%% STEP 1: Satellite parameters

satellite_altitude = 600; % km
satellite_speed = 7.56;   % km/s

%% STEP 2: Cell parameters

beam_diameter = 50;       % km
beam_radius = beam_diameter / 2;

cell_spacing = 40;        % km

cells = {'A', 'B', 'C', 'D'};

number_of_cells = length(cells);

%% STEP 3: UE position

UE_position = 0;          % km

%% STEP 4: Initial cell positions

initial_positions = [-25, -65, -105, -145];

%% STEP 5: Simulation time

simulation_time = 20;     % seconds
time_step = 0.1;          % seconds

time = 0:time_step:simulation_time;

%% STEP 6: Handover conditions

source_threshold = 22;    % km
target_threshold = 23;    % km

serving_cell = 1;

handover_count = 0;

%% STEP 7: Store simulation results

cell_positions = zeros(length(time), number_of_cells);

distances = zeros(length(time), number_of_cells);

serving_cell_history = zeros(size(time));

handover_times = [];

%% STEP 8: Start simulation

for i = 1:length(time)

    current_time = time(i);

    % Calculate current positions of all cells

    cell_positions(i,:) = initial_positions ...
        + satellite_speed * current_time;

    % Calculate distances between UE and cell centres

    distances(i,:) = abs( ...
        UE_position - cell_positions(i,:));

    % Distance from current serving cell

    source_distance = distances(i, serving_cell);

    % Find the closest cell to the UE

    [target_distance, target_cell] = ...
        min(distances(i,:));

    %% STEP 9: Evaluate handover conditions

    if target_cell ~= serving_cell

        if source_distance >= source_threshold ...
                && target_distance <= target_threshold

            fprintf('\nHandover: %s -> %s\n', ...
                cells{serving_cell}, cells{target_cell});

            fprintf('Time: %.2f seconds\n', ...
                current_time);

            fprintf('Source distance: %.2f km\n', ...
                source_distance);

            fprintf('Target distance: %.2f km\n', ...
                target_distance);

            % Execute successful handover (assumed)

            serving_cell = target_cell;

            handover_count = handover_count + 1;

            handover_times(end+1) = current_time;

            fprintf('Current serving cell: %s\n', ...
                cells{serving_cell});

        end

    end

    % Store current serving cell

    serving_cell_history(i) = serving_cell;

end

%% STEP 10: Final results

fprintf('\nFINAL RESULTS\n');

fprintf('Total handovers: %d\n', handover_count);

fprintf('Final serving cell: %s\n', ...
    cells{serving_cell});

disp('Handover times:');
disp(handover_times);

%% STEP 11: Plot cell movement

figure;

plot(time, cell_positions, 'LineWidth', 2);

hold on;

yline(UE_position, '--k', 'UE position');

xlabel('Time (seconds)');
ylabel('Position (km)');

title('Dynamic Satellite Cell Movement');

legend('Cell A', 'Cell B', 'Cell C', 'Cell D', 'UE');

grid on;

%% STEP 12: Plot distances

figure;

plot(time, distances, 'LineWidth', 2);

hold on;

yline(beam_radius, '--k', 'Coverage boundary');

xlabel('Time (seconds)');
ylabel('Distance from UE (km)');

title('Distance Between UE and Cell Centres');

legend('Cell A', 'Cell B', 'Cell C', 'Cell D', ...
    'Coverage boundary');

grid on;

%% STEP 13: Plot serving cell changes

figure;

stairs(time, serving_cell_history, 'LineWidth', 2);

yticks(1:4);
yticklabels(cells);

xlabel('Time (seconds)');
ylabel('Serving cell');

title('Location-Based Handover');

ylim([0.5 4.5]);

grid on;
