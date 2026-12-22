%% export_hunting.m
% Run Q3(b) rudder-hunting cases and write showcase/public/data/hunting.json
%
% Usage:
%   matlab -batch "run('export_hunting.m')"
%
% Requires: b777_data.mat, b777_6dof.slx (Control System Toolbox for lqr).

proj = fileparts(mfilename('fullpath'));
cd(proj);

set(0, 'DefaultFigureVisible', 'off');
warning('off', 'all');

fprintf('=== Q3(b) rudder-hunting export for showcase ===\n');
tic;

load('b777_data.mat');

rho = ACData.rho;
S = vehicle.S_m2;
b = vehicle.b_m;
m = vehicle.mass_kg;
g = ACData.g;

Ixx = vehicle.Ix_kgm2;
Izz = vehicle.Iz_kgm2;
Ixz = vehicle.Ixz_kgm2;

V = ACData.Ue;
alpha_e = ACData.alphae;
theta_e = ACData.theta_e;

Ue = V * cos(alpha_e);
We = V * sin(alpha_e);
Qe = 0.5 * rho * V^2;
aero = vehicle.lat;

Yv = Qe * S / V * aero.CYb;
Lv = Qe * S * b / V * aero.Clb;
Nv = Qe * S * b / V * aero.Cnb;
Yp = Qe * S * b / (2 * V) * aero.CYp;
Lp = Qe * S * b^2 / (2 * V) * aero.Clp;
Np = Qe * S * b^2 / (2 * V) * aero.Cnp;
Yr = Qe * S * b / (2 * V) * aero.CYr;
Lr = Qe * S * b^2 / (2 * V) * aero.Clr;
Nr = Qe * S * b^2 / (2 * V) * aero.Cnr;
Ydelta_a = Qe * S * aero.CYda;
Ldelta_a = Qe * S * b * aero.Clda;
Ndelta_a = Qe * S * b * aero.Cnda;
Ydelta_r = Qe * S * aero.CYdr;
Ldelta_r = Qe * S * b * aero.Cldr;
Ndelta_r = Qe * S * b * aero.Cndr;

Ixxprime = Izz / (Ixx * Izz - Ixz^2);
Izzprime = Ixx / (Ixx * Izz - Ixz^2);
Ixzprime = Ixz / (Ixx * Izz - Ixz^2);

Alat = [
    Yv / m, Yp / m + We, Yr / m - Ue, g * cos(theta_e);
    Ixxprime * Lv + Ixzprime * Nv, Ixxprime * Lp + Ixzprime * Np, Ixxprime * Lr + Ixzprime * Nr, 0;
    Izzprime * Nv + Ixzprime * Lv, Izzprime * Np + Ixzprime * Lp, Izzprime * Nr + Ixzprime * Lr, 0;
    0, 1, tan(theta_e), 0
];

Blat = [
    Ydelta_a / m, Ydelta_r / m;
    Ixxprime * Ldelta_a + Ixzprime * Ndelta_a, Ixxprime * Ldelta_r + Ixzprime * Ndelta_r;
    Izzprime * Ndelta_a + Ixzprime * Ldelta_a, Izzprime * Ndelta_r + Ixzprime * Ldelta_r;
    0, 0
];

lambda = eig(Alat);
lambda_DR = lambda(imag(lambda) > 0);
wd_DR = imag(lambda_DR(1));

Ta = vehicle.controls.da_T;
Tr = vehicle.controls.dr_T;
omega_w = 0.3;
J = deg2rad(0.4);
tp = 0.2;
Ts_fd = 0.01;
Ka = zeros(1, 5);
reconfig_enable = 0;
tau = 2;

Alat_aug = [Alat, Blat; zeros(2, 4), diag([-1 / Ta, -1 / Tr])];
Blat_aug = [zeros(4, 2); diag([1 / Ta, 1 / Tr])];
Ayd = [Alat_aug, zeros(6, 1); 0 0 omega_w 0 0 0 -omega_w];
Byd = [Blat_aug; zeros(1, 2)];
Cw = [0 0 1 0 0 0 -1];
Br = Byd(:, 2);
Qyd = Cw' * Cw;
Ryd = 1;
Kyd = lqr(Ayd, Br, Qyd, Ryd);
Kr = -Kyd * pinv(Cw);

