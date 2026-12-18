%% export_figures.m
% Export high-resolution gallery PNGs for the showcase from Q2(c) data.
%
% Usage:
%   matlab -batch "run('export_figures.m')"
%
% Writes to showcase/public/figures/:
%   mission-ground-track.png
%   altitude-tracking.png
%   cross-track-bank.png

proj = fileparts(mfilename('fullpath'));
cd(proj);

fig_dir = fullfile(proj, 'showcase', 'public', 'figures');
if ~exist(fig_dir, 'dir')
    mkdir(fig_dir);
end

set(0, 'DefaultFigureVisible', 'off');

dpi = 300;

if ~exist('out', 'var') || ~exist('WP', 'var')
    assert(exist('q2c_out.mat', 'file') == 2, ...
        'Missing q2c_out.mat. Run Project_Q2 through Q2(c) first.');
    load('q2c_out.mat', 'out', 'WP', 'h0');
end
if ~exist('h0', 'var') || isempty(h0)
    h0 = 0;
end

N = out.Xe.Data(:, 1);
E = out.Xe.Data(:, 2);

% 1) Ground track
f1 = figure('Color', 'w', 'Units', 'pixels', 'Position', [80 80 1500 900]);
ax1 = axes('Parent', f1);
plot(ax1, E, N, 'Color', [0.00 0.35 0.75], 'LineWidth', 2.2);
hold(ax1, 'on');
plot(ax1, WP(:, 2), WP(:, 1), '--o', ...
    'Color', [0.80 0.15 0.12], 'LineWidth', 2.0, ...
    'MarkerSize', 8, 'MarkerFaceColor', 'w');
xlabel(ax1, 'East position (m)');
ylabel(ax1, 'North position (m)');
title(ax1, 'Nonlinear Mission Ground Track');
lgd = legend(ax1, 'Actual flight path', 'Desired flight path', 'Location', 'northeast');
grid(ax1, 'on');
axis(ax1, 'equal');
style_axes(ax1, lgd, false);
exportgraphics(f1, fullfile(fig_dir, 'mission-ground-track.png'), 'Resolution', dpi);
close(f1);
fprintf('Wrote mission-ground-track.png @ %d dpi\n', dpi);

% 2) Altitude tracking
distance = [0; cumsum(sqrt(diff(N).^2 + diff(E).^2))];
h_actual = out.h.Data;
h_ref = out.rh.Data + h0;
distance_h = interp1(out.Xe.Time, distance, out.h.Time);
distance_ref = interp1(out.Xe.Time, distance, out.rh.Time);

f2 = figure('Color', 'w', 'Units', 'pixels', 'Position', [80 80 1500 860]);
ax2 = axes('Parent', f2);
plot(ax2, distance_h, h_actual, 'Color', [0.00 0.35 0.75], 'LineWidth', 2.2);
hold(ax2, 'on');
plot(ax2, distance_ref, h_ref, '--', 'Color', [0.80 0.15 0.12], 'LineWidth', 2.0);
xlabel(ax2, 'Distance flown (m)');
ylabel(ax2, 'Altitude (m)');
title(ax2, 'Altitude Tracking During Nonlinear Mission');
lgd = legend(ax2, 'Actual altitude', 'Reference altitude', 'Location', 'northeast');
grid(ax2, 'on');
style_axes(ax2, lgd, false);
exportgraphics(f2, fullfile(fig_dir, 'altitude-tracking.png'), 'Resolution', dpi);
close(f2);
fprintf('Wrote altitude-tracking.png @ %d dpi\n', dpi);

% 3) Cross-track + bank
phi_deg = rad2deg(out.bodyangle.Data(:, 1));

f3 = figure('Color', 'w', 'Units', 'pixels', 'Position', [80 80 1500 1100]);
tl = tiledlayout(f3, 2, 1, 'TileSpacing', 'loose', 'Padding', 'loose');

ax3 = nexttile(tl);
plot(ax3, out.y.Time, out.y.Data, 'Color', [0.00 0.35 0.75], 'LineWidth', 2.2);
xlabel(ax3, 'Time (s)');
ylabel(ax3, 'Cross-track y (m)');
title(ax3, 'Cross-Track Error During Nonlinear Mission');
grid(ax3, 'on');
style_axes(ax3, [], true);

ax4 = nexttile(tl);
plot(ax4, out.bodyangle.Time, phi_deg, 'Color', [0.00 0.35 0.75], 'LineWidth', 2.2);
xlabel(ax4, 'Time (s)');
ylabel(ax4, 'Bank \phi (deg)');
title(ax4, 'Bank Angle During Nonlinear Mission');
grid(ax4, 'on');
style_axes(ax4, [], true);

exportgraphics(f3, fullfile(fig_dir, 'cross-track-bank.png'), 'Resolution', dpi);
close(f3);
fprintf('Wrote cross-track-bank.png @ %d dpi\n', dpi);

fprintf('Gallery figures ready in %s\n', fig_dir);

function style_axes(ax, lgd, is_tiled)
    set(ax, ...
        'FontName', 'Helvetica', ...
        'FontSize', 13, ...
        'LineWidth', 1.15, ...
        'Box', 'on', ...
        'TickDir', 'out', ...
        'XColor', [0.15 0.15 0.18], ...
        'YColor', [0.15 0.15 0.18], ...
        'GridColor', [0.55 0.55 0.58], ...
        'GridAlpha', 0.35, ...
        'MinorGridAlpha', 0.15);
    grid(ax, 'on');
    ax.XAxis.FontSize = 12;
    ax.YAxis.FontSize = 12;

    t = title(ax, get(get(ax, 'Title'), 'String'), ...
        'FontSize', 17, 'FontWeight', 'bold', 'Color', [0.08 0.10 0.14]);
    xlabel(ax, get(get(ax, 'XLabel'), 'String'), 'FontSize', 13, 'Color', [0.18 0.20 0.24]);
    ylabel(ax, get(get(ax, 'YLabel'), 'String'), 'FontSize', 13, 'Color', [0.18 0.20 0.24]);

    % Keep title above the axes with clear space underneath
    ax.TitleHorizontalAlignment = 'center';
    try
        t.Margin = 4;
    catch
    end
    if ~is_tiled
        % Shorter axes box → clear gap under the title
        ax.Position = [0.12 0.14 0.78 0.68];
        t.Units = 'normalized';
        t.Position = [0.5, 1.14, 0];
    else
        % Tiled axes: lift title and leave air under it
        t.Units = 'normalized';
        t.Position = [0.5, 1.16, 0];
    end

    if ~isempty(lgd)
        set(lgd, ...
            'FontSize', 12, ...
            'Box', 'on', ...
            'EdgeColor', [0.70 0.72 0.75], ...
            'TextColor', [0.12 0.14 0.18]);
    end
end
