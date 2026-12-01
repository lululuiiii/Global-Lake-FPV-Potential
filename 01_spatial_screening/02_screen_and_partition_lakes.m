%% 02_screen_and_partition_lakes.m
% Nested Boolean suitability screening (Levels 0-3) driven by the empirical
% thresholds from 01_extract_empirical_thresholds.m, followed by national
% boundary clipping, sovereign partitioning of the North American Great Lakes,
% and summary/figure export.
%
% Requirements: MATLAB Mapping Toolbox

clear; clc; close all;

%% 1. User-configurable paths
data_dir    = fullfile('.', 'data');
out_dir     = fullfile('.', 'outputs');
thresh_file = fullfile(out_dir, 'fpv_site_selection_thresholds.xlsx');
mat_file    = fullfile(data_dir, 'candidate_lakes_complete_features_full.mat');
lake_shp    = fullfile(data_dir, 'HydroLAKES_polys_v10', 'HydroLAKES_polys_v10.shp');
ctry_shp    = fullfile(data_dir, 'World_countries', 'World_countries.shp');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

%% 2. Load empirical thresholds (with fallback to Supplementary Table 3 values)
fprintf('[1/6] Loading candidate lake features and empirical thresholds...\n');
if exist(thresh_file, 'file')
    T_th = readtable(thresh_file, 'VariableNamingRule', 'preserve');
    get_th = @(key, col) T_th.(col)(strcmp(string(T_th.Key), key));
else
    fprintf('      Threshold file not found; using Supplementary Table 3 baseline values.\n');
    keys = {'temperature_annual_mean','temperature_annual_max','temperature_annual_min', ...
            'radiation_annual_total','wind_speed_annual_mean','wind_speed_annual_max', ...
            'wind_speed_annual_90th','pressure_annual_mean','grid_distance', ...
            'accessibility_hr','protected_distance'};
    P5  = [8.65; 24.56; 0.00; 1430.32; 4.07; 10.08; 6.63;  87098.50; 1.25; 0.01;  2191.58];
    P25 = [12.71; 30.43; 0.00; 1636.87; 4.70; 11.67; 7.63;  99647.10; 3.05; 0.14;  5647.66];
    P75 = [18.45; 34.97; 4.79; 1718.37; 4.74; 11.81; 7.69; 101283.00; 6.11; 0.59; 17718.90];
    P95 = [24.05; 36.71; 15.54; 1897.28; 4.75; 11.82; 7.71; 101650.00; 9.04; 1.27; 23138.10];
    T_th = table(string(keys(:)), P5, P25, P75, P95, 'VariableNames', {'Key','P5','P25','P75','P95'});
    get_th = @(key, col) T_th.(col)(strcmp(string(T_th.Key), key));
end

M  = load(mat_file);
CF = M.candidate_features;

all_ids = double(CF.lake_ids(:));
area_v  = double(CF.area(:));                     % km^2
t_mean  = double(CF.temperature_annual_mean(:));  % deg C
t_max   = double(CF.temperature_annual_max(:));   % deg C
t_min   = double(CF.temperature_annual_min(:));   % deg C
rad     = double(CF.radiation_annual_total(:));   % kWh/m^2
w_mean  = double(CF.wind_speed_annual_mean(:));   % m/s
w_max   = double(CF.wind_speed_annual_max(:));    % m/s
w_p90   = double(CF.wind_speed_annual_90th(:));   % m/s
p_mean  = double(CF.pressure_annual_mean(:));     % Pa
d_grid  = double(CF.grid_distance(:));            % km
acc_hr  = double(CF.accessibility(:)) / 60;       % minutes -> hours
d_pa    = double(CF.protected_distance(:));       % m
n_all   = numel(all_ids);

assert(median(p_mean, 'omitnan') > 50000, 'Surface pressure unit mismatch (expected Pa).');
assert(median(acc_hr, 'omitnan') < 200,   'Accessibility unit mismatch (expected hours).');

