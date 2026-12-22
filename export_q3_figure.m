%% export_q3_figure.m
% Run Q3(a) dutch-roll with/without yaw damper and export the gallery PNG.
% Usage:
%   matlab -batch "run('export_q3_figure.m')"

proj = fileparts(mfilename('fullpath'));
cd(proj);

set(0, 'DefaultFigureVisible', 'off');
warning('off', 'all');

fprintf('=== Q3 dutch-roll export for showcase ===\n');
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

Kr = 0;
omega_w = 0.3;
Kp = 0;
tau = 2;
Ta = vehicle.controls.da_T;
Tr = vehicle.controls.dr_T;
J = deg2rad(0.4);
tp = 0.2;
Ts_fd = 0.01;
beta0 = deg2rad(2);
yd_off = 1;
Ka = zeros(1, 5);
reconfig_enable = 0;
rfault.type = 0;
rfault.t0 = 10;
rfault.A = 0;
rfault.w = 0;
rfault.value = 0;

fprintf('Sim 1/2: uncontrolled dutch roll...\n');
out = sim('b777_6dof.slx', 'StopTime', '30');
t = out.beta.Time;
beta = rad2deg(out.beta.Data);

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

beta0 = deg2rad(2);
yd_off = 0;
fprintf('Sim 2/2: yaw-damper dutch roll...\n');
out_yd = sim('b777_6dof.slx', 'StopTime', '30');
t_yd = out_yd.beta.Time;
beta_yd = rad2deg(out_yd.beta.Data);

fig_dir = fullfile(proj, 'showcase', 'public', 'figures');
if ~exist(fig_dir, 'dir')
    mkdir(fig_dir);
end

f = figure('Color', 'w', 'Position', [100 100 960 520]);
plot(t, beta, 'b', 'LineWidth', 1.5);
hold on;
plot(t_yd, beta_yd, 'r', 'LineWidth', 1.5);
xlabel('Time (s)');
ylabel('\beta (deg)');
title('Dutch Roll With and Without Yaw Damper');
legend('Without yaw damper', 'With yaw damper', 'Location', 'best');
grid on;
exportgraphics(f, fullfile(fig_dir, 'b777-lateral.png'), 'Resolution', 180);
close(f);

save('q3_out.mat', 't', 'beta', 't_yd', 'beta_yd', 'Kr');
fprintf('Wrote b777-lateral.png and q3_out.mat in %.1f s\n', toc);
