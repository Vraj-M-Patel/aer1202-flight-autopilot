%% export_q3_ftc.m
% Run Q3(d) aileron-only FTC under a hunting rudder fault and export the
% gallery PNG (beta / n_y / fault with limit guides).
%
% Usage:
%   matlab -batch "run('export_q3_ftc.m')"
%
% Requires: b777_data.mat, b777_6dof.slx (Control System Toolbox for lqr).
% Self-contained: rebuilds yaw-damper Kr and aileron-only LQR Ka; no prior
% workspace from Project_Q3.m is needed.

proj = fileparts(mfilename('fullpath'));
cd(proj);

set(0, 'DefaultFigureVisible', 'off');
warning('off', 'all');

fprintf('=== Q3(d) FTC hunting+reconfig export for showcase ===\n');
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

% Aileron-only LQR (Project_Q3 Q3(d), Bryson weights)
Aa = [Alat, Blat(:, 1); zeros(1, 4), -1 / Ta];
Ba = [zeros(4, 1); 1 / Ta];
xmax = [V * deg2rad(0.5), deg2rad(5), deg2rad(0.25), deg2rad(10), deg2rad(10)];
Qa = diag(1 ./ xmax.^2);
Ra = 1 / deg2rad(10)^2;
Ka = lqr(Aa, Ba, Qa, Ra);

fprintf('Dutch-roll wd = %.4f rad/s | yaw-damper Kr = %.4f s\n', wd_DR, Kr);
fprintf('Aileron-only LQR Ka = [%.4f %.4f %.4f %.4f %.4f]\n', Ka);

% Hunting fault with reconfiguration (Q3d)
reconfig_enable = 1;
beta0 = 0;
yd_off = 0;
Kp = 1;
tau = 2;
rfault.type = 1;
rfault.t0 = 10;
rfault.A = deg2rad(2);
rfault.w = wd_DR;
rfault.value = 0;

fprintf('Sim: hunting + aileron-only reconfiguration...\n');
out_ftc = sim('b777_6dof.slx', 'StopTime', '90');

beta_ftc = rad2deg(out_ftc.beta.Data);
ny_ftc = out_ftc.ny.Data;

idx = find(out_ftc.fault.Data == 1, 1);
if isempty(idx)
    error('export_q3_ftc:NoDeclare', ...
        'Hunting fault was not declared within StopTime 90.');
end
delay_ftc = out_ftc.fault.Time(idx) - rfault.t0;

fprintf('Peak sideslip = %.4f deg\n', max(abs(beta_ftc)));
fprintf('Peak lateral acceleration = %.4f g\n', max(abs(ny_ftc)));
fprintf('Detection delay = %.4f s\n', delay_ftc);

fig_dir = fullfile(proj, 'showcase', 'public', 'figures');
if ~exist(fig_dir, 'dir')
    mkdir(fig_dir);
end

f = figure('Color', 'w', 'Position', [100 100 960 720]);

subplot(3, 1, 1);
plot(out_ftc.beta.Time, beta_ftc, 'LineWidth', 1.5);
hold on;
yline(5, 'r--');
yline(-5, 'r--');
ylabel('\beta (deg)');
grid on;

subplot(3, 1, 2);
plot(out_ftc.ny.Time, ny_ftc, 'LineWidth', 1.5);
hold on;
yline(0.2, 'r--');
yline(-0.2, 'r--');
ylabel('n_y (g)');
grid on;

subplot(3, 1, 3);
stairs(out_ftc.fault.Time, out_ftc.fault.Data, 'LineWidth', 1.5);
ylabel('Fault');
xlabel('Time (s)');
ylim([-0.1 1.1]);
grid on;

sgtitle('Hunting Fault with Reconfiguration');

png_path = fullfile(fig_dir, 'b777-ftc.png');
exportgraphics(f, png_path, 'Resolution', 180);
close(f);

assert(exist(png_path, 'file') == 2, 'PNG was not written: %s', png_path);
fprintf('Wrote b777-ftc.png in %.1f s\n', toc);