pass_range = @(x, lo, hi) isnan(x) | (x >= lo & x <= hi);
pass_max   = @(x, hi)     isnan(x) | (x <= hi);
pass_min   = @(x, lo)     isnan(x) | (x >= lo);

% Level 1: Baseline physical and accessibility constraints
is_L1 = (area_v >= 0.1) & ...
        pass_range(p_mean, 80000, 110000) & ...
        pass_range(t_mean, -40, 60) & ...
        ~isnan(rad) & ~isnan(w_mean) & ...
        pass_max(acc_hr, 1.67);

% Level 2: Outer empirical operational envelope (P5 / P95)
is_L2 = is_L1 & ...
        pass_range(t_mean, get_th('temperature_annual_mean','P5'), get_th('temperature_annual_mean','P95')) & ...
        pass_range(t_max,  get_th('temperature_annual_max','P5'),  get_th('temperature_annual_max','P95')) & ...
        pass_range(t_min,  get_th('temperature_annual_min','P5'),  get_th('temperature_annual_min','P95')) & ...
        pass_min(rad,      get_th('radiation_annual_total','P5')) & ...
        pass_max(w_mean,   get_th('wind_speed_annual_mean','P95')) & ...
        pass_max(w_max,    get_th('wind_speed_annual_max','P95')) & ...
        pass_max(w_p90,    get_th('wind_speed_annual_90th','P95')) & ...
        pass_range(p_mean, get_th('pressure_annual_mean','P5'),    get_th('pressure_annual_mean','P95')) & ...
        pass_max(d_grid,   get_th('grid_distance','P95')) & ...
        pass_max(acc_hr,   get_th('accessibility_hr','P95')) & ...
        pass_min(d_pa,     get_th('protected_distance','P5'));

% Level 3: Interquartile commercial baseline (P25 / P75)
is_L3 = is_L2 & ...
        pass_range(t_mean, get_th('temperature_annual_mean','P25'), get_th('temperature_annual_mean','P75')) & ...
        pass_range(t_max,  get_th('temperature_annual_max','P25'),  get_th('temperature_annual_max','P75')) & ...
        pass_range(t_min,  get_th('temperature_annual_min','P25'),  get_th('temperature_annual_min','P75')) & ...
        pass_min(rad,      get_th('radiation_annual_total','P25')) & ...
        pass_max(w_mean,   get_th('wind_speed_annual_mean','P75')) & ...
        pass_max(w_max,    get_th('wind_speed_annual_max','P75')) & ...
        pass_max(w_p90,    get_th('wind_speed_annual_90th','P75')) & ...
        pass_range(p_mean, get_th('pressure_annual_mean','P25'),    get_th('pressure_annual_mean','P75')) & ...
        pass_max(d_grid,   get_th('grid_distance','P75')) & ...
        pass_max(acc_hr,   get_th('accessibility_hr','P75')) & ...
        pass_min(d_pa,     get_th('protected_distance','P25'));

suit_level = zeros(n_all, 1);
suit_level(is_L1) = 1;
suit_level(is_L2) = 2;
suit_level(is_L3) = 3;

T_tier_all = table(all_ids, area_v, suit_level, ...
    'VariableNames', {'Hylak_id', 'Area_km2', 'Suitability_Level'});
save(fullfile(out_dir, '01_Tiered_Screening_Results.mat'), 'all_ids', 'area_v', 'suit_level', 'T_tier_all', '-v7.3');
writetable(T_tier_all, fullfile(out_dir, '01_Tiered_Screening_Results.csv'));

suit_mask     = suit_level > 0;
suit_ids      = all_ids(suit_mask);
suit_lvls     = suit_level(suit_mask);
suit_area_tot = sum(area_v(suit_mask), 'omitnan');

fprintf('      Level 0: %d | Level 1: %d | Level 2: %d | Level 3: %d\n', ...
    sum(suit_level==0), sum(suit_level==1), sum(suit_level==2), sum(suit_level==3));
fprintf('      Total suitable lakes: %d | Total area: %.2f km^2\n', numel(suit_ids), suit_area_tot);

