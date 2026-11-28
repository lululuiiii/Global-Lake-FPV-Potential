%% 03_extract_transboundary_lakes.m
% Extracts and archives area-allocation details for all shared transboundary
% suitable lakes (Hylak_id partitioned across >= 2 countries).

clear; clc;

out_dir = fullfile('.', 'outputs');
load(fullfile(out_dir, '03_Clipped_Lake_Country_Mapping.mat'), 'T_clip');
load(fullfile(out_dir, '02_Suitable_Lakes_Polygons_v2.mat'), 'L');

l_ids   = double([L.Hylak_id]');
l_names = strtrim(string({L.Lake_name}'));
l_areas = double([L.Lake_area]');

[~, loc] = ismember(T_clip.Hylak_id, l_ids);
T_clip.Lake_name       = l_names(loc);
T_clip.Total_Area_km2  = l_areas(loc);
T_clip.Split_Share_pct = T_clip.Clipped_Area_km2 ./ T_clip.Total_Area_km2 * 100;

[G, unique_ids] = findgroups(T_clip.Hylak_id);
ctry_counts = splitapply(@numel, T_clip.Country, G);
trans_ids   = unique_ids(ctry_counts >= 2);

T_trans = T_clip(ismember(T_clip.Hylak_id, trans_ids), :);
[~, loc_cnt] = ismember(T_trans.Hylak_id, unique_ids);
T_trans.Country_Count = ctry_counts(loc_cnt);

T_trans = sortrows(T_trans, {'Total_Area_km2', 'Hylak_id', 'Clipped_Area_km2'}, ...
    {'descend', 'ascend', 'descend'});
T_trans = T_trans(:, {'Hylak_id', 'Lake_name', 'Continent', 'Suitability_Level', ...
    'Total_Area_km2', 'Country_Count', 'Country', 'Clipped_Area_km2', 'Split_Share_pct'});

save(fullfile(out_dir, '04_Transboundary_Lakes_Split_Details.mat'), 'T_trans', '-v7.3');
writetable(T_trans, fullfile(out_dir, '04_Transboundary_Lakes_Split_Details.xlsx'));
writetable(T_trans, fullfile(out_dir, '04_Transboundary_Lakes_Split_Details.csv'));

fprintf('Identified %d transboundary suitable lakes (%d country-lake records).\n', ...
    numel(trans_ids), height(T_trans));
fprintf('Total transboundary area: %.2f km^2 (%.2f%% of global suitable area).\n', ...
    sum(l_areas(ismember(l_ids, trans_ids))), ...
    sum(l_areas(ismember(l_ids, trans_ids))) / sum(l_areas) * 100);
