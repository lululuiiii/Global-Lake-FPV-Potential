%% plot_Fig3a_regional_pie.m
% Generates Fig. 3a: Regional share of theoretically suitable water surface area
% (Times New Roman 10.5 pt, 600 DPI PNG + vector PDF).

clear; clc; close all;

out_dir = fullfile('.', 'outputs');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

continents = {'North America', 'Asia', 'Europe', 'South America', 'Africa', 'Oceania'};
areas      = [316563, 90583, 81202, 25547, 23563, 2838]; % km^2
pcts       = areas / sum(areas) * 100;

colors = [ ...
    0.298, 0.447, 0.690;
    0.333, 0.659, 0.408;
    0.867, 0.518, 0.322;
    0.769, 0.306, 0.322;
    0.506, 0.447, 0.702;
    0.576, 0.471, 0.376];

FS  = 10.5;
fig = figure('Units', 'centimeters', 'Position', [4, 4, 16.0, 9.2], 'Color', 'w');
ax  = axes(fig, 'Position', [0.04, 0.08, 0.56, 0.84]);
hold(ax, 'on');

h = pie(ax, areas, repmat({''}, size(areas)));
p_idx = 0;
for k = 1:numel(h)
    if isa(h(k), 'matlab.graphics.primitive.Patch')
        p_idx = p_idx + 1;
        set(h(k), 'FaceColor', colors(p_idx, :), 'EdgeColor', 'w', 'LineWidth', 1.2);
    end
end

cum_ang = [0, cumsum(areas) / sum(areas) * 2 * pi];
mid_ang = pi/2 + (cum_ang(1:end-1) + cum_ang(2:end)) / 2;

for i = 1:numel(areas)
    theta = mid_ang(i);
    lbl   = sprintf('%.1f%%', pcts(i));
    if pcts(i) >= 10
        r_txt = 1.16;
        tx = r_txt * cos(theta);
        ty = r_txt * sin(theta);
        h_align = 'center';
        if cos(theta) > 0.25, h_align = 'left';
        elseif cos(theta) < -0.25, h_align = 'right'; end
        text(ax, tx, ty, lbl, 'FontName', 'Times New Roman', ...
            'FontSize', FS, 'FontWeight', 'bold', ...
            'HorizontalAlignment', h_align, 'VerticalAlignment', 'middle');
    else
        x0 = 1.00 * cos(theta);
        y0 = 1.00 * sin(theta);
        if i == 4
            tx = 1.26 * cos(theta - 0.06);
            ty = 1.26 * sin(theta - 0.06) - 0.06;
        elseif i == 5
            tx = 1.30 * cos(theta);
            ty = 1.30 * sin(theta) + 0.02;
        else
            tx = 1.28 * cos(theta + 0.08);
            ty = 1.28 * sin(theta + 0.08) + 0.14;
        end
        plot(ax, [x0, tx*0.93], [y0, ty*0.95], '-', 'Color', [0.45 0.45 0.45], 'LineWidth', 0.7);
        text(ax, tx, ty, lbl, 'FontName', 'Times New Roman', ...
            'FontSize', FS, 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle');
    end
end

axis(ax, 'equal');
xlim(ax, [-1.45, 1.55]);
ylim(ax, [-1.35, 1.35]);
axis(ax, 'off');

leg_labels = cell(size(continents));
for i = 1:numel(continents)
    leg_labels{i} = sprintf('%s (%s km^2)', continents{i}, fmt_int(areas(i)));
end
lgd = legend(ax, leg_labels, 'FontName', 'Times New Roman', 'FontSize', FS, ...
    'Interpreter', 'tex', 'Box', 'off');
set(lgd, 'Units', 'normalized', 'Position', [0.60, 0.24, 0.38, 0.52]);

exportgraphics(fig, fullfile(out_dir, 'Fig3a_Regional_Share_Pie.png'), 'Resolution', 600);
exportgraphics(fig, fullfile(out_dir, 'Fig3a_Regional_Share_Pie.pdf'), 'ContentType', 'vector');

function str = fmt_int(val)
    s = sprintf('%.0f', round(val));
    str = regexprep(s, '(\d)(?=(\d{3})+$)', '$1,');
end
