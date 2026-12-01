%% plot_FigS2_sensitivity_tornado.m
% Computes single-sided minimum lake area sensitivity (2.0 vs 0.1 km^2 baseline)
% and generates Supplementary Fig. 2 (Times New Roman 10.5 pt, 600 DPI).

clear; clc; close all;

out_dir   = fullfile('.', 'outputs');
tier_file = fullfile(out_dir, '01_Tiered_Screening_Results.mat');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

if exist(tier_file, 'file')
    load(tier_file, 'area_v', 'suit_level');
    suit_mask       = (suit_level > 0);
    base_area       = sum(area_v(suit_mask), 'omitnan');
    strict_area     = sum(area_v(suit_mask & area_v >= 2.0), 'omitnan');
    area_strict_pct = (strict_area - base_area) / base_area * 100;
else
    area_strict_pct = -10.53;
end

labels_top = { ...
    'Surface Coverage Ratio', ...
    'Radiation Lower Threshold', ...
    'Minimum Lake Area Requirement', ...
    'Long-term Module Degradation', ...
    'Water Cooling Gain Coefficient'};

labels_sub = { ...
    '(5% vs 30%)', ...
    '(3.5 vs 2.5 kWh/m^2/day)', ...
    '(2.0 vs 0.1 km^2 baseline)', ...
    '(25-year lifecycle vs none)', ...
    '(0% vs 5%)'};

neg_vals = [-50.00, -12.89, area_strict_pct, -7.50, -3.27];
pos_vals = [200.00,  23.30, 0.00,             0.00,  1.57];

n = numel(labels_top);
y = n:-1:1;

FS  = 10.5;
fig = figure('Units', 'centimeters', 'Position', [3, 3, 17.5, 10.2], 'Color', 'w');
ax  = axes(fig, 'Position', [0.34, 0.14, 0.62, 0.80]);
hold(ax, 'on');

c_blue = [0.165, 0.365, 0.616];
c_red  = [0.765, 0.235, 0.184];

b1 = barh(ax, y, neg_vals, 0.52, 'FaceColor', c_blue, 'EdgeColor', 'none');
b2 = barh(ax, y, pos_vals, 0.52, 'FaceColor', c_red,  'EdgeColor', 'none');
xline(ax, 0, 'k-', 'LineWidth', 1.1);

set(ax, 'YTick', fliplr(y), 'YTickLabel', [], ...
    'FontName', 'Times New Roman', 'FontSize', FS, ...
    'TickDir', 'out', 'Box', 'off', 'LineWidth', 1.0, ...
    'XLim', [-105, 260], 'XTick', -100:50:250, ...
    'YLim', [0.35, n + 0.65]);
grid(ax, 'on'); ax.YGrid = 'off'; ax.GridLineStyle = '--'; ax.GridAlpha = 0.22;

xlabel(ax, 'Percentage Change in Global Generation Potential Relative to Baseline (%)', ...
    'FontName', 'Times New Roman', 'FontSize', FS, 'FontWeight', 'bold');

for i = 1:n
    text(ax, -112, y(i) + 0.14, labels_top{i}, ...
        'FontName', 'Times New Roman', 'FontSize', FS, ...
        'HorizontalAlignment', 'right', 'VerticalAlignment', 'middle', 'Clipping', 'off');
    text(ax, -112, y(i) - 0.17, labels_sub{i}, ...
        'FontName', 'Times New Roman', 'FontSize', FS - 0.5, ...
        'Color', [0.30 0.30 0.30], 'Interpreter', 'tex', ...
        'HorizontalAlignment', 'right', 'VerticalAlignment', 'middle', 'Clipping', 'off');
end

for i = 1:n
    if neg_vals(i) < 0
        text(ax, neg_vals(i) - 4, y(i), sprintf('%.2f%%', neg_vals(i)), ...
            'FontName', 'Times New Roman', 'FontSize', FS, 'FontWeight', 'bold', ...
            'Color', c_blue, 'BackgroundColor', 'w', 'Margin', 0.5, ...
            'HorizontalAlignment', 'right', 'VerticalAlignment', 'middle');
    end
    if pos_vals(i) > 0
        text(ax, pos_vals(i) + 4, y(i), sprintf('+%.2f%%', pos_vals(i)), ...
            'FontName', 'Times New Roman', 'FontSize', FS, 'FontWeight', 'bold', ...
            'Color', c_red, 'BackgroundColor', 'w', 'Margin', 0.5, ...
            'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle');
    end
end

lgd = legend(ax, [b1, b2], ...
    {'Stricter Scenario / Lower Setting', 'Relaxed Scenario / Higher Setting'}, ...
    'FontName', 'Times New Roman', 'FontSize', FS, 'Box', 'off');
set(lgd, 'Units', 'normalized', 'Position', [0.56, 0.25, 0.38, 0.14]);

exportgraphics(fig, fullfile(out_dir, 'Fig_S2_Sensitivity_Tornado.png'), 'Resolution', 600);
exportgraphics(fig, fullfile(out_dir, 'Fig_S2_Sensitivity_Tornado.pdf'), 'ContentType', 'vector');
