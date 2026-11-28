%% 03_aggregate_annual_potential_and_CF.m
% Aggregates 8,784 hourly AC power outputs (W) from 02_run_batch_PVpowerAC_2024.m
% into 2024 annual block generation (Wh) and capacity factor (CF, %, Supplementary Eq. 5).
%
% Outputs:
%   - data/pvlib_inputs/AC_power/Annual_AC_Wh_2024.mat (E_annual_Wh, CF_grid_pct)

clear; clc;

base_path  = fullfile('.', 'data', 'pvlib_inputs');
hourly_dir = fullfile(base_path, 'AC_power', '2024');
out_file   = fullfile(base_path, 'AC_power', 'Annual_AC_Wh_2024.mat');

files   = dir(fullfile(hourly_dir, '*.mat'));
n_hours = numel(files);
if n_hours == 0
    error('No hourly AC power files found in %s.', hourly_dir);
end

% Reference block array installed capacity: 11 series x 40 parallel x (67.9 V * 1.07 A) = 31,967.32 W (~0.032 MW)
P_installed_W = 11 * 40 * 67.9 * 1.07;

S0 = load(fullfile(hourly_dir, files(1).name));
grid_sz = size(S0.data);
E_annual_Wh = zeros(grid_sz, 'double');
valid_mask  = false(grid_sz);

fprintf('Aggregating %d hourly AC power files for 2024...\n', n_hours);
for i = 1:n_hours
    if mod(i, 1000) == 0 || i == n_hours
        fprintf('  Progress: %d / %d (%.1f%%)\n', i, n_hours, i / n_hours * 100);
    end
    S = load(fullfile(hourly_dir, files(i).name), 'data');
    P = double(S.data);
    is_ok = ~isnan(P);
    valid_mask = valid_mask | is_ok;
    % Truncate nighttime inverter standby draw (-Pnt) to 0 when summing gross AC yield
    P_pos = max(P, 0);
    P_pos(~is_ok) = 0;
    E_annual_Wh = E_annual_Wh + P_pos; % 1-hour step: W * 1 h = Wh
end

E_annual_Wh(~valid_mask) = NaN;

% Capacity factor (Supplementary Eq. 5)
CF_grid_pct = (E_annual_Wh ./ (P_installed_W * n_hours)) * 100;

save(out_file, 'E_annual_Wh', 'CF_grid_pct', 'P_installed_W', 'n_hours', '-v7.3');
fprintf('Saved annual generation and CF grid to: %s\n', out_file);
fprintf('Global mean lake pixel CF: %.2f%%\n', mean(CF_grid_pct(:), 'omitnan'));
