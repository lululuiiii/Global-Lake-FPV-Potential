%% 04_validate_30_operational_sites.m
% Validates simulated 2024 annual AC generation against reported benchmarks
% from 30 operational FPV plants worldwide (Supplementary Eqs. 6-7,
% Supplementary Tables 4 & 6).

clear; clc;

data_dir = fullfile('.', 'data', 'pvlib_inputs');
out_dir  = fullfile('.', 'outputs');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

% Load 361x576 global grid coordinates and aggregated 2024 annual block output (Wh)
load(fullfile(data_dir, 'lon.mat'), 'lon');
load(fullfile(data_dir, 'lat.mat'), 'lat');
load(fullfile(data_dir, 'AC_power', 'Annual_AC_Wh_2024.mat'), 'E_annual_Wh');

% Load 30-site benchmark table (Site, Climate_Group, Lat, Lon, Installed_MW, Reported_GWh)
T_val = readtable(fullfile('.', 'data', 'validation_30_sites.xlsx'), 'VariableNamingRule', 'preserve');

C_base = 0.032; % Standard PVLIB block array capacity (MW)
PR     = 0.78;  % Baseline performance ratio

n_sites   = height(T_val);
E_sim_GWh = NaN(n_sites, 1);
RE_abs    = NaN(n_sites, 1);
RE_signed = NaN(n_sites, 1);

[n_rows, n_cols] = size(E_annual_Wh);

for i = 1:n_sites
    % Locate nearest grid cell
    dist2 = (lat - T_val.Lat(i)).^2 + (lon - T_val.Lon(i)).^2;
    [~, idx] = min(dist2(:));
    [r0, c0] = ind2sub([n_rows, n_cols], idx);

    % Localized spiral neighborhood search if site falls on a terrestrial boundary pixel
    E_pix = E_annual_Wh(r0, c0);
    if isnan(E_pix) || E_pix <= 0
        E_pix = spiral_search(E_annual_Wh, r0, c0, 5);
    end

    % Supplementary Eq. 6 & Eq. 7
    E_sim_GWh(i) = (E_pix / 1e9) * (T_val.Installed_MW(i) / C_base) * PR;
    RE_signed(i) = (E_sim_GWh(i) - T_val.Reported_GWh(i)) / T_val.Reported_GWh(i) * 100;
    RE_abs(i)    = abs(RE_signed(i));
end

T_val.Simulated_GWh = round(E_sim_GWh, 2);
T_val.RE_abs_pct    = round(RE_abs, 2);
T_val.RE_signed_pct = round(RE_signed, 2);

% Overall R^2 and median relative error
valid = ~isnan(E_sim_GWh) & ~isnan(T_val.Reported_GWh);
y_obs = T_val.Reported_GWh(valid);
y_sim = E_sim_GWh(valid);
R2    = 1 - sum((y_obs - y_sim).^2) / sum((y_obs - mean(y_obs)).^2);

fprintf('Overall validation (n = %d): Median |RE| = %.2f%% | Median Signed RE = %+.2f%% | R^2 = %.2f\n', ...
    sum(valid), median(RE_abs(valid)), median(RE_signed(valid)), R2);

% Climate-stratified summary (Supplementary Table 6)
[G, grp_names] = findgroups(string(T_val.Climate_Group));
T_clim = table(grp_names, ...
    splitapply(@numel, RE_abs, G), ...
    round(splitapply(@median, RE_abs, G), 2), ...
    round(splitapply(@(x) prctile(x, 25), RE_abs, G), 2), ...
    round(splitapply(@(x) prctile(x, 75), RE_abs, G), 2), ...
    round(splitapply(@median, RE_signed, G), 2), ...
    splitapply(@(x) sum(x > 0), RE_signed, G), ...
    splitapply(@(x) sum(x < 0), RE_signed, G), ...
    'VariableNames', {'Climate_Group', 'Sites_n', 'Median_Abs_RE_pct', 'IQR_P25_pct', 'IQR_P75_pct', 'Median_Signed_RE_pct', 'Over_n', 'Under_n'});

writetable(T_val,  fullfile(out_dir, 'Supplementary_Table4_Validation_Results.xlsx'));
writetable(T_clim, fullfile(out_dir, 'Supplementary_Table6_Climate_Summary.xlsx'));
disp(T_clim);

function val = spiral_search(grid, r0, c0, max_rad)
    [nr, nc] = size(grid);
    val = NaN;
    for rad = 1:max_rad
        r_min = max(1, r0 - rad); r_max = min(nr, r0 + rad);
        c_min = max(1, c0 - rad); c_max = min(nc, c0 + rad);
        sub = grid(r_min:r_max, c_min:c_max);
        valid_vals = sub(~isnan(sub) & sub > 0);
        if ~isempty(valid_vals)
            val = mean(valid_vals);
            return;
        end
    end
end