%% 3. Load national boundary shapefile (GCS_WGS_1984) and remove unnamed water polygons
fprintf('[2/6] Loading national boundaries (World_countries.shp)...\n');
C_raw = shaperead(ctry_shp, 'UseGeoCoords', false);

valid_c = false(numel(C_raw), 1);
for j = 1:numel(C_raw)
    if strlength(strtrim(string(C_raw(j).NAME))) > 0
        valid_c(j) = true;
    end
end
C      = C_raw(valid_c);
n_ctry = numel(C);
fprintf('      Valid country polygons: %d (excluded %d unnamed water polygons)\n', n_ctry, sum(~valid_c));

ctry_name = strings(n_ctry, 1);
ctry_bbox = zeros(n_ctry, 4);
ctry_poly = cell(n_ctry, 1);
for j = 1:n_ctry
    ctry_name(j) = standardize_country_name(string(C(j).NAME));
    bb = C(j).BoundingBox;
    ctry_bbox(j, :) = [bb(1,1), bb(1,2), bb(2,1), bb(2,2)];
end

%% 4. Extract suitable lake polygons from HydroLAKES v1.0 and cache
poly_cache = fullfile(out_dir, '02_Suitable_Lakes_Polygons_v2.mat');
if exist(poly_cache, 'file')
    fprintf('[3/6] Loading cached lake polygons from %s...\n', poly_cache);
    load(poly_cache, 'L');
