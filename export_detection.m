%% export_detection.m
% Run Q3(c) hunting-fault detection and write showcase/public/data/detection.json
%
% Usage:
%   matlab -batch "run('export_detection.m')"
% Requires b777_data.mat, b777_6dof.slx; computes wd_DR like Project_Q3 / export_hunting.

proj = fileparts(mfilename('fullpath'));
cd(proj);

set(0, 'DefaultFigureVisible', 'off');
warning('off', 'all');

fprintf('=== Q3(c) fault-detection export for showcase ===\n');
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

fprintf('Dutch-roll wd = %.4f rad/s | yaw-damper Kr = %.4f s | J = %.4f deg\n', ...
    wd_DR, Kr, rad2deg(J));

% Monitor only (Q3c). Reconfiguration stays off.
rfault.t0 = 10;
rfault.value = 0;

%% Fault-free run — false-alarm check
beta0 = deg2rad(2);
rfault.type = 0;
rfault.A = 0;
rfault.w = 0;
yd_off = 0;
Kp = 0;
tau = 2;

fprintf('Sim 1/2: fault-free residual...\n');
out_ff = sim('b777_6dof.slx', 'StopTime', '90');
false_alarm = any(out_ff.fault.Data(:) ~= 0);

%% Hunting fault detection
beta0 = 0;
yd_off = 0;
Kp = 0;
rfault.type = 1;
rfault.t0 = 10;
rfault.A = deg2rad(2);
rfault.w = wd_DR;

fprintf('Sim 2/2: hunting detection...\n');
out_hunt = sim('b777_6dof.slx', 'StopTime', '90');

idx = find(out_hunt.fault.Data(:) == 1, 1, 'first');
if isempty(idx)
    error('export_detection:NoDeclare', ...
        'Hunting fault was not declared within StopTime 90.');
end

t0 = rfault.t0;
t_detect = out_hunt.fault.Time(idx);
detection_delay = t_detect - t0;

% Dense enough that the 9–15 s detection window matches Figure 46 texture
dt_target = 0.02;
[t_ds, res_ds, flag_ds] = detection_downsample(out_hunt, dt_target);

assert(numel(t_ds) > 0, 'Empty detection series');
assert(numel(t_ds) == numel(res_ds) && numel(t_ds) == numel(flag_ds), ...
    't, residual_deg, and fault_flag must be the same length');

payload = struct();
payload.meta = struct( ...
    'source', 'Project_Q3.m Q3(c) / b777_6dof', ...
    'exported', datestr(now, 31), ...
    'plant', 'b777_6dof', ...
    'threshold_deg', rad2deg(J), ...
    't0_s', t0, ...
    't_detect_s', t_detect, ...
    'detection_delay_s', detection_delay, ...
    'false_alarm_fault_free', logical(false_alarm), ...
    'motivation', 'KC-135R mishap class — residual monitor on B777 plant');
payload.t = t_ds;
payload.residual_deg = res_ds;
payload.fault_flag = flag_ds;

json = jsonencode(payload);

out_dir = fullfile(proj, 'showcase', 'public', 'data');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end
out_file = fullfile(out_dir, 'detection.json');
fid = fopen(out_file, 'w');
assert(fid > 0, 'Could not open %s for writing', out_file);
fwrite(fid, json, 'char');
fclose(fid);

fprintf('Wrote detection.json (%d samples) in %.1f s\n', numel(t_ds), toc);
fprintf('t0 = %.4f s | t_detect = %.4f s | delay = %.4f s\n', ...
    t0, t_detect, detection_delay);
fprintf('Fault-free false alarm = %d\n', false_alarm);
fprintf('Peak |residual| = %.4f deg\n', max(abs(res_ds)));
fprintf('Open the showcase and hard-refresh to load detection data.\n');

function [t_ds, res_ds, flag_ds] = detection_downsample(out, dt_target)
% Residual (deg) and fault flag on one grid, then keep ~dt_target spacing.
t_res = out.residual.Time(:);
res_full = rad2deg(out.residual.Data(:));
t_fault = out.fault.Time(:);
flag_full = double(out.fault.Data(:));

flag_on_res = interp1(t_fault, flag_full, t_res, 'previous', 0);
flag_on_res(isnan(flag_on_res)) = 0;
flag_on_res = double(flag_on_res >= 0.5);

keep = false(size(t_res));
last = -inf;
for i = 1:numel(t_res)
    if t_res(i) - last >= dt_target - 1e-9
        keep(i) = true;
        last = t_res(i);
    end
end
keep(1) = true;
keep(end) = true;

idx_det = find(flag_on_res >= 0.5, 1, 'first');
if ~isempty(idx_det)
    keep(idx_det) = true;
end

t_ds = t_res(keep);
res_ds = res_full(keep);
flag_ds = flag_on_res(keep);
end