fprintf('Dutch-roll wd = %.4f rad/s | yaw-damper Kr = %.4f s\n', wd_DR, Kr);

% Hunting fault (Q3b)
beta0 = 0;
rfault.type = 1;
rfault.t0 = 10;
rfault.A = deg2rad(2);
rfault.w = wd_DR;
rfault.value = 0;

%% Case 1 — without yaw damper
yd_off = 1;
Kp = 0;
fprintf('Sim 1/3: hunting, no yaw damper...\n');
out1 = sim('b777_6dof.slx', 'StopTime', '90');

%% Case 2 — with yaw damper
yd_off = 0;
Kp = 0;
fprintf('Sim 2/3: hunting, yaw damper...\n');
out2 = sim('b777_6dof.slx', 'StopTime', '90');

%% Case 3 — yaw damper + pilot
yd_off = 0;
Kp = 1;
tau = 2;
fprintf('Sim 3/3: hunting, yaw damper + pilot...\n');
out3 = sim('b777_6dof.slx', 'StopTime', '90');

dt_target = 0.25;

[t1, b1, n1] = hunting_downsample_case(out1, dt_target);
[t2, b2, n2] = hunting_downsample_case(out2, dt_target);
[t3, b3, n3] = hunting_downsample_case(out3, dt_target);

% Cell of structs (not a struct array) so optional tau_s is omitted cleanly in JSON.
case1 = struct( ...
    'id', 'no_yd', ...
    'label', 'Without yaw damper', ...
    'yd', false, ...
    'pilot', false, ...
    't', t1, ...
    'beta_deg', b1, ...
    'ny', n1);

case2 = struct( ...
    'id', 'yd', ...
    'label', 'With yaw damper', ...
    'yd', true, ...
    'pilot', false, ...
    't', t2, ...
    'beta_deg', b2, ...
    'ny', n2);

case3 = struct( ...
    'id', 'yd_pilot', ...
    'label', 'With yaw damper and pilot', ...
    'yd', true, ...
    'pilot', true, ...
    'tau_s', 2, ...
    't', t3, ...
    'beta_deg', b3, ...
    'ny', n3);

payload = struct();
payload.meta = struct( ...
    'source', 'Project_Q3.m Q3(b) / b777_6dof', ...
    'exported', datestr(now, 31), ...
    'plant', 'b777_6dof', ...
    'fault', struct('type', 'hunting', 't0_s', 10, 'A_deg', 2, 'note', 'w = dutch-roll freq'), ...
    'motivation', 'KC-135R 2013 rudder-hunting / SYD mishap class');
payload.cases = {case1, case2, case3};

json = jsonencode(payload);

out_dir = fullfile(proj, 'showcase', 'public', 'data');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end
out_file = fullfile(out_dir, 'hunting.json');
fid = fopen(out_file, 'w');
assert(fid > 0, 'Could not open %s for writing', out_file);
fwrite(fid, json, 'char');
fclose(fid);

fprintf('Wrote hunting.json (%d / %d / %d samples) in %.1f s\n', ...
    numel(t1), numel(t2), numel(t3), toc);
fprintf('Peaks |beta| deg: %.3f / %.3f / %.3f\n', max(abs(b1)), max(abs(b2)), max(abs(b3)));
fprintf('Peaks |ny| g:     %.4f / %.4f / %.4f\n', max(abs(n1)), max(abs(n2)), max(abs(n3)));
fprintf('Open the showcase and hard-refresh to load hunting data.\n');

function [t_ds, beta_ds, ny_ds] = hunting_downsample_case(out, dt_target)
t_full = out.beta.Time(:);
beta_full = rad2deg(out.beta.Data(:));
ny_full = interp1(out.ny.Time(:), out.ny.Data(:), t_full, 'linear', 'extrap');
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
[~, i_bmax] = max(abs(beta_full));
[~, i_nmax] = max(abs(ny_full));
keep([i_bmax, i_nmax]) = true;
t_ds = t_full(keep);
beta_ds = beta_full(keep);
ny_ds = ny_full(keep);
end
