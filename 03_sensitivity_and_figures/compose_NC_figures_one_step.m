%% compose_NC_figures_one_step.m
% One-step MATLAB script to format, beautify, and composite all 12 original
% figures into 7 Nature Communications (NC)-compliant main figures:
%   - Official NPG (Nature Publishing Group) colorblind-safe palette
%   - Modern donut charts with centered totals for Fig. 3a and Fig. 5b
%   - Minimalist dark-grey (#262626) axes, 0.75 pt lines, subtle dashed grids
%   - Strict Arial typography: 10 pt bold lowercase labels (a, b, c) without
%     parentheses at top-left, 8 pt Sentence-case axis titles, 7-7.5 pt ticks
%   - Exact 18.0 cm double-column width, 600 DPI PNG + vector PDF export
%
% Mapping (12 original PNGs -> 7 NC Main Figures):
%   Fig1.png                -> NC_figures/Fig1 (a, b: Thermodynamic schematic)
%   Fig2.png + Fig3.png     -> NC_figures/Fig2 (a: 554 operational | b: 155,202 suitable)
%   Native NPG Donut + Bar  -> NC_figures/Fig3 (a: Continental donut | b: Top 10 countries)
%   Fig6.png + Native Bar   -> NC_figures/Fig4 (a: 4 hotspots map | b: Hotspot areas)
%   Fig8.png (left) + Donut -> NC_figures/Fig5 (a: Capacity histogram | b: Scale donut)
%   Fig9.png                -> NC_figures/Fig6 (Global FPV capacity factor map)
%   Fig10 + Fig12 + Fig11   -> NC_figures/Fig7 (a: PDF | b: Climate zones | c: Latitude)
%
% Usage:
%   1. Place your original Fig1.png ... Fig12.png into 'in_dir' below.
%   2. Run this script in MATLAB (R2020b or later).
%   3. Upload NC_figures/Fig1.png ... Fig7.png into Overleaf 'figures/' and recompile.

clear; clc; close all;

%% 1. User-configurable folders & NPG styling constants
in_dir  = fullfile('.', 'figures');     % Folder containing original Fig1.png ... Fig12.png
out_dir = fullfile('.', 'NC_figures');  % Output folder for NC-compliant Fig1 ... Fig7
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

FONT      = 'Arial';
AX_COL    = [0.15, 0.15, 0.15]; % Soft dark grey (#262626)
GRID_COL  = [0.50, 0.50, 0.50];

% Nature Publishing Group (NPG) palette
NPG_BLUE    = [0.235, 0.329, 0.533]; % #3C5488
NPG_TEAL    = [0.000, 0.627, 0.529]; % #00A087
NPG_RED     = [0.902, 0.294, 0.208]; % #E64B35
NPG_SKY     = [0.302, 0.733, 0.835]; % #4DBBD5
NPG_APRICOT = [0.953, 0.608, 0.498]; % #F39B7F
NPG_SLATE   = [0.518, 0.569, 0.706]; % #8491B4

%% 2. Fig. 1 (Thermodynamic schematic: remove bottom (a)/(b), add NC top-left a/b)
fprintf('[1/7] Formatting Fig. 1 (Thermodynamic schematic)...\n');
img1 = trim_white(read_rgb(fullfile(in_dir, 'Fig1.png')));
[h1, ~, ~] = size(img1);
img1(round(h1*0.89):end, :, :) = 255; % Mask old bottom "(a) GROUND-MOUNTED..." labels
img1 = trim_white(img1);

fig1 = figure('Units', 'centimeters', 'Position', [2, 2, 18.0, 7.2], 'Color', 'w');
ax1  = axes(fig1, 'Position', [0.02, 0.03, 0.96, 0.91]);
imshow(img1, 'Parent', ax1); axis(ax1, 'off');
add_panel_label(fig1, 0.012, 0.97, 'a', FONT, AX_COL);
add_panel_label(fig1, 0.502, 0.97, 'b', FONT, AX_COL);
save_nc_fig(fig1, out_dir, 'Fig1');

%% 3. Fig. 2 (Merged 2-panel: a, 554 operational FPV projects | b, 155,202 suitable lakes)
fprintf('[2/7] Compositing Fig. 2 (a: Operational 554 sites | b: Suitable 155,202 lakes)...\n');
img2 = trim_white(read_rgb(fullfile(in_dir, 'Fig2.png')));
img3 = trim_white(read_rgb(fullfile(in_dir, 'Fig3.png')));

fig2 = figure('Units', 'centimeters', 'Position', [2, 2, 18.0, 18.0], 'Color', 'w');
ax2a = axes(fig2, 'Position', [0.05, 0.510, 0.92, 0.440]);
imshow(img2, 'Parent', ax2a); axis(ax2a, 'off');
text(ax2a, -0.035, 1.02, 'a', 'Units', 'normalized', 'FontName', FONT, ...
    'FontSize', 10, 'FontWeight', 'bold', 'Color', AX_COL, ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom', 'Clipping', 'off');

ax2b = axes(fig2, 'Position', [0.05, 0.025, 0.92, 0.445]);
imshow(img3, 'Parent', ax2b); axis(ax2b, 'off');
text(ax2b, -0.035, 1.02, 'b', 'Units', 'normalized', 'FontName', FONT, ...
    'FontSize', 10, 'FontWeight', 'bold', 'Color', AX_COL, ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom', 'Clipping', 'off');
save_nc_fig(fig2, out_dir, 'Fig2');

%% 4. Fig. 3 (Native NPG 2-panel: a, Continental donut | b, Top 10 countries bar)
fprintf('[3/7] Plotting NPG-styled Fig. 3 (a: Continental donut | b: Top 10 countries)...\n');
fig3 = figure('Units', 'centimeters', 'Position', [2, 2, 18.0, 8.8], 'Color', 'w');

% --- Panel a: Modern Donut Chart ---
continents = {'North America', 'Asia', 'Europe', 'South America', 'Africa', 'Oceania'};
c_areas    = [316563, 90583, 81202, 25547, 23563, 2838];
c_pcts     = c_areas / sum(c_areas) * 100;
c_colors   = [NPG_BLUE; NPG_TEAL; NPG_RED; NPG_SKY; NPG_APRICOT; NPG_SLATE];

ax3a = axes(fig3, 'Position', [0.02, 0.16, 0.40, 0.75]);
hold(ax3a, 'on');
draw_donut(ax3a, c_areas, c_colors, 0.54, 1.00);

% Centered total annotation inside donut hole
text(ax3a, 0,  0.10, sprintf('%s km^2', fmt_int(sum(c_areas))), 'FontName', FONT, 'FontSize', 8.0, ...
    'FontWeight', 'bold', 'Color', AX_COL, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Interpreter', 'tex');
text(ax3a, 0, -0.14, 'Total area', 'FontName', FONT, 'FontSize', 7.0, ...
    'Color', [0.40 0.40 0.40], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');

% Percentage labels with clean leader lines for small slices
cum_ang = [0, cumsum(c_areas) / sum(c_areas) * 2 * pi];
mid_ang = pi/2 - (cum_ang(1:end-1) + cum_ang(2:end)) / 2; % Clockwise from 12 o'clock
for i = 1:numel(c_areas)
    th  = mid_ang(i);
    lbl = sprintf('%.1f%%', c_pcts(i));
    if c_pcts(i) >= 10
        r_t = 1.18;
        ha = 'center';
        if cos(th) > 0.25, ha = 'left'; elseif cos(th) < -0.25, ha = 'right'; end
        text(ax3a, r_t*cos(th), r_t*sin(th), lbl, 'FontName', FONT, 'FontSize', 7.5, ...
            'FontWeight', 'bold', 'Color', AX_COL, 'HorizontalAlignment', ha, 'VerticalAlignment', 'middle');
    else
        x0 = 1.01 * cos(th); y0 = 1.01 * sin(th);
        if i == 4
            tx = 1.24*cos(th) - 0.14; ty = 1.24*sin(th) - 0.05; ha = 'right';
        elseif i == 5
            tx = 1.26*cos(th) - 0.10; ty = 1.26*sin(th) + 0.06; ha = 'right';
        else
            tx = 1.26*cos(th) - 0.06; ty = 1.28*sin(th) + 0.16; ha = 'right';
        end
        plot(ax3a, [x0, tx + 0.04], [y0, ty], '-', 'Color', [0.55 0.55 0.55], 'LineWidth', 0.6);
        text(ax3a, tx, ty, lbl, 'FontName', FONT, 'FontSize', 7.2, ...
            'FontWeight', 'bold', 'Color', AX_COL, 'HorizontalAlignment', ha, 'VerticalAlignment', 'middle');
    end
end
axis(ax3a, 'equal'); xlim(ax3a, [-1.58, 1.52]); ylim(ax3a, [-1.38, 1.48]); axis(ax3a, 'off');

% Dummy patches for clean 2-column legend
h_leg3 = gobjects(numel(continents), 1);
leg_lbl3 = cell(numel(continents), 1);
for i = 1:numel(continents)
    h_leg3(i) = patch(ax3a, NaN, NaN, c_colors(i,:), 'EdgeColor', 'none');
    leg_lbl3{i} = sprintf('%s (%s km^2)', continents{i}, fmt_int(c_areas(i)));
end
lgd3 = legend(ax3a, h_leg3, leg_lbl3, 'FontName', FONT, 'FontSize', 6.8, ...
    'TextColor', AX_COL, 'Interpreter', 'tex', 'Box', 'off', 'NumColumns', 2);
set(lgd3, 'Units', 'normalized', 'Position', [0.01, 0.01, 0.45, 0.15]);

% --- Panel b: Top 10 Countries horizontal bar chart ---
countries = {'United States', 'Canada', 'China', 'Turkmenistan', 'Russian Federation', ...
             'Brazil', 'India', 'Finland', 'Ukraine', 'Sweden'};
n_areas   = [201415, 106548, 27119, 18853, 17533, 14704, 13883, 13598, 9415, 8823];

ax3b = axes(fig3, 'Position', [0.585, 0.14, 0.385, 0.80]);
y3b  = flip(countries);
x3b  = flip(n_areas);
barh(ax3b, 1:numel(y3b), x3b, 0.60, 'FaceColor', NPG_TEAL, 'EdgeColor', 'none');
xlim3b = max(x3b) * 1.28;
set(ax3b, 'YTick', 1:numel(y3b), 'YTickLabel', y3b, ...
    'FontName', FONT, 'FontSize', 7.5, 'XColor', AX_COL, 'YColor', AX_COL, ...
    'TickDir', 'out', 'Box', 'off', 'LineWidth', 0.75, ...
    'XLim', [0, xlim3b], 'YLim', [0.35, numel(y3b)+0.65]);
ax3b.XAxis.Exponent = 0;
ax3b.XTick = 0:50000:200000;
ax3b.XTickLabel = arrayfun(@fmt_int, ax3b.XTick, 'UniformOutput', false);
xlabel(ax3b, 'Total suitable area (km^2)', 'FontName', FONT, 'FontSize', 8.0, ...
    'FontWeight', 'bold', 'Color', AX_COL);
grid(ax3b, 'on'); ax3b.YGrid = 'off'; ax3b.GridLineStyle = '--';
ax3b.GridColor = GRID_COL; ax3b.GridAlpha = 0.15;
for i = 1:numel(x3b)
    text(ax3b, x3b(i) + xlim3b*0.02, i, fmt_int(x3b(i)), ...
        'FontName', FONT, 'FontSize', 7.2, 'FontWeight', 'bold', ...
        'Color', AX_COL, 'VerticalAlignment', 'middle');
end

add_panel_label(fig3, 0.010, 0.975, 'a', FONT, AX_COL);
add_panel_label(fig3, 0.465, 0.975, 'b', FONT, AX_COL);
save_nc_fig(fig3, out_dir, 'Fig3');

%% 5. Fig. 4 (2-panel: a, 4 macro-lake hotspots map | b, NPG bar chart with commas)
fprintf('[4/7] Compositing NPG-styled Fig. 4 (a: Hotspots map | b: Hotspot areas)...\n');
img6 = trim_white(read_rgb(fullfile(in_dir, 'Fig6.png')));

fig4 = figure('Units', 'centimeters', 'Position', [2, 2, 18.0, 14.4], 'Color', 'w');
ax4a = axes(fig4, 'Position', [0.04, 0.44, 0.92, 0.53]);
imshow(img6, 'Parent', ax4a); axis(ax4a, 'off');

h_names = {'N.A. Great Lakes', 'N. European Postglacial', 'E. Asian Monsoon', 'E. African Rift Valley'};
h_areas = [279371, 31834, 15011, 9384];
h_pcts  = [51.8, 5.9, 2.8, 1.7];
h_cols  = [NPG_BLUE; NPG_RED; NPG_TEAL; NPG_APRICOT];

ax4b = axes(fig4, 'Position', [0.12, 0.10, 0.82, 0.28]);
hold(ax4b, 'on');
for i = 1:4
    bar(ax4b, i, h_areas(i), 0.48, 'FaceColor', h_cols(i,:), 'EdgeColor', 'none');
    lbl = sprintf('%s km^2\n(%.1f%% of global)', fmt_int(h_areas(i)), h_pcts(i));
    text(ax4b, i, h_areas(i) + 12000, lbl, 'FontName', FONT, 'FontSize', 7.3, ...
        'FontWeight', 'bold', 'Color', AX_COL, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Interpreter', 'tex');
end
set(ax4b, 'XTick', 1:4, 'XTickLabel', h_names, 'FontName', FONT, 'FontSize', 7.8, ...
    'XColor', AX_COL, 'YColor', AX_COL, 'TickDir', 'out', 'Box', 'off', ...
    'LineWidth', 0.75, 'XLim', [0.4, 4.6], 'YLim', [0, 360000]);
ax4b.YAxis.Exponent = 0;
ax4b.YTick = 0:100000:300000;
ax4b.YTickLabel = arrayfun(@fmt_int, ax4b.YTick, 'UniformOutput', false);
ylabel(ax4b, 'Total suitable area (km^2)', 'FontName', FONT, 'FontSize', 8.0, ...
    'FontWeight', 'bold', 'Color', AX_COL);
grid(ax4b, 'on'); ax4b.XGrid = 'off'; ax4b.GridLineStyle = '--';
ax4b.GridColor = GRID_COL; ax4b.GridAlpha = 0.15;

add_panel_label(fig4, 0.012, 0.985, 'a', FONT, AX_COL);
add_panel_label(fig4, 0.012, 0.415, 'b', FONT, AX_COL);
save_nc_fig(fig4, out_dir, 'Fig4');

%% 6. Fig. 5 (2-panel: a, Capacity histogram from Fig8 | b, Native NPG Scale Donut)
fprintf('[5/7] Compositing NPG-styled Fig. 5 (a: Capacity histogram | b: Scale donut)...\n');
img8 = trim_white(read_rgb(fullfile(in_dir, 'Fig8.png')));
[h8, w8, ~] = size(img8);
% Isolate left histogram panel (first 54% width) and remove only bottom "(a)" (keep X-axis title intact)
img8_left = img8(1:round(h8*0.942), 1:round(w8*0.54), :);
img8_left = trim_white(img8_left);

fig5 = figure('Units', 'centimeters', 'Position', [2, 2, 18.0, 8.0], 'Color', 'w');
ax5a = axes(fig5, 'Position', [0.02, 0.05, 0.51, 0.88]);
imshow(img8_left, 'Parent', ax5a); axis(ax5a, 'off');

% --- Panel b: Modern Donut Chart for Scale Contribution ---
s_labels = {'Giant (>100 MW)', 'Large (10–100 MW)', 'Medium (1–10 MW)'};
s_shares = [81.7, 11.0, 7.3];
s_colors = [NPG_TEAL; NPG_RED; NPG_BLUE];

ax5b = axes(fig5, 'Position', [0.55, 0.24, 0.42, 0.68]);
hold(ax5b, 'on');
draw_donut(ax5b, s_shares, s_colors, 0.54, 1.00);

text(ax5b, 0,  0.10, '5.33 TW', 'FontName', FONT, 'FontSize', 9.0, ...
    'FontWeight', 'bold', 'Color', AX_COL, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
text(ax5b, 0, -0.14, 'Total capacity', 'FontName', FONT, 'FontSize', 7.0, ...
    'Color', [0.40 0.40 0.40], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');

cum_s = [0, cumsum(s_shares) / sum(s_shares) * 2 * pi];
mid_s = pi/2 - (cum_s(1:end-1) + cum_s(2:end)) / 2;
for i = 1:numel(s_shares)
    th  = mid_s(i);
    r_t = 1.20;
    ha  = 'center';
    if cos(th) > 0.20, ha = 'left'; elseif cos(th) < -0.20, ha = 'right'; end
    text(ax5b, r_t*cos(th), r_t*sin(th), sprintf('%.1f%%', s_shares(i)), ...
        'FontName', FONT, 'FontSize', 7.8, 'FontWeight', 'bold', ...
        'Color', AX_COL, 'HorizontalAlignment', ha, 'VerticalAlignment', 'middle');
end
axis(ax5b, 'equal'); xlim(ax5b, [-1.50, 1.50]); ylim(ax5b, [-1.35, 1.40]); axis(ax5b, 'off');

h_leg5 = gobjects(3, 1);
for i = 1:3
    h_leg5(i) = patch(ax5b, NaN, NaN, s_colors(i,:), 'EdgeColor', 'none');
end
lgd5 = legend(ax5b, h_leg5, s_labels, 'FontName', FONT, 'FontSize', 7.2, ...
    'TextColor', AX_COL, 'Box', 'off', 'NumColumns', 2);
set(lgd5, 'Units', 'normalized', 'Position', [0.55, 0.02, 0.43, 0.18]);

add_panel_label(fig5, 0.012, 0.975, 'a', FONT, AX_COL);
add_panel_label(fig5, 0.555, 0.975, 'b', FONT, AX_COL);
save_nc_fig(fig5, out_dir, 'Fig5');

%% 7. Fig. 6 (Global spatial distribution of simulated FPV capacity factors)
fprintf('[6/7] Formatting Fig. 6 (Global FPV capacity factor map)...\n');
export_clean_single(fullfile(in_dir, 'Fig9.png'), out_dir, 'Fig6', 18.0);

%% 8. Fig. 7 (3-panel: a, FPV vs GPV PDF | b, Climate zones | c, Latitudinal gradient)
fprintf('[7/7] Compositing Fig. 7 (a: PDF | b: Climate zones | c: Latitudinal gradient)...\n');
img10 = trim_white(read_rgb(fullfile(in_dir, 'Fig10.png')));
img12 = trim_white(read_rgb(fullfile(in_dir, 'Fig12.png')));
img11 = trim_white(read_rgb(fullfile(in_dir, 'Fig11.png')));

fig7 = figure('Units', 'centimeters', 'Position', [2, 2, 18.0, 15.0], 'Color', 'w');
ax7a = axes(fig7, 'Position', [0.03, 0.55, 0.45, 0.41]);
imshow(img10, 'Parent', ax7a); axis(ax7a, 'off');

ax7b = axes(fig7, 'Position', [0.52, 0.55, 0.45, 0.41]);
imshow(img12, 'Parent', ax7b); axis(ax7b, 'off');

ax7c = axes(fig7, 'Position', [0.05, 0.03, 0.90, 0.46]);
imshow(img11, 'Parent', ax7c); axis(ax7c, 'off');

add_panel_label(fig7, 0.012, 0.985, 'a', FONT, AX_COL);
add_panel_label(fig7, 0.502, 0.985, 'b', FONT, AX_COL);
add_panel_label(fig7, 0.012, 0.515, 'c', FONT, AX_COL);
save_nc_fig(fig7, out_dir, 'Fig7');

fprintf('\nDone! All 7 NPG-styled NC figures saved to: %s\n', out_dir);

%% ================= Helper Functions =================
function draw_donut(ax, vals, cols, r_in, r_out)
    tot = sum(vals);
    ang_start = pi / 2; % 12 o'clock, clockwise
    for k = 1:numel(vals)
        ang_span = vals(k) / tot * 2 * pi;
        ang_end  = ang_start - ang_span;
        t_out    = linspace(ang_start, ang_end, max(12, round(ang_span * 60)));
        t_in     = fliplr(t_out);
        vx = [r_out * cos(t_out), r_in * cos(t_in)];
        vy = [r_out * sin(t_out), r_in * sin(t_in)];
        patch(ax, vx, vy, cols(k, :), 'EdgeColor', 'w', 'LineWidth', 1.2);
        ang_start = ang_end;
    end
end

function rgb = read_rgb(filepath)
    [img, map, alpha] = imread(filepath);
    if ~isempty(map)
        rgb = uint8(ind2rgb(img, map) * 255);
    elseif size(img, 3) == 1
        rgb = cat(3, img, img, img);
    else
        rgb = img(:, :, 1:3);
    end
    if ~isempty(alpha)
        a = double(alpha) / 255;
        rgb = uint8(double(rgb) .* a + 255 .* (1 - a));
    end
end

function out = trim_white(rgb)
    mask = any(rgb < 250, 3);
    rows = find(any(mask, 2));
    cols = find(any(mask, 1));
    if isempty(rows) || isempty(cols), out = rgb; return; end
    pad = 8;
    r1 = max(1, rows(1) - pad); r2 = min(size(rgb,1), rows(end) + pad);
    c1 = max(1, cols(1) - pad); c2 = min(size(rgb,2), cols(end) + pad);
    out = rgb(r1:r2, c1:c2, :);
end

function add_panel_label(fig, x_norm, y_norm, lbl, font_name, col)
    annotation(fig, 'textbox', [x_norm, y_norm - 0.045, 0.04, 0.045], ...
        'String', lbl, 'FontName', font_name, 'FontSize', 10, 'FontWeight', 'bold', ...
        'Color', col, 'EdgeColor', 'none', 'BackgroundColor', 'none', ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'Margin', 0);
end

function export_clean_single(in_path, out_dir, name, width_cm)
    rgb = trim_white(read_rgb(in_path));
    [h, w, ~] = size(rgb);
    height_cm = width_cm * (h / w);
    fig = figure('Units', 'centimeters', 'Position', [2, 2, width_cm, height_cm], 'Color', 'w');
    ax  = axes(fig, 'Position', [0.02, 0.02, 0.96, 0.96]);
    imshow(rgb, 'Parent', ax); axis(ax, 'off');
    save_nc_fig(fig, out_dir, name);
end

function save_nc_fig(fig, out_dir, name)
    exportgraphics(fig, fullfile(out_dir, [name '.png']), 'Resolution', 600, 'BackgroundColor', 'white');
    exportgraphics(fig, fullfile(out_dir, [name '.pdf']), 'ContentType', 'vector', 'BackgroundColor', 'white');
    close(fig);
end

function str = fmt_int(val)
    s = sprintf('%.0f', round(val));
    str = regexprep(s, '(\d)(?=(\d{3})+$)', '$1,');
end
