%% 01_extract_empirical_thresholds.m
% Derives nonparametric empirical deployment thresholds (P5, P25, P75, P95)
% from the 554 operational FPV installations commissioned up to 2024.
%
% Outputs:
%   - outputs/fpv_site_selection_thresholds.xlsx (aligned with Supplementary Table 3)
%   - outputs/Supplementary_Fig1_Environmental_Boxplots.png / .pdf (600 DPI)
%
% Requirements: MATLAB Statistics and Machine Learning Toolbox

clear; clc; close all;

%% 1. User-configurable paths
data_dir  = fullfile('.', 'data');
out_dir   = fullfile('.', 'outputs');
fpv_file  = fullfile(data_dir, 'operational_fpv_554_features.mat'); % or .xlsx / .csv
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

%% 2. Load environmental and infrastructural features for the 554 operational FPV sites
fprintf('[1/3] Loading feature dataset for 554 operational FPV projects...\n');
if endsWith(fpv_file, '.mat', 'IgnoreCase', true)
    S = load(fpv_file);
    if isfield(S, 'fpv_features')
        F = S.fpv_features;
    else
        fn = fieldnames(S);
        F = S.(fn{1});
    end
else
    F = readtable(fpv_file, 'VariableNamingRule', 'preserve');
end

% Extract variables and harmonize units (aligned with Supplementary Table 3)
t_mean = double(F.temperature_annual_mean(:));  % deg C
t_max  = double(F.temperature_annual_max(:));   % deg C
t_min  = double(F.temperature_annual_min(:));   % deg C
rad    = double(F.radiation_annual_total(:));   % kWh/m^2
w_mean = double(F.wind_speed_annual_mean(:));   % m/s
w_max  = double(F.wind_speed_annual_max(:));    % m/s
w_p90  = double(F.wind_speed_annual_90th(:));   % m/s
p_mean = double(F.pressure_annual_mean(:));     % Pa
p_max  = double(F.pressure_annual_max(:));      % Pa
p_min  = double(F.pressure_annual_min(:));      % Pa
d_grid = double(F.grid_distance(:));            % km
acc_raw = double(F.accessibility(:));           % minutes (converted to hours below)
d_pa   = double(F.protected_distance(:));       % m
area_v = double(F.area(:));                     % km^2

% Convert accessibility from minutes to hours if raw values are in minutes
if median(acc_raw, 'omitnan') > 5
    acc_hr = acc_raw / 60;
else
    acc_hr = acc_raw;
end

n_sites = numel(w_mean);
fprintf('      Loaded N = %d operational FPV installations.\n', n_sites);

%% 3. Nonparametric percentile extraction (P5, P25, P75, P95)
fprintf('[2/3] Computing empirical percentiles (P5, P25, P75, P95)...\n');

var_defs = {
    'Meteorological and Thermal Constraints',       'Annual Mean Temperature (°C)',        'temperature_annual_mean', t_mean;
    'Meteorological and Thermal Constraints',       'Annual Maximum Temperature (°C)',     'temperature_annual_max',  t_max;
    'Meteorological and Thermal Constraints',       'Annual Minimum Temperature (°C)',     'temperature_annual_min',  t_min;
    'Meteorological and Thermal Constraints',       'Annual Total Solar Radiation (kWh/m²)', 'radiation_annual_total', rad;
    'Wind Loads and Atmospheric Pressure Constraints', 'Annual Mean Wind Speed (m/s)',     'wind_speed_annual_mean',  w_mean;
    'Wind Loads and Atmospheric Pressure Constraints', 'Annual Maximum Wind Speed (m/s)',  'wind_speed_annual_max',   w_max;
    'Wind Loads and Atmospheric Pressure Constraints', '90th percentile wind speed (m/s)', 'wind_speed_annual_90th',  w_p90;
    'Wind Loads and Atmospheric Pressure Constraints', 'Annual mean surface pressure (Pa)',    'pressure_annual_mean',    p_mean;
    'Wind Loads and Atmospheric Pressure Constraints', 'Annual maximum surface pressure (Pa)', 'pressure_annual_max',     p_max;
    'Wind Loads and Atmospheric Pressure Constraints', 'Annual minimum surface pressure (Pa)', 'pressure_annual_min',     p_min;
    'Infrastructure and Distance',                  'Distance to grid (km)',               'grid_distance',           d_grid;
    'Infrastructure and Distance',                  'Accessibility (h)',                   'accessibility_hr',        acc_hr;
    'Ecological Avoidance Constraints',             'Distance to protected areas (m)',     'protected_distance',      d_pa;
};

n_vars = size(var_defs, 1);
P_mat  = zeros(n_vars, 4);
for k = 1:n_vars
    vals = var_defs{k, 4};
    P_mat(k, :) = prctile(vals(~isnan(vals)), [5, 25, 75, 95]);
end