else
    fprintf('[3/6] Extracting %d suitable lake polygons from HydroLAKES...\n', numel(suit_ids));
    L = shaperead(lake_shp, 'UseGeoCoords', false, ...
        'Selector', {@(id) ismember(double(id), suit_ids), 'Hylak_id'}, ...
        'Attributes', {'Hylak_id', 'Lake_name', 'Country', 'Continent', 'Lake_area'});
    L = L([L.Lake_area] >= 0.1);
    [~, loc_lvl] = ismember(double([L.Hylak_id]'), suit_ids);
    for i = 1:numel(L)
        L(i).Suitability_Level = suit_lvls(loc_lvl(i));
    end
    save(poly_cache, 'L', '-v7.3');
end

n_lakes        = numel(L);
raw_total_area = sum([L.Lake_area]);
fprintf('      Loaded suitable lakes: %d | Raw total area: %.2f km^2\n', n_lakes, raw_total_area);

%% 5. Spatial clipping and transboundary area partitioning
fprintf('[4/6] Performing spatial clipping and transboundary partitioning...\n');
warning('off', 'MATLAB:polyshape:repairedBySimplify');

gl_rules = {
    'Superior', 'United States', 0.650, 'Canada', 0.350;
    'Michigan', 'United States', 1.000, '',       0.000;
    'Huron',    'United States', 0.395, 'Canada', 0.605;
    'Erie',     'United States', 0.498, 'Canada', 0.502;
    'Ontario',  'United States', 0.473, 'Canada', 0.527;
};

res_id        = zeros(n_lakes * 2, 1);
res_level     = zeros(n_lakes * 2, 1);
res_country   = strings(n_lakes * 2, 1);
res_continent = strings(n_lakes * 2, 1);
res_area      = zeros(n_lakes * 2, 1);
ptr           = 0;
fallback_cnt  = 0;
fallback_area = 0;

for i = 1:n_lakes
    if mod(i, 20000) == 0
        fprintf('      Progress: %d / %d (%.1f%%)\n', i, n_lakes, i/n_lakes*100);
    end

    a_lake = double(L(i).Lake_area);
    cont   = strtrim(string(L(i).Continent));
    lname  = strtrim(string(L(i).Lake_name));
    hl_cty = standardize_country_name(string(L(i).Country));
    hid    = double(L(i).Hylak_id);
    hlvl   = double(L(i).Suitability_Level);

    if strcmpi(cont, 'North America') && a_lake > 15000
        gl_idx = [];
        for g = 1:size(gl_rules, 1)
            if contains(lname, gl_rules{g, 1}, 'IgnoreCase', true)
                gl_idx = g; break;
            end
        end
        if ~isempty(gl_idx)
            ptr = ptr + 1;
            res_id(ptr) = hid; res_level(ptr) = hlvl;
            res_country(ptr) = gl_rules{gl_idx, 2}; res_continent(ptr) = cont;
            res_area(ptr) = a_lake * gl_rules{gl_idx, 3};
            if gl_rules{gl_idx, 5} > 0
                ptr = ptr + 1;
                res_id(ptr) = hid; res_level(ptr) = hlvl;
                res_country(ptr) = gl_rules{gl_idx, 4}; res_continent(ptr) = cont;
                res_area(ptr) = a_lake * gl_rules{gl_idx, 5};
            end
            continue;
        end
    end

    bb  = L(i).BoundingBox;
    lx1 = bb(1,1); ly1 = bb(1,2); lx2 = bb(2,1); ly2 = bb(2,2);
    cand = find(ctry_bbox(:,1) <= lx2 & ctry_bbox(:,3) >= lx1 & ...
                ctry_bbox(:,2) <= ly2 & ctry_bbox(:,4) >= ly1);

    if numel(cand) == 1 && a_lake < 500
        cx = (lx1 + lx2) / 2; cy = (ly1 + ly2) / 2;
        if inpolygon(cx, cy, C(cand).X, C(cand).Y)
            ptr = ptr + 1;
            res_id(ptr) = hid; res_level(ptr) = hlvl;
            res_country(ptr) = ctry_name(cand); res_continent(ptr) = cont;
            res_area(ptr) = a_lake;
            continue;
        end
    end

    matched_a = 0;
    if ~isempty(cand)
        p_lake = polyshape(L(i).X, L(i).Y, 'Simplify', true);
        if area(p_lake) > 0
            int_areas = zeros(numel(cand), 1);
            for k = 1:numel(cand)
                cid = cand(k);
                if isempty(ctry_poly{cid})
                    ctry_poly{cid} = polyshape(C(cid).X, C(cid).Y, 'Simplify', true);
                end
                int_areas(k) = area(intersect(p_lake, ctry_poly{cid}));
            end
            sum_int = sum(int_areas);
            if sum_int > 0
                for k = 1:numel(cand)
                    if int_areas(k) > 0
                        ptr = ptr + 1;
                        res_id(ptr) = hid; res_level(ptr) = hlvl;
                        res_country(ptr) = ctry_name(cand(k)); res_continent(ptr) = cont;
                        res_area(ptr) = a_lake * (int_areas(k) / sum_int);
                    end
                end
                matched_a = a_lake;
            end
        end
    end

    if matched_a == 0 && strlength(hl_cty) > 0
        ptr = ptr + 1;
        res_id(ptr) = hid; res_level(ptr) = hlvl;
        res_country(ptr) = hl_cty; res_continent(ptr) = cont;
        res_area(ptr) = a_lake;
        fallback_cnt  = fallback_cnt + 1;
        fallback_area = fallback_area + a_lake;
    end
end
warning('on', 'MATLAB:polyshape:repairedBySimplify');

T_clip = table(res_id(1:ptr), res_level(1:ptr), res_country(1:ptr), res_continent(1:ptr), res_area(1:ptr), ...
    'VariableNames', {'Hylak_id', 'Suitability_Level', 'Country', 'Continent', 'Clipped_Area_km2'});
save(fullfile(out_dir, '03_Clipped_Lake_Country_Mapping.mat'), 'T_clip', '-v7.3');
writetable(T_clip, fullfile(out_dir, '03_Clipped_Lake_Country_Mapping.csv'));

%% 6. Area conservation check and summary tables
clipped_total_area = sum(T_clip.Clipped_Area_km2);
fprintf('\n[5/6] Area conservation: %.2f / %.2f km^2 (%.2f%%) | Fallback lakes: %d (%.2f%%)\n', ...
    clipped_total_area, raw_total_area, clipped_total_area/raw_total_area*100, ...
    fallback_cnt, fallback_area/raw_total_area*100);

[G_cont, cont_names] = findgroups(T_clip.Continent);
cont_area = splitapply(@sum, T_clip.Clipped_Area_km2, G_cont);
T_cont = sortrows(table(cont_names, cont_area, cont_area/clipped_total_area*100, ...
    'VariableNames', {'Continent', 'Area_km2', 'Share_pct'}), 'Area_km2', 'descend');

[G_ctry, ctry_names] = findgroups(T_clip.Country);
ctry_area = splitapply(@sum, T_clip.Clipped_Area_km2, G_ctry);
T_ctry = sortrows(table(ctry_names, ctry_area, ctry_area/clipped_total_area*100, ...
    'VariableNames', {'Country', 'Area_km2', 'Share_pct'}), 'Area_km2', 'descend');
T_top10 = T_ctry(1:min(10, height(T_ctry)), :);

writetable(T_cont, fullfile(out_dir, 'Fig3a_Continent_Summary.xlsx'));
writetable(T_ctry, fullfile(out_dir, 'Fig3b_Country_Summary.xlsx'));

%% 7. Export publication-ready Fig. 3b (Top 10 countries, Times New Roman 10.5 pt, 600 DPI)
fprintf('[6/6] Exporting Fig. 3b (600 DPI PNG + vector PDF)...\n');
FS = 10.5;
fig5 = figure('Units', 'centimeters', 'Position', [4, 4, 16.0, 10.2], 'Color', 'w');
ax5  = axes(fig5);
y5   = flip(T_top10.Country);
x5   = flip(T_top10.Area_km2);

barh(ax5, 1:numel(y5), x5, 0.60, 'FaceColor', [0.353, 0.651, 0.545], 'EdgeColor', 'none');
xlim5 = max(x5) * 1.24;
set(ax5, 'YTick', 1:numel(y5), 'YTickLabel', y5, ...
    'FontName', 'Times New Roman', 'FontSize', FS, ...
    'TickDir', 'out', 'Box', 'off', 'LineWidth', 1.0, ...
    'XLim', [0, xlim5], 'YLim', [0.4, numel(y5) + 0.6]);
ax5.XAxis.Exponent = 0;
ax5.XTickLabel = arrayfun(@fmt_int, ax5.XTick, 'UniformOutput', false);

xlabel(ax5, 'Total Suitable Area (km^2)', 'FontName', 'Times New Roman', ...
    'FontSize', FS, 'FontWeight', 'bold');
grid(ax5, 'on'); ax5.YGrid = 'off'; ax5.GridLineStyle = '--'; ax5.GridAlpha = 0.25;

for i = 1:numel(x5)
    text(ax5, x5(i) + xlim5 * 0.015, i, fmt_int(x5(i)), ...
        'FontName', 'Times New Roman', 'FontSize', FS, ...
        'FontWeight', 'bold', 'VerticalAlignment', 'middle');
end

exportgraphics(fig5, fullfile(out_dir, 'Fig3b_Top10_Countries.png'), 'Resolution', 600);
exportgraphics(fig5, fullfile(out_dir, 'Fig3b_Top10_Countries.pdf'), 'ContentType', 'vector');
fprintf('Done. Outputs saved to: %s\n', out_dir);

function str = fmt_int(val)
    s = sprintf('%.0f', round(val));
    str = regexprep(s, '(\d)(?=(\d{3})+$)', '$1,');
end

function s = standardize_country_name(raw_s)
    s = strtrim(string(raw_s));
    if strlength(s) == 0, return; end
    u = upper(s);
    if ismember(u, ["UNITED STATES OF AMERICA", "USA", "UNITED STATES"])
        s = "United States"; return;
    elseif ismember(u, ["RUSSIA", "RUSSIAN FEDERATION"])
        s = "Russian Federation"; return;
    end
    words = split(lower(s), " ");
    for k = 1:numel(words)
        if strlength(words(k)) > 0 && ~ismember(words(k), ["of", "and", "the"])
            c = char(words(k));
            c(1) = upper(c(1));
            words(k) = string(c);
        end
    end
    s = strjoin(words, " ");
end
