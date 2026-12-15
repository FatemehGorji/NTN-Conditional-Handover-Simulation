clc;
clear;
close all;

%% STEP 1: Satellite parameters

satellite_altitude = 600; % km (scenario reference)
satellite_speed = 7.56;   % km/s


%% STEP 2: Cell parameters

beam_diameter = 50;      % km
beam_radius = beam_diameter / 2;

cell_spacing = 40;       % km

cells = {'A', 'B', 'C', 'D'};

number_of_cells = length(cells);

initial_positions = -25 ...
    - (0:number_of_cells-1) * cell_spacing;


%% STEP 3: UE position

UE_position = 0;         % km


%% STEP 4: Simulation time

simulation_time = 20;    % seconds
time_step = 0.1;         % seconds

time = 0:time_step:simulation_time;


%% STEP 5: Handover conditions

preparation_threshold = 15; % km

source_threshold = 22;      % km
target_threshold = 23;      % km


%% STEP 6: Define algorithms

algorithms = {'Baseline CHO', 'Proposed CHO'};

tiers = [1, 3];


%% STEP 7: Store simulation results

total_signaling = zeros(1, 2);

total_handovers = zeros(1, 2);

signaling_history = zeros(length(time), 2);

serving_history = zeros(length(time), 2);

handover_times = cell(1, 2);


%% STEP 8: Run both algorithms

for method = 1:2

    fprintf('\n============================\n');
    fprintf('%s\n', algorithms{method});
    fprintf('============================\n');

    serving_cell = 1;

    signaling_count = 0;

    handover_count = 0;

    stored_configurations = false(1, number_of_cells);


    %% STEP 9: Dynamic cell movement

    for i = 1:length(time)

        current_time = time(i);

        cell_positions = initial_positions ...
            + satellite_speed * current_time;

        distances = abs(UE_position - cell_positions);

        source_distance = distances(serving_cell);

        source_position = cell_positions(serving_cell);


        %% STEP 10: Handover preparation

        if serving_cell < number_of_cells

            next_cell = serving_cell + 1;

            if source_position > UE_position ...
                    && source_distance >= preparation_threshold ...
                    && source_distance <= beam_radius ...
                    && distances(next_cell) <= beam_radius ...
                    && ~stored_configurations(next_cell)

                % Select future candidate cells

                last_candidate = min( ...
                    serving_cell + tiers(method), ...
                    number_of_cells);

                candidates = next_cell:last_candidate;

                fprintf('\nPreparation time: %.2f s\n', ...
                    current_time);

                fprintf('Serving cell: %s\n', ...
                    cells{serving_cell});


                % Measurement Report

                fprintf('Measurement Report\n');

                signaling_count = signaling_count + 1;


                % Prepare candidate cells

                for j = candidates

                    fprintf('Handover Request: %s -> %s\n', ...
                        cells{serving_cell}, cells{j});

                    signaling_count = signaling_count + 1;

                    fprintf('Handover ACK: %s -> %s\n', ...
                        cells{j}, cells{serving_cell});

                    signaling_count = signaling_count + 1;

                end


                % Deliver configurations to UE

                fprintf('RRC Reconfiguration\n');

                signaling_count = signaling_count + 1;

                fprintf('RRC Reconfiguration Complete\n');

                signaling_count = signaling_count + 1;


                % Store configurations

                stored_configurations(candidates) = true;

                fprintf('Stored configurations: ');

                disp(cells(stored_configurations));

            end

        end


        %% STEP 11: Find the closest target cell

        [target_distance, target_cell] = min(distances);


        %% STEP 12: Evaluate execution conditions

        if target_cell ~= serving_cell

            if source_distance >= source_threshold ...
                    && source_distance <= beam_radius ...
                    && target_distance <= target_threshold ...
                    && stored_configurations(target_cell)

                fprintf('\nHandover: %s -> %s\n', ...
                    cells{serving_cell}, cells{target_cell});

                fprintf('Execution time: %.2f s\n', ...
                    current_time);

                fprintf('Source distance: %.2f km\n', ...
                    source_distance);

                fprintf('Target distance: %.2f km\n', ...
                    target_distance);


                % Use stored configuration

                fprintf('Using stored configuration\n');


                % Synchronization and target access

                fprintf('Synchronization\n');

                signaling_count = signaling_count + 1;


                % Assume successful handover

                serving_cell = target_cell;

                handover_count = handover_count + 1;


                % Handover Success

                fprintf('Handover Success\n');

                signaling_count = signaling_count + 1;


                % Remove used configuration

                stored_configurations(target_cell) = false;


                % Record handover time

                handover_times{method}(end+1) = current_time;

                fprintf('Current serving cell: %s\n', ...
                    cells{serving_cell});

                fprintf('Cumulative signaling: %d\n', ...
                    signaling_count);

            end

        end


        %% STEP 13: Record simulation history

        signaling_history(i, method) = signaling_count;

        serving_history(i, method) = serving_cell;

    end


    %% STEP 14: Save final results

    total_signaling(method) = signaling_count;

    total_handovers(method) = handover_count;

end


%% STEP 15: Calculate signaling reduction

baseline_signaling = total_signaling(1);

proposed_signaling = total_signaling(2);

reduction = ((baseline_signaling - proposed_signaling) ...
    / baseline_signaling) * 100;

paper_reduction = 33.34;

difference = paper_reduction - reduction;


%% STEP 16: Display final results

fprintf('\nFINAL RESULTS\n');

fprintf('Baseline handovers: %d\n', total_handovers(1));

fprintf('Proposed handovers: %d\n', total_handovers(2));

fprintf('Baseline signaling: %d\n', baseline_signaling);

fprintf('Proposed signaling: %d\n', proposed_signaling);

fprintf('Saved signaling events: %d\n', ...
    baseline_signaling - proposed_signaling);

fprintf('Signaling reduction: %.2f %%\n', reduction);

fprintf('Paper reported reduction: %.2f %%\n', ...
    paper_reduction);

fprintf('Difference: %.2f percentage points\n', ...
    difference);

disp('Baseline handover times:');
disp(handover_times{1});

disp('Proposed handover times:');
disp(handover_times{2});


%% STEP 17: Plot cumulative signaling

figure;

stairs(time, signaling_history(:,1), ...
    'LineWidth', 2);

hold on;

stairs(time, signaling_history(:,2), ...
    'LineWidth', 2);

xlabel('Time (seconds)');

ylabel('Cumulative signaling events');

title('Cumulative CHO Signaling Overhead');

legend('Baseline CHO', 'Proposed CHO', ...
    'Location', 'best');

grid on;


%% STEP 18: Plot total signaling overhead

figure;

bar(total_signaling);

xticks(1:2);

xticklabels(algorithms);

ylabel('Total signaling events');

title('Signaling Overhead Comparison');

grid on;


%% STEP 19: Plot serving cell changes

figure;

stairs(time, serving_history(:,1), ...
    'LineWidth', 3);

hold on;

stairs(time, serving_history(:,2), ...
    '--', 'LineWidth', 1.5);

yticks(1:number_of_cells);

yticklabels(cells);

ylim([0.5 number_of_cells+0.5]);

xlabel('Time (seconds)');

ylabel('Serving cell');

title('Dynamic Handover Comparison');

legend('Baseline CHO', 'Proposed CHO', ...
    'Location', 'best');

grid on;