T_thresh = table( ...
    string(var_defs(:, 1)), ...
    string(var_defs(:, 2)), ...
    string(var_defs(:, 3)), ...
    round(P_mat(:, 1), 2), ...
    round(P_mat(:, 2), 2), ...
    round(P_mat(:, 3), 2), ...
    round(P_mat(:, 4), 2), ...
    'VariableNames', {'Dimension', 'Parameter', 'Key', 'P5', 'P25', 'P75', 'P95'});

thresh_out = fullfile(out_dir, 'fpv_site_selection_thresholds.xlsx');
writetable(T_thresh, thresh_out);
fprintf('      Saved empirical threshold table to: %s\n', thresh_out);
disp(T_thresh(:, {'Parameter', 'P5', 'P25', 'P75', 'P95'}));

%% 4. Generate Supplementary Fig. 1 (3-panel box plots, Times New Roman 10.5 pt, 600 DPI)
fprintf('[3/3] Exporting Supplementary Fig. 1 (600 DPI PNG + vector PDF)...\n');
FS  = 10.5;
fig = figure('Units', 'centimeters', 'Position', [2, 3, 18.0, 7.8], 'Color', 'w');
tlo = tiledlayout(fig, 1, 3, 'TileSpacing', 'compact', 'Padding', 'compact');

% Panel 1: Annual Mean Wind Speed (m/s) with P95 safety threshold
ax1 = nexttile(tlo);
boxplot(ax1, w_mean, 'Symbol', 'r+', 'Widths', 0.35);
hold(ax1, 'on');
p95_w = prctile(w_mean(~isnan(w_mean)), 95);
yline(ax1, p95_w, 'r--', 'LineWidth', 1.2);
text(ax1, 1.05, p95_w + 0.05, sprintf('95th: %.2f m/s', p95_w), ...
    'FontName', 'Times New Roman', 'FontSize', FS - 0.5, 'FontWeight', 'bold', 'Color', 'r');
ylabel(ax1, 'Annual Mean Wind Speed (m/s)', 'FontName', 'Times New Roman', 'FontSize', FS, 'FontWeight', 'bold');
set(ax1, 'XTick', 1, 'XTickLabel', {sprintf('N = %d', n_sites)}, ...
    'FontName', 'Times New Roman', 'FontSize', FS, 'Box', 'on', 'LineWidth', 0.9);
grid(ax1, 'on'); ax1.XGrid = 'off'; ax1.GridAlpha = 0.25;

% Panel 2: Annual Total Solar Radiation (kWh/m^2) with P5 entry threshold
ax2 = nexttile(tlo);
boxplot(ax2, rad, 'Symbol', 'r+', 'Widths', 0.35);
hold(ax2, 'on');
p05_r = prctile(rad(~isnan(rad)), 5);
yline(ax2, p05_r, 'b--', 'LineWidth', 1.2);
text(ax2, 1.05, p05_r - 55, sprintf('5th: %.2f kWh/m^2', p05_r), ...
    'FontName', 'Times New Roman', 'FontSize', FS - 0.5, 'FontWeight', 'bold', 'Color', 'b', 'Interpreter', 'tex');
ylabel(ax2, 'Annual Total Radiation (kWh/m^2)', 'FontName', 'Times New Roman', 'FontSize', FS, 'FontWeight', 'bold');
set(ax2, 'XTick', 1, 'XTickLabel', {sprintf('N = %d', n_sites)}, ...
    'FontName', 'Times New Roman', 'FontSize', FS, 'Box', 'on', 'LineWidth', 0.9);
grid(ax2, 'on'); ax2.XGrid = 'off'; ax2.GridAlpha = 0.25;

% Panel 3: Lake Area (km^2, log scale) with P5 threshold
ax3 = nexttile(tlo);
valid_a = area_v(~isnan(area_v) & area_v > 0);
boxplot(ax3, valid_a, 'Symbol', 'r+', 'Widths', 0.35);
hold(ax3, 'on');
set(ax3, 'YScale', 'log');
p05_a = prctile(valid_a, 5);
yline(ax3, p05_a, 'b--', 'LineWidth', 1.2);
text(ax3, 1.05, p05_a * 0.72, sprintf('5th: %.2f km^2', p05_a), ...
    'FontName', 'Times New Roman', 'FontSize', FS - 0.5, 'FontWeight', 'bold', 'Color', 'b', 'Interpreter', 'tex');
ylabel(ax3, 'Lake Area (km^2, log scale)', 'FontName', 'Times New Roman', 'FontSize', FS, 'FontWeight', 'bold');
set(ax3, 'XTick', 1, 'XTickLabel', {sprintf('N = %d', n_sites)}, ...
    'FontName', 'Times New Roman', 'FontSize', FS, 'Box', 'on', 'LineWidth', 0.9);
grid(ax3, 'on'); ax3.XGrid = 'off'; ax3.GridAlpha = 0.25;

exportgraphics(fig, fullfile(out_dir, 'Supplementary_Fig1_Environmental_Boxplots.png'), 'Resolution', 600);
exportgraphics(fig, fullfile(out_dir, 'Supplementary_Fig1_Environmental_Boxplots.pdf'), 'ContentType', 'vector');
fprintf('Done.\n');
