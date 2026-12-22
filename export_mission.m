%% export_mission.m
% Export Q2(c) nonlinear mission time series for the web showcase.
%
% Usage:
%   1. Run Project_Q1.m then Project_Q2.m through Q2(c) so `out` and `WP` exist
%      (or stop after the mission sim and keep the workspace).
%   2. Run this script.
%   3. It writes showcase/public/data/mission.json

clearvars -except out WP h0
clc;

if ~exist('out', 'var') || ~exist('WP', 'var')
    error(['Workspace missing `out` and/or `WP`. ', ...
        'Run Project_Q2.m through the Q2(c) mission simulation first, ', ...
        'then run export_mission without clearing the workspace.']);
end

if ~exist('h0', 'var') || isempty(h0)
    h0 = 0;
end

% --- Master time base from NED position ---
t_full = out.Xe.Time(:);
N_full = out.Xe.Data(:, 1);
E_full = out.Xe.Data(:, 2);

% Companion signals on the full Xe grid (exact logged values at matching times)
h_full = interp1(out.h.Time, out.h.Data, t_full, 'linear', 'extrap');
y_full = interp1(out.y.Time, out.y.Data, t_full, 'linear', 'extrap');
k_full = interp1(out.k.Time, out.k.Data, t_full, 'previous', 'extrap');

% Simulink.SimulationOutput does not support isfield(); access logs directly.
try
    phi_full = interp1(out.bodyangle.Time, out.bodyangle.Data(:, 1), ...
        t_full, 'linear', 'extrap');
catch
    warning('export_mission:MissingBodyAngle', ...
        'out.bodyangle missing; writing phi=0');
    phi_full = zeros(size(t_full));
end

% Downsample to keep the JSON small (~5 Hz), but keep extrema of y/phi
% so scrubber peaks match the MATLAB mission results.
dt_target = 0.2;
keep = false(size(t_full));
last = -inf;
for i = 1:numel(t_full)
    if t_full(i) - last >= dt_target - 1e-9
        keep(i) = true;
        last = t_full(i);
    end
end
keep(1) = true;
keep(end) = true;

[~, i_ymin] = min(y_full);
[~, i_ymax] = max(y_full);
[~, i_phimin] = min(phi_full);
[~, i_phimax] = max(phi_full);
keep([i_ymin, i_ymax, i_phimin, i_phimax]) = true;

% Also keep per-segment |y| peaks (matches Q2(c) turn-1 / turn-2 metrics)
for seg = unique(k_full(:))'
    idx = find(k_full == seg);
    if isempty(idx), continue; end
    [~, j] = max(abs(y_full(idx)));
    keep(idx(j)) = true;
end

t = t_full(keep);
N = N_full(keep);
E = E_full(keep);
h = h_full(keep);
y = y_full(keep);
k = k_full(keep);
phi = phi_full(keep);

% Cumulative horizontal distance
dist = zeros(size(t));
for i = 2:numel(t)
    dist(i) = dist(i - 1) + hypot(N(i) - N(i - 1), E(i) - E(i - 1));
end

% Absolute altitude if h is AGL-like relative; prefer out.h as used in Project_Q2
h_abs = h;
if exist('h0', 'var') && max(h) < 200 && h0 > 0
    % leave as recorded in out.h (Project_Q2 plots out.h as altitude)
end

waypoints = struct('n', num2cell(WP(:, 1)), 'e', num2cell(WP(:, 2)));
% jsonencode wants array of structs with scalar fields
wp = struct('n', {}, 'e', {});
for i = 1:size(WP, 1)
    wp(i).n = WP(i, 1);
    wp(i).e = WP(i, 2);
end

samples = struct('t', {}, 'n', {}, 'e', {}, 'h', {}, 'y', {}, 'phi', {}, 'k', {}, 'dist', {});
for i = 1:numel(t)
    samples(i).t = t(i);
    samples(i).n = N(i);
    samples(i).e = E(i);
    samples(i).h = h_abs(i);
    samples(i).y = y(i);
    samples(i).phi = phi(i);
    samples(i).k = k(i);
    samples(i).dist = dist(i);
end

payload = struct();
payload.waypoints = wp;
payload.samples = samples;
payload.meta = struct( ...
    'source', 'Project_Q2 Q2(c) drone_6dof_Q2', ...
    'exported', datestr(now, 31), ...
    'dt_s', dt_target);

json = jsonencode(payload);

out_dir = fullfile(pwd, 'showcase', 'public', 'data');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end
out_file = fullfile(out_dir, 'mission.json');
fid = fopen(out_file, 'w');
assert(fid > 0, 'Could not open %s for writing', out_file);
fwrite(fid, json, 'char');
fclose(fid);

fprintf('Wrote %d samples to %s\n', numel(samples), out_file);
fprintf('y end=%.4f m | max|y|=%.4f m | phi peak=%.2f deg | h end=%.4f m | t end=%.2f s\n', ...
    y(end), max(abs(y)), rad2deg(max(abs(phi))), h_abs(end), t(end));
fprintf('Open the showcase app and hard-refresh to load real mission data.\n');
