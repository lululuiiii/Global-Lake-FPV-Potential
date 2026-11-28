%% 02_run_batch_PVpowerAC_2024.m
% Parallel batch execution wrapper for simulating 8,784 hourly AC power outputs
% across 2024 using PVpowerAC_2024.m.

clear; clc;

base_path   = fullfile('.', 'data', 'pvlib_inputs');
input_path  = fullfile(base_path, 'surface incoming shortwave flux', '2024');
output_path = fullfile(base_path, 'AC_power', '2024');
if ~exist(output_path, 'dir'), mkdir(output_path); end

file_list = dir(fullfile(input_path, '*.mat'));
fprintf('Found %d hourly files for 2024.\n', length(file_list));

if isempty(gcp('nocreate'))
    parpool('local');
end

batch_size  = 10;
num_batches = ceil(length(file_list) / batch_size);

for batch = 1:num_batches
    start_idx   = (batch - 1) * batch_size + 1;
    end_idx     = min(batch * batch_size, length(file_list));
    batch_files = file_list(start_idx:end_idx);

    fprintf('\n=== Batch %d / %d (files %d-%d) ===\n', batch, num_batches, start_idx, end_idx);
    success_count = 0;
    fail_count    = 0;

    parfor i = 1:length(batch_files)
        fname = batch_files(i).name;
        try
            PVP = PVpowerAC_2024(fname, base_path);
            save_output(fullfile(output_path, fname), PVP);
            success_count = success_count + 1;
        catch ME
            fprintf('  [Failed] %s: %s\n', fname, ME.message);
            fail_count = fail_count + 1;
        end
    end

    fprintf('Batch %d complete: %d succeeded, %d failed.\n', batch, success_count, fail_count);
end

delete(gcp('nocreate'));
fprintf('\nAll 2024 hourly simulations completed.\n');

function save_output(filename, data)
    save(filename, 'data');
end
