%% 04_single_factor_exclusion_attribution.m
% Computes independent single-factor exclusion rates (% by lake count and
% % by water surface area) for transitioning from Level 1 to Level 2 (P5/P95)
% and Level 3 (P25/P75) empirical envelopes across all 155,202 suitable lakes.
%
% Outputs:
%   - outputs/Supplementary_Table5_Exclusion_Attribution.xlsx

clear; clc;

data_dir = fullfile('.', 'data');
out_dir  = fullfile('.', 'outputs');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

load(fullfile(data_dir, 'candidate_lakes_complete_features_full.mat'), 'candidate_features');
load(fullfile(out_dir,  '01_Tiered_Screening_Results.mat'), 'suit_level');

CF   = candidate_features;
mask = (suit_level > 0); % 155,202 suitable water bodies (Levels 1-3)

area_s = double(CF.area(mask));
tot_n  = numel(area_s);
tot_a  = sum(area_s, 'omitnan');

% Harmonize units (accessibility: minutes -> hours)
acc_hr = double(CF.accessibility(mask)) / 60;

% Independent single-factor failure rules (NaN treated as non-restrictive)
fail_range = @(x, lo, hi) ~isnan(x) & (x < lo | x > hi);
fail_max   = @(x, hi)     ~isnan(x) & (x > hi);
fail_min   = @(x, lo)     ~isnan(x) & (x < lo);

% Factor definitions aligned with Supplementary Table 3 & Supplementary Table 5
factors = {
    'Annual minimum temperature',   fail_range(double(CF.temperature_annual_min(mask)), 0.00, 15.54),      fail_range(double(CF.temperature_annual_min(mask)), 0.00, 4.79);
    'Annual mean temperature',      fail_range(double(CF.temperature_annual_mean(mask)), 8.65, 24.05),     fail_range(double(CF.temperature_annual_mean(mask)), 12.71, 18.45);
    'Annual total solar radiation', fail_min(double(CF.radiation_annual_total(mask)), 1430.32),            fail_min(double(CF.radiation_annual_total(mask)), 1636.87);
    'Annual maximum temperature',   fail_range(double(CF.temperature_annual_max(mask)), 24.56, 36.71),     fail_range(double(CF.temperature_annual_max(mask)), 30.43, 34.97);
    'Distance to protected areas',  fail_min(double(CF.protected_distance(mask)), 2191.58),                fail_min(double(CF.protected_distance(mask)), 5647.66);
    '90th percentile wind speed',   fail_max(double(CF.wind_speed_annual_90th(mask)), 7.71),               fail_max(double(CF.wind_speed_annual_90th(mask)), 7.69);
    'Annual mean wind speed',       fail_max(double(CF.wind_speed_annual_mean(mask)), 4.75),               fail_max(double(CF.wind_speed_annual_mean(mask)), 4.74);
    'Distance to transmission grid',fail_max(double(CF.grid_distance(mask)), 9.04),                        fail_max(double(CF.grid_distance(mask)), 6.11);
    'Annual mean surface pressure', fail_range(double(CF.pressure_annual_mean(mask)), 87047.95, 101591.16), fail_range(double(CF.pressure_annual_mean(mask)), 99593.22, 101289.01);
    'Annual maximum surface pressure', fail_range(double(CF.pressure_annual_max(mask)), 88748.14, 104196.45), fail_range(double(CF.pressure_annual_max(mask)), 101797.79, 103765.79);
    'Annual minimum surface pressure', fail_range(double(CF.pressure_annual_min(mask)), 85217.92, 99216.62),  fail_range(double(CF.pressure_annual_min(mask)), 97319.77, 98976.30);
    'Infrastructural accessibility',fail_max(acc_hr, 1.27),                                                fail_max(acc_hr, 0.59);
    'Annual maximum wind speed',    fail_max(double(CF.wind_speed_annual_max(mask)), 11.82),               fail_max(double(CF.wind_speed_annual_max(mask)), 11.81);
};

n_f = size(factors, 1);
L2_cnt = zeros(n_f, 1); L2_area = zeros(n_f, 1);
L3_cnt = zeros(n_f, 1); L3_area = zeros(n_f, 1);

for k = 1:n_f
    f2 = factors{k, 2};
    f3 = factors{k, 3};
    L2_cnt(k)  = sum(f2) / tot_n * 100;
    L2_area(k) = sum(area_s(f2), 'omitnan') / tot_a * 100;
    L3_cnt(k)  = sum(f3) / tot_n * 100;
    L3_area(k) = sum(area_s(f3), 'omitnan') / tot_a * 100;
end

T_attr = table(string(factors(:, 1)), round(L2_cnt, 2), round(L2_area, 2), ...
    round(L3_cnt, 2), round(L3_area, 2), ...
    'VariableNames', {'Screening_Factor', 'L2_Excl_Count_pct', 'L2_Excl_Area_pct', ...
                      'L3_Excl_Count_pct', 'L3_Excl_Area_pct'});
T_attr = sortrows(T_attr, 'L2_Excl_Count_pct', 'descend');

writetable(T_attr, fullfile(out_dir, 'Supplementary_Table5_Exclusion_Attribution.xlsx'));
disp(T_attr);
