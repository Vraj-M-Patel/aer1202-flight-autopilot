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
f1 = figure('Color', 'w', 'Units', 'pixels', 'Position', [80 80 1400 820]);
plot(E, N, 'b', 'LineWidth', 2);
hold on;
plot(WP(:, 2), WP(:, 1), 'r--o', 'LineWidth', 2, 'MarkerSize', 9);
xlabel('East position (m)');
ylabel('North position (m)');
title('Nonlinear Mission Ground Track');
lgd = legend('Actual flight path', 'Desired flight path', 'Location', 'best');
grid on;
axis equal;
style_axes(gca, lgd);
exportgraphics(f1, fullfile(fig_dir, 'mission-ground-track.png'), 'Resolution', dpi);
close(f1);
fprintf('Wrote mission-ground-track.png @ %d dpi\n', dpi);

% 2) Altitude tracking
distance = [0; cumsum(sqrt(diff(N).^2 + diff(E).^2))];
h_actual = out.h.Data;
h_ref = out.rh.Data + h0;
distance_h = interp1(out.Xe.Time, distance, out.h.Time);
distance_ref = interp1(out.Xe.Time, distance, out.rh.Time);

f2 = figure('Color', 'w', 'Units', 'pixels', 'Position', [80 80 1400 780]);
plot(distance_h, h_actual, 'b', 'LineWidth', 2);
hold on;
plot(distance_ref, h_ref, 'r--', 'LineWidth', 2);
xlabel('Distance flown (m)');
ylabel('Altitude (m)');
title('Altitude Tracking During Nonlinear Mission');
lgd = legend('Actual altitude', 'Reference altitude', 'Location', 'best');
grid on;
style_axes(gca, lgd);
exportgraphics(f2, fullfile(fig_dir, 'altitude-tracking.png'), 'Resolution', dpi);
close(f2);
fprintf('Wrote altitude-tracking.png @ %d dpi\n', dpi);

% 3) Cross-track + bank
phi_deg = rad2deg(out.bodyangle.Data(:, 1));

f3 = figure('Color', 'w', 'Units', 'pixels', 'Position', [80 80 1400 960]);
ax1 = subplot(2, 1, 1);
plot(out.y.Time, out.y.Data, 'b', 'LineWidth', 2);
xlabel('Time (s)');
ylabel('Cross-track y (m)');
title('Cross-Track Error During Nonlinear Mission');
grid on;
style_axes(ax1, []);

ax2 = subplot(2, 1, 2);
plot(out.bodyangle.Time, phi_deg, 'b', 'LineWidth', 2);
xlabel('Time (s)');
ylabel('Bank \phi (deg)');
title('Bank Angle During Nonlinear Mission');
grid on;
style_axes(ax2, []);

exportgraphics(f3, fullfile(fig_dir, 'cross-track-bank.png'), 'Resolution', dpi);
close(f3);
fprintf('Wrote cross-track-bank.png @ %d dpi\n', dpi);

fprintf('Gallery figures ready in %s\n', fig_dir);

function style_axes(ax, lgd)
    set(ax, ...
        'FontName', 'Helvetica', ...
        'FontSize', 14, ...
        'LineWidth', 1.1, ...
        'Box', 'on');
    title(ax, get(get(ax, 'Title'), 'String'), 'FontSize', 16, 'FontWeight', 'bold');
    xlabel(ax, get(get(ax, 'XLabel'), 'String'), 'FontSize', 14);
    ylabel(ax, get(get(ax, 'YLabel'), 'String'), 'FontSize', 14);
    if ~isempty(lgd)
        set(lgd, 'FontSize', 13, 'Box', 'on');
    end
end
