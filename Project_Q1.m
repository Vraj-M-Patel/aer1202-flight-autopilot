load('drone_data.mat');

% 1. Load necessary variables
Ue = ACData.Ue;
h0 = ACData.h0;
alphae = ACData.alphae;
thetae = ACData.theta_e;
dee = ACData.dee;
dTe = ACData.dpe;
rho = ACData.rho;
g = ACData.g;
m = vehicle.mass_kg;
S = vehicle.S_m2; %wing area
b = vehicle.b_m; %wing span
c = vehicle.cbar_m;


% 2. Equilibrium Body-Axis Velocities

ube = Ue*cos(alphae);
wbe = Ue*sin(alphae);

xlon_e = [ube; wbe; 0; thetae];
xlat_e = zeros(5,1);

delta_lon_e = [dee; dTe];
delta_lat_e = [0; 0];

disp(xlon_e);
disp(delta_lon_e);

xlon0 = zeros(4,1);
xlat0 = zeros(5,1);


% 3. Longitudinal linear model (sea level)

d = load("A3_data.mat");

Alon = d.long.A;
Blon = d.long.B;
Clon = eye(4);
Dlon = zeros(4,2);

sys_lon = ss(Alon, Blon, Clon, Dlon);

disp('Alon =');
disp(Alon);

disp('Blon =');
disp(Blon);


% 4. Longitudinal actuator augmentation

Te = 0.05;
TT = 0.1;

% Augmented state: [u w q theta de dT]'
% Input: [ue uT]'

Alon_aug = [Alon, Blon;
    zeros(2,4), diag([-1/Te, -1/TT])];

Blon_aug = [zeros(4,2);
    diag([1/Te, 1/TT])];

Clon_aug = eye(6);
Dlon_aug = zeros(6,2);

sys_lon_aug = ss(Alon_aug, Blon_aug, ...
    Clon_aug, Dlon_aug);

disp('Alon_aug =');
disp(Alon_aug);

disp('Blon_aug =');
disp(Blon_aug);


% 5. Lateral-directional linear model (sea level)

rho_SL = 1.225;
g_SL = 9.81;

% Sea-level trim conditions
trim_SL = drone_trim(vehicle, Ue, 0, 0, ACData.lat0);

alphae_SL = trim_SL.alpha;
thetae_SL = alphae_SL;

% Equilibrium body-axis velocities at sea level
ube_SL = Ue*cos(alphae_SL);
wbe_SL = Ue*sin(alphae_SL);

% Moments of inertia
Ixx = vehicle.Ix_kgm2;
Izz = vehicle.Iz_kgm2;
Ixz = vehicle.Ixz_kgm2;

% Lateral aerodynamic coefficients
lat = vehicle.lat;

% Equilibrium dynamic pressure
Qe = 0.5*rho_SL*Ue^2;

% Sideslip derivatives
Yv = Qe*S/Ue * lat.CYb;
Lv = Qe*S*b/Ue * lat.Clb;
Nv = Qe*S*b/Ue * lat.Cnb;

% Roll-rate derivatives
Yp = Qe*S*b/(2*Ue) * lat.CYp;
Lp = Qe*S*b^2/(2*Ue) * lat.Clp;
Np = Qe*S*b^2/(2*Ue) * lat.Cnp;

% Yaw-rate derivatives
Yr = Qe*S*b/(2*Ue) * lat.CYr;
Lr = Qe*S*b^2/(2*Ue) * lat.Clr;
Nr = Qe*S*b^2/(2*Ue) * lat.Cnr;

% Aileron control derivatives
Ydelta_a = Qe*S * lat.CYda;
Ldelta_a = Qe*S*b * lat.Clda;
Ndelta_a = Qe*S*b * lat.Cnda;

% Rudder control derivatives
Ydelta_r = Qe*S * lat.CYdr;
Ldelta_r = Qe*S*b * lat.Cldr;
Ndelta_r = Qe*S*b * lat.Cndr;

% Modified moments of inertia
Ixxprime = Izz/(Ixx*Izz - Ixz^2);
Izzprime = Ixx/(Ixx*Izz - Ixz^2);
Ixzprime = Ixz/(Ixx*Izz - Ixz^2);

% Lateral state matrix
% States: [v p r phi psi]'

Alat = [
    Yv/m, Yp/m + wbe_SL, Yr/m - ube_SL, g_SL*cos(thetae_SL), 0;

    Ixxprime*Lv + Ixzprime*Nv, ...
    Ixxprime*Lp + Ixzprime*Np, ...
    Ixxprime*Lr + Ixzprime*Nr, 0, 0;

    Izzprime*Nv + Ixzprime*Lv, ...
    Izzprime*Np + Ixzprime*Lp, ...
    Izzprime*Nr + Ixzprime*Lr, 0, 0;

    0, 1, tan(thetae_SL), 0, 0;

    0, 0, 1/cos(thetae_SL), 0, 0
    ];

% Lateral input matrix
% Inputs: [delta_a delta_r]'

Blat = [
    Ydelta_a/m, Ydelta_r/m;

    Ixxprime*Ldelta_a + Ixzprime*Ndelta_a, ...
    Ixxprime*Ldelta_r + Ixzprime*Ndelta_r;

    Izzprime*Ndelta_a + Ixzprime*Ldelta_a, ...
    Izzprime*Ndelta_r + Ixzprime*Ldelta_r;

    0, 0;

    0, 0
    ];

Clat = eye(5);
Dlat = zeros(5,2);

sys_lat = ss(Alat, Blat, Clat, Dlat);

disp('Alat =');
disp(Alat);

disp('Blat =');
disp(Blat);

% 6. Lateral actuator augmentation

Ta = 0.05;
Tr = 0.05;

% Augmented state: [v p r phi psi da dr]'
% Input: [ua ur]'

Alat_aug = [Alat, Blat;
    zeros(2,5), diag([-1/Ta, -1/Tr])];

Blat_aug = [zeros(5,2);
    diag([1/Ta, 1/Tr])];

Clat_aug = eye(7);
Dlat_aug = zeros(7,2);

sys_lat_aug = ss(Alat_aug, Blat_aug, ...
    Clat_aug, Dlat_aug);

disp('Alat_aug =');
disp(Alat_aug);

disp('Blat_aug =');
disp(Blat_aug);


% 7. Augmented initial conditions

xlon_aug0 = zeros(6,1);
xlat_aug0 = zeros(7,1);

% Verify open-loop eigenvalues

disp('Longitudinal eigenvalues:');
disp(eig(Alon_aug));

disp('Lateral eigenvalues:');
disp(eig(Alat_aug));


% 8. Nonlinear trim simulation

run("drone_config.m");
Tsim = 60;

elevator_doublet = [0 0; 60 0];
aileron_doublet = [0 0; 60 0];

out = sim("drone_6dof", "StopTime", "60");

V = out.TAS.Data;
alpha = out.alpha.Data;
h = out.h.Data;

% DRIFT - Final minus initial values
drift_V = V(end) - V(1);
drift_alpha = rad2deg(alpha(end) - alpha(1));
drift_h = h(end) - h(1);

fprintf('Airspeed V drift: %.6f m/s\n', drift_V);
fprintf('Angle of attack alpha drift: %.6f deg\n', drift_alpha);
fprintf('Altitude h drift: %.6f m\n', drift_h);


% 9. Elevator and Aileron doublet - Linear model

t = (0:0.01:60)';

% Elevator doublet
ue = zeros(size(t));
ue(t >= 1 & t < 2) = deg2rad(1);
ue(t >= 2 & t < 3) = deg2rad(-1);

% No throttle perturbation
uT = zeros(size(t));

% Input vector
Ulon = [ue, uT];


% 10. Linear longitudinal response

[y_lon, t_lon] = lsim(sys_lon_aug, Ulon, t, ...
    zeros(6,1), 'zoh');

u_lin = y_lon(:,1); %forwards vel pert
q_lin = y_lon(:,3); %pitch rate
theta_lin = y_lon(:,4); %pitch angle


% 11. Elevator doublet - Nonlinear model

elevator_doublet = [0  0;
    1  deg2rad(1);
    2  deg2rad(-1);
    3  0];

out_lon = sim("drone_6dof", "StopTime", "60");

u_nl = squeeze(out_lon.Vbody.Data(1,1,:)) - ube;
q_nl = out_lon.pqr.Data(:,2);
theta_nl = out_lon.bodyangle.Data(:,2) - thetae;


% 12. Linear vs nonlinear elevator doublet response

figure;

ax1 = subplot(3,1,1);
plot(t_lon, u_lin, 'b', ...
    out_lon.Vbody.Time, u_nl, 'r--', ...
    'LineWidth', 1.5);
ylabel('u (m/s)');
legend('Linear','Nonlinear','Location','northeast');
grid on;

ax2 = subplot(3,1,2);
plot(t_lon, rad2deg(q_lin), 'b', ...
    out_lon.pqr.Time, rad2deg(q_nl), 'r--', ...
    'LineWidth', 1.5);
ylabel('q (deg/s)');
legend('Linear','Nonlinear','Location','northeast');
grid on;

ax3 = subplot(3,1,3);
plot(t_lon, rad2deg(theta_lin), 'b', ...
    out_lon.bodyangle.Time, rad2deg(theta_nl), 'r--', ...
    'LineWidth', 1.5);
ylabel('\theta (deg)');
xlabel('Time (s)');
legend('Linear','Nonlinear','Location','northeast');
grid on;

linkaxes([ax1 ax2 ax3], 'x');

set([ax1 ax2 ax3], ...
    'XLim', [0 60], ...
    'XTick', 0:10:60, ...
    'FontSize', 12);

sgtitle('Elevator Doublet: Linear vs Nonlinear Response');


% 13. Aileron doublet - Linear model

ua = zeros(size(t));

ua(t >= 1 & t < 2) = deg2rad(2);
ua(t >= 2 & t < 3) = deg2rad(-2);

% No rudder perturbation
ur = zeros(size(t));

% Input vector
Ulat = [ua, ur];


% 14. Linear lateral response

[y_lat, t_lat] = lsim(sys_lat_aug, Ulat, t, ...
    zeros(7,1), 'zoh');

v_lin = y_lat(:,1);
p_lin = y_lat(:,2);
phi_lin = y_lat(:,4);

beta_lin = v_lin/Ue; %for small perturbation sin(x) = x


% 15. Aileron doublet - Nonlinear model

% Disable elevator perturbation
elevator_doublet = [0 0;
    60 0];

% Apply aileron doublet
aileron_doublet = [0  0;
    1  deg2rad(2);
    2  deg2rad(-2);
    3  0];

out_lat = sim("drone_6dof", "StopTime", "60");

p_nl = out_lat.pqr.Data(:,1);
phi_nl = out_lat.bodyangle.Data(:,1);
beta_nl = squeeze(out_lat.beta.Data);


% 16. Linear vs nonlinear aileron doublet response

fig_lat = figure;

ax1 = subplot(3,1,1);
plot(t_lat, rad2deg(p_lin), 'b', ...
    out_lat.pqr.Time, rad2deg(p_nl), 'r--', ...
    'LineWidth', 1.5);
ylabel('p (deg/s)');
legend('Linear','Nonlinear','Location','northeast');
grid on;

ax2 = subplot(3,1,2);
plot(t_lat, rad2deg(phi_lin), 'b', ...
    out_lat.bodyangle.Time, rad2deg(phi_nl), 'r--', ...
    'LineWidth', 1.5);
ylabel('\phi (deg)');
legend('Linear','Nonlinear','Location','northeast');
grid on;

ax3 = subplot(3,1,3);
plot(t_lat, rad2deg(beta_lin), 'b', ...
    out_lat.beta.Time, rad2deg(beta_nl), 'r--', ...
    'LineWidth', 1.5);
ylabel('\beta (deg)');
xlabel('Time (s)');
legend('Linear','Nonlinear','Location','northeast');
grid on;

linkaxes([ax1 ax2 ax3], 'x');

set([ax1 ax2 ax3], ...
    'XLim', [0 60], ...
    'XTick', 0:10:60, ...
    'FontSize', 12);

sgtitle('Aileron Doublet: Linear vs Nonlinear Response');


% 17. Zoomed-in aileron doublet response (optional)

fig_zoom = copyobj(fig_lat, groot);

figure(fig_zoom);

ax_zoom = findall(fig_zoom, 'Type', 'axes');

linkaxes(ax_zoom, 'x');

set(ax_zoom, ...
    'XLim', [0 8], ...
    'XTick', 0:1:8);

sgtitle('Aileron Doublet: Linear vs Nonlinear Response (Zoomed)');




%% Q1(b)  LONGITUDINAL LQT

% 1. Longitudinal tracking model

% State: [u w q theta h de dT eu eh]'
% Input: [ue uT]'
% Reference: [ru rh]'
% Tracking output: [u h]'

Alon_LQT = [
    Alon, zeros(4,1), Blon, zeros(4,2);

    0, -1, 0, Ue, 0, 0, 0, 0, 0;

    zeros(2,5), diag([-1/Te, -1/TT]), zeros(2,2);

    -1, 0, 0, 0, 0, 0, 0, 0, 0;

    0, 0, 0, 0, -1, 0, 0, 0, 0
    ];

Blon_LQT = [
    zeros(5,2);
    diag([1/Te, 1/TT]);
    zeros(2,2)
    ];

Elon_LQT = [
    zeros(7,2);
    eye(2)
    ];

Hlon_LQT = [
    1, 0, 0, 0, 0, 0, 0, 0, 0;
    0, 0, 0, 0, 1, 0, 0, 0, 0
    ];

disp('Alon_LQT =');
disp(Alon_LQT);

disp('Blon_LQT =');
disp(Blon_LQT);

disp('Elon_LQT =');
disp(Elon_LQT);

disp('Hlon_LQT =');
disp(Hlon_LQT);


% 2. Longitudinal LQT controller design

% States: [u w q theta h de dT eu eh]'

Qlon = diag([1/0.5^2, 0, 0, 0, 1, 0, 0, 1, 0.1]);

umax_lon = [deg2rad(10), 0.1];

Rlon = diag(1./umax_lon.^2);

% Calculate optimal state-feedback gain
Klon = lqr(Alon_LQT, Blon_LQT, Qlon, Rlon);

% Closed-loop state matrix
Alon_CL = Alon_LQT - Blon_LQT*Klon;

% Closed-loop eigenvalues
eig_lon_CL = eig(Alon_CL);

disp('Qlon =');
disp(Qlon);

disp('Rlon =');
disp(Rlon);

disp('Klon =');
disp(Klon);

disp('Longitudinal closed-loop eigenvalues:');
disp(eig_lon_CL);

% Closed-loop state-space model
sys_lon_CL = ss(Alon_CL, Elon_LQT, eye(9), zeros(9,2));


% 3. Longitudinal LQT tracking simulation - 50 m descent

fprintf('\n--- 50 m Descent ---\n');

% Simulation time
t_descent = (0:0.01:100)';

% Descent parameters
vs = 1.2; % Descent speed (m/s)
dh = 50;  % Descent magnitude (m)

% Reference signals
ru_descent = zeros(size(t_descent));
rh_descent = max(-vs*t_descent, -dh);

% Reference vector
Rlon_descent = [ru_descent, rh_descent];

% Closed-loop response
[x_descent, t_descent] = lsim(sys_lon_CL, ...
    Rlon_descent, t_descent, zeros(9,1));

% Extract longitudinal states
u_descent = x_descent(:,1);
w_descent = x_descent(:,2);
q_descent = x_descent(:,3);
theta_descent = x_descent(:,4);
h_descent = x_descent(:,5);
de_descent = x_descent(:,6);
dT_descent = x_descent(:,7);
eu_descent = x_descent(:,8);
eh_descent = x_descent(:,9);

% Control commands: u = -Kx
u_lon_descent = -x_descent*Klon';

ue_descent = u_lon_descent(:,1);
uT_descent = u_lon_descent(:,2);

% Steady-state tracking errors
fprintf('Final altitude perturbation: %.4f m\n', ...
    h_descent(end));

fprintf('Final velocity perturbation: %.4f m/s\n', ...
    u_descent(end));

fprintf('Final altitude error: %.6f m\n', ...
    rh_descent(end)-h_descent(end));

fprintf('Final velocity error: %.6f m/s\n', ...
    ru_descent(end)-u_descent(end));


% 4. Longitudinal LQT descent tracking performance

% Altitude response
figure;
plot(t_descent, h_descent, 'b', ...
    t_descent, rh_descent, 'k--', 'LineWidth', 1.5);
xlabel('Time (s)');
ylabel('h (m)');
title('Longitudinal LQT: 50 m Descent');
legend('Response', 'Reference', 'Location', 'best');
grid on;

% Forward velocity response
figure;
plot(t_descent, u_descent, 'b', ...
    t_descent, ru_descent, 'k--', 'LineWidth', 1.5);
xlabel('Time (s)');
ylabel('u (m/s)');
title('Longitudinal LQT: Velocity Response During Descent');
legend('Response', 'Reference', 'Location', 'best');
grid on;


% 5. Longitudinal actuator limit verification - Descent

% Total actuator deflections
de_total_descent = trim_SL.delta_e + de_descent;
dT_total_descent = trim_SL.delta_T + dT_descent;

% Total actuator commands
ue_total_descent = trim_SL.delta_e + ue_descent;
uT_total_descent = trim_SL.delta_T + uT_descent;

% Elevator response
figure;
plot(t_descent, rad2deg(de_total_descent), 'b', ...
    t_descent, rad2deg(ue_total_descent), 'r--', ...
    'LineWidth', 1.5);
xlabel('Time (s)');
ylabel('\delta_e (deg)');
title('Longitudinal LQT: Elevator Response During Descent');
legend('Actual', 'Command', 'Location', 'best');
grid on;

% Throttle response
figure;
plot(t_descent, dT_total_descent, 'b', ...
    t_descent, uT_total_descent, 'r--', ...
    'LineWidth', 1.5);
xlabel('Time (s)');
ylabel('\delta_T');
title('Longitudinal LQT: Throttle Response During Descent');
legend('Actual', 'Command', 'Location', 'best');
grid on;

% Elevator limits
fprintf('Minimum elevator deflection: %.4f deg\n', ...
    min(rad2deg(de_total_descent)));

fprintf('Maximum elevator deflection: %.4f deg\n', ...
    max(rad2deg(de_total_descent)));

% Throttle limits
fprintf('Minimum throttle: %.4f\n', ...
    min(dT_total_descent));

fprintf('Maximum throttle: %.4f\n', ...
    max(dT_total_descent));

% Command limits
fprintf('Minimum elevator command: %.4f deg\n', ...
    min(rad2deg(ue_total_descent)));

fprintf('Maximum elevator command: %.4f deg\n', ...
    max(rad2deg(ue_total_descent)));

fprintf('Minimum throttle command: %.4f\n', ...
    min(uT_total_descent));

fprintf('Maximum throttle command: %.4f\n', ...
    max(uT_total_descent));


% 6. Longitudinal LQT tracking simulation - 1 m/s speed step

fprintf('\n--- 1 m/s Speed Step ---\n');

% Simulation time
t_speed = (0:0.01:100)';

% Reference signals
ru_speed = ones(size(t_speed));
rh_speed = zeros(size(t_speed));

% Reference vector
Rlon_speed = [ru_speed, rh_speed];

% Closed-loop response
[x_speed, t_speed] = lsim(sys_lon_CL, ...
    Rlon_speed, t_speed, zeros(9,1));

% Extract longitudinal states
u_speed = x_speed(:,1);
w_speed = x_speed(:,2);
q_speed = x_speed(:,3);
theta_speed = x_speed(:,4);
h_speed = x_speed(:,5);
de_speed = x_speed(:,6);
dT_speed = x_speed(:,7);
eu_speed = x_speed(:,8);
eh_speed = x_speed(:,9);

% Control commands: u = -Kx
u_lon_speed = -x_speed*Klon';

ue_speed = u_lon_speed(:,1);
uT_speed = u_lon_speed(:,2);

% Steady-state tracking errors
fprintf('Final velocity perturbation: %.4f m/s\n', ...
    u_speed(end));

fprintf('Final altitude perturbation: %.4f m\n', ...
    h_speed(end));

fprintf('Final velocity error: %.6f m/s\n', ...
    ru_speed(end)-u_speed(end));

fprintf('Final altitude error: %.6f m\n', ...
    rh_speed(end)-h_speed(end));


% 7. Longitudinal LQT speed tracking performance

% Forward velocity response
figure;
plot(t_speed, u_speed, 'b', ...
    t_speed, ru_speed, 'k--', 'LineWidth', 1.5);
xlabel('Time (s)');
ylabel('u (m/s)');
title('Longitudinal LQT: 1 m/s Speed Step');
legend('Response', 'Reference', 'Location', 'best');
grid on;

% Altitude response
figure;
plot(t_speed, h_speed, 'b', ...
    t_speed, rh_speed, 'k--', 'LineWidth', 1.5);
xlabel('Time (s)');
ylabel('h (m)');
title('Longitudinal LQT: Altitude Response During Speed Step');
legend('Response', 'Reference', 'Location', 'best');
grid on;

% Speed tracking performance
info_speed = stepinfo(u_speed, t_speed, 1);

fprintf('Speed settling time: %.4f s\n', ...
    info_speed.SettlingTime);

fprintf('Speed overshoot: %.4f %%\n', ...
    info_speed.Overshoot);


% 8. Longitudinal actuator limit verification - Speed step

% Total actuator deflections
de_total_speed = trim_SL.delta_e + de_speed;
dT_total_speed = trim_SL.delta_T + dT_speed;

% Total actuator commands
ue_total_speed = trim_SL.delta_e + ue_speed;
uT_total_speed = trim_SL.delta_T + uT_speed;

% Elevator response
figure;
plot(t_speed, rad2deg(de_total_speed), 'b', ...
    t_speed, rad2deg(ue_total_speed), 'r--', ...
    'LineWidth', 1.5);
xlabel('Time (s)');
ylabel('\delta_e (deg)');
title('Longitudinal LQT: Elevator Response During Speed Step');
legend('Actual', 'Command', 'Location', 'best');
grid on;

% Throttle response
figure;
plot(t_speed, dT_total_speed, 'b', ...
    t_speed, uT_total_speed, 'r--', ...
    'LineWidth', 1.5);
xlabel('Time (s)');
ylabel('\delta_T');
title('Longitudinal LQT: Throttle Response During Speed Step');
legend('Actual', 'Command', 'Location', 'best');
grid on;

% Elevator limits
fprintf('Minimum elevator deflection: %.4f deg\n', ...
    min(rad2deg(de_total_speed)));

fprintf('Maximum elevator deflection: %.4f deg\n', ...
    max(rad2deg(de_total_speed)));

% Throttle limits
fprintf('Minimum throttle: %.4f\n', ...
    min(dT_total_speed));

fprintf('Maximum throttle: %.4f\n', ...
    max(dT_total_speed));

% Command limits
fprintf('Minimum elevator command: %.4f deg\n', ...
    min(rad2deg(ue_total_speed)));

fprintf('Maximum elevator command: %.4f deg\n', ...
    max(rad2deg(ue_total_speed)));

fprintf('Minimum throttle command: %.4f\n', ...
    min(uT_total_speed));

fprintf('Maximum throttle command: %.4f\n', ...
    max(uT_total_speed));


%% Q1(b)  LATERAL LQT

% 9. Lateral tracking model

% State: [v p r phi psi da dr epsi]'
% Input: [ua ur]'
% Reference: rpsi
% Tracking output: psi

Alat_LQT = [
    Alat_aug, zeros(7,1);
    0, 0, 0, 0, -1, 0, 0, 0
    ];

Blat_LQT = [
    Blat_aug;
    zeros(1,2)
    ];

Elat_LQT = [
    zeros(7,1);
    1
    ];

Hlat_LQT = [
    0, 0, 0, 0, 1, 0, 0, 0
    ];

disp('Alat_LQT =');
disp(Alat_LQT);

disp('Blat_LQT =');
disp(Blat_LQT);

disp('Elat_LQT =');
disp(Elat_LQT);

disp('Hlat_LQT =');
disp(Hlat_LQT);


% 10. Lateral LQT controller design

% States: [v p r phi psi da dr epsi]'
% Inputs: [ua ur]'

% Nominal integrated heading error magnitude
epsimax = deg2rad(10); % rad*s

% State weighting matrix
Qlat = diag([
    0, ...
    0, ...
    0, ...
    0, ...
    0, ...
    0, ...
    0, ...
    1/epsimax^2
    ]);

% Input weighting matrix
umax_lat = [deg2rad(10), deg2rad(5)];

Rlat = diag(1./umax_lat.^2);

% Calculate optimal state-feedback gain
Klat = lqr(Alat_LQT, Blat_LQT, Qlat, Rlat);

% Closed-loop state matrix
Alat_CL = Alat_LQT - Blat_LQT*Klat;

% Closed-loop eigenvalues
eig_lat_CL = eig(Alat_CL);

% Display results
disp('Qlat =');
disp(Qlat);

disp('Rlat =');
disp(Rlat);

disp('Klat =');
disp(Klat);

disp('Lateral closed-loop eigenvalues:');
disp(eig_lat_CL);


% 11. Lateral LQT tracking simulation - 30 deg heading step

fprintf('\n--- 30 deg Heading Step ---\n');

% Closed-loop state-space model
sys_lat_CL = ss(Alat_CL, Elat_LQT, eye(8), zeros(8,1));

% Simulation time
t_lat = (0:0.01:60)';

% 30 deg heading step
rpsi = deg2rad(30)*ones(size(t_lat));

% Closed-loop response
[x_lat, t_lat] = lsim(sys_lat_CL, ...
    rpsi, t_lat, zeros(8,1));

% Extract lateral states
v = x_lat(:,1);
p = x_lat(:,2);
r = x_lat(:,3);
phi = x_lat(:,4);
psi = x_lat(:,5);
da = x_lat(:,6);
dr = x_lat(:,7);
epsi = x_lat(:,8);

% Sideslip angle (small perturbation approximation)
beta = v/Ue;

% Control commands: u = -Kx
u_lat = -x_lat*Klat';

ua = u_lat(:,1);
ur = u_lat(:,2);

% Steady-state tracking error
fprintf('Final heading: %.4f deg\n', ...
    rad2deg(psi(end)));

fprintf('Final heading error: %.6f deg\n', ...
    rad2deg(rpsi(end)-psi(end)));


% 12. Lateral LQT heading tracking response

figure;
plot(t_lat, rad2deg(psi), 'b', ...
    t_lat, rad2deg(rpsi), 'k--', 'LineWidth', 1.5);
xlabel('Time (s)');
ylabel('\psi (deg)');
title('Lateral LQT: Heading Tracking Response');
legend('Response', 'Reference', 'Location', 'best');
xlim([0 15]);
grid on;

% Heading tracking performance
info_lat = stepinfo(rad2deg(psi), t_lat, 30);

fprintf('Heading settling time: %.4f s\n', ...
    info_lat.SettlingTime);

fprintf('Heading overshoot: %.4f %%\n', ...
    info_lat.Overshoot);


% 13. Lateral actuator limit verification

% Aileron response
figure;
plot(t_lat, rad2deg(da), 'b', ...
    t_lat, rad2deg(ua), 'r--', 'LineWidth', 1.5);
hold on;
yline(20, 'k--', 'LineWidth', 1.5);
yline(-20, 'k--', 'LineWidth', 1.5, ...
    'HandleVisibility', 'off');
xlabel('Time (s)');
ylabel('\delta_a (deg)');
title('Lateral LQT: Aileron Response');
legend('Actual', 'Command', 'Limits', 'Location', 'best');
xlim([0 15]);
ylim([-22 22]);
grid on;

% Rudder response
figure;
plot(t_lat, rad2deg(dr), 'b', ...
    t_lat, rad2deg(ur), 'r--', 'LineWidth', 1.5);
hold on;
yline(25, 'k--', 'LineWidth', 1.5);
yline(-25, 'k--', 'LineWidth', 1.5, ...
    'HandleVisibility', 'off');
xlabel('Time (s)');
ylabel('\delta_r (deg)');
title('Lateral LQT: Rudder Response');
legend('Actual', 'Command', 'Limits', 'Location', 'best');
xlim([0 15]);
ylim([-27 27]);
grid on;

% Rudder deflection rate
dr_rate = (ur-dr)/Tr;

% Maximum actuator deflections
fprintf('Maximum aileron deflection: %.4f deg\n', ...
    max(abs(rad2deg(da))));

fprintf('Maximum rudder deflection: %.4f deg\n', ...
    max(abs(rad2deg(dr))));

% Maximum actuator commands
fprintf('Maximum aileron command: %.4f deg\n', ...
    max(abs(rad2deg(ua))));

fprintf('Maximum rudder command: %.4f deg\n', ...
    max(abs(rad2deg(ur))));

% Maximum rudder rate
fprintf('Maximum rudder rate: %.4f deg/s\n', ...
    max(abs(rad2deg(dr_rate))));

%% Q1(c) - Equilibrium Test Nonlinear closed-loop equilibrium test

ru_ref = 0;
rh_ref = [0 0; 60 0];
rpsi_ref = 0;

Tsim = 60;

out_CL = sim("drone_6dof_LQT","StopTime","60");

% Extract nonlinear responses

V_CL = out_CL.TAS.Data;
alpha_CL = out_CL.alpha.Data;
h_CL = out_CL.h.Data;

phi_CL = out_CL.bodyangle.Data(:,1);
psi_CL = out_CL.bodyangle.Data(:,3);
beta_CL = squeeze(out_CL.beta.Data);

% Calculate drift

fprintf('Velocity drift = %.6f m/s\n', V_CL(end)-V_CL(1));
fprintf('Alpha drift = %.6f deg\n', rad2deg(alpha_CL(end)-alpha_CL(1)));
fprintf('Altitude drift = %.6f m\n', h_CL(end)-h_CL(1));

fprintf('Roll drift = %.6f deg\n', rad2deg(phi_CL(end)-phi_CL(1)));
fprintf('Heading drift = %.6f deg\n', rad2deg(psi_CL(end)-psi_CL(1)));
fprintf('Sideslip drift = %.6f deg\n', rad2deg(beta_CL(end)-beta_CL(1)));

%% Q1(d) - Nonlinear altitude descent

Tsim = 100;

vs = 1.2;       % Descent rate (m/s)
dh = 50;        % Altitude change (m)


rh_ref = [0,       0;
    dh/vs, -dh;
    Tsim,  -dh];
ru_ref = 0;
rpsi_ref = 0;

out_descent = sim("drone_6dof_LQT","StopTime","100");

% Extract nonlinear descent response

t_descent_nl = out_descent.h.Time;

% Forward velocity perturbation
u_descent_nl = squeeze(out_descent.Vbody.Data(1,1,:)) - ube;

% Total altitude
h_descent_nl = out_descent.h.Data;

% Total airspeed
V_descent_nl = out_descent.TAS.Data;

% Linear total altitude and reference
h_descent_lin = ACData.h0 + h_descent;
rh_descent_total = ACData.h0 + rh_descent;

% Linear total airspeed (first-order approximation)
V_descent_lin = Ue + cos(alphae_SL)*u_descent ...
    + sin(alphae_SL)*w_descent;

% Figure 1 - Altitude during descent
figure();
plot(t_descent, rh_descent_total, 'k--', 'LineWidth', 1.5);
hold on;
plot(t_descent, h_descent_lin, 'b', 'LineWidth', 1.5);
plot(t_descent_nl, h_descent_nl, 'r--', 'LineWidth', 1.5);
grid on;

xlabel('Time (s)');
ylabel('Altitude (m)');
title('50 m Descent - Linear vs Nonlinear Response');
legend('Reference', 'Linear', 'Nonlinear', 'Location', 'best');


% Figure 2 - Airspeed V during descent
figure();
plot(t_descent, Ue*ones(size(t_descent)), 'k--', 'LineWidth', 1.5);
hold on;
plot(t_descent, V_descent_lin, 'b', 'LineWidth', 1.5);
plot(out_descent.TAS.Time, V_descent_nl, 'r--', 'LineWidth', 1.5);
grid on;

xlabel('Time (s)');
ylabel('Airspeed (m/s)');
title('Airspeed Response During Descent');
legend('Reference', 'Linear', 'Nonlinear', 'Location', 'best');


% Figure 3 - Heading and roll during descent

psi_descent_nl = out_descent.bodyangle.Data(:,3);
phi_descent_nl = out_descent.bodyangle.Data(:,1);

figure();

plot(out_descent.bodyangle.Time, rad2deg(psi_descent_nl), ...
    'b', 'LineWidth', 1.5);
hold on;

plot(out_descent.bodyangle.Time, rad2deg(phi_descent_nl), ...
    'r', 'LineWidth', 1.5);

yline(0, 'k--', 'LineWidth', 1.5);

grid on;
xlabel('Time (s)');
ylabel('Angle (deg)');
title('Heading and Roll Response During Descent');
legend('Heading', 'Roll', 'Heading reference', ...
    'Location', 'best');

% Extract nonlinear actuator commands
de_cmd_descent_nl = squeeze(out_descent.de_cmd.Data);
da_cmd_descent_nl = squeeze(out_descent.da_cmd.Data);
dr_cmd_descent_nl = squeeze(out_descent.dr_cmd.Data);
dt_cmd_descent_nl = squeeze(out_descent.dt_cmd.Data);

% Linear total actuator commands from Q1(b)
de_cmd_descent_lin = ue_total_descent;
dt_cmd_descent_lin = uT_total_descent;

% Figure 4 - actuators during descent, total deflections 
figure();

plot(t_descent, rad2deg(de_cmd_descent_lin), 'b--', ...
    'LineWidth', 1.5);
hold on;

plot(out_descent.de_cmd.Time, rad2deg(de_cmd_descent_nl), ...
    'b', 'LineWidth', 1.5);

plot(out_descent.da_cmd.Time, rad2deg(da_cmd_descent_nl), ...
    'r', 'LineWidth', 1.5);

plot(out_descent.dr_cmd.Time, rad2deg(dr_cmd_descent_nl), ...
    'g--', 'LineWidth', 1.5);
grid on;
xlabel('Time (s)');
ylabel('Control surface command (deg)');
title('Control Surface Commands During Descent');

legend('Elevator (Linear)', 'Elevator (Nonlinear)', ...
    'Aileron (Nonlinear)', 'Rudder (Nonlinear)', ...
    'Location', 'best');

% Figure 5 - total normalized throttle during descent
figure();

plot(t_descent, dt_cmd_descent_lin, 'b', ...
    'LineWidth', 1.5);
hold on;

plot(out_descent.dt_cmd.Time, dt_cmd_descent_nl, ...
    'r--', 'LineWidth', 1.5);

yline(1, 'k--', 'Upper limit');
yline(0, 'k--', 'Lower limit');

grid on;
xlabel('Time (s)');
ylabel('Normalized throttle command');
title('Throttle Command During Descent');
legend('Linear', 'Nonlinear', 'Location', 'best');
ylim([-0.05 1.05]);

%% Q1(d) - Nonlinear speed-step test

Tsim = 100;

% Reference commands
ru_ref = 1;
rh_ref = [0 0; Tsim 0];
rpsi_ref = 0;

% Nonlinear simulation
out_speed = sim("drone_6dof_LQT","StopTime","100");

% Nonlinear responses
t_speed_nl = out_speed.h.Time;

u_speed_nl = squeeze(out_speed.Vbody.Data(1,1,:)) - ube;
h_speed_nl = out_speed.h.Data;
V_speed_nl = out_speed.TAS.Data;

psi_speed_nl = out_speed.bodyangle.Data(:,3);
phi_speed_nl = out_speed.bodyangle.Data(:,1);

% Nonlinear total actuator commands
de_cmd_speed_nl = squeeze(out_speed.de_cmd.Data);
da_cmd_speed_nl = squeeze(out_speed.da_cmd.Data);
dr_cmd_speed_nl = squeeze(out_speed.dr_cmd.Data);
dt_cmd_speed_nl = squeeze(out_speed.dt_cmd.Data);

% Linear total altitude and reference
h_speed_lin = ACData.h0 + h_speed;
rh_speed_total = ACData.h0 + rh_speed;

% Linear total airspeed
V_speed_lin = Ue + cos(alphae_SL)*u_speed ...
    + sin(alphae_SL)*w_speed;

% Linear total actuator commands
de_cmd_speed_lin = ue_total_speed;
dt_cmd_speed_lin = uT_total_speed;

% Figure 1 - Altitude during speed step

figure();

plot(t_speed, rh_speed_total, 'k--', 'LineWidth', 1.5);
hold on;
plot(t_speed, h_speed_lin, 'b', 'LineWidth', 1.5);
plot(t_speed_nl, h_speed_nl, 'r--', 'LineWidth', 1.5);

grid on;
xlabel('Time (s)');
ylabel('Altitude (m)');
title('Speed Step - Altitude Response');
legend('Reference', 'Linear', 'Nonlinear', 'Location', 'best');

% Figure 2 - Airspeed during speed step

figure();

plot(t_speed, V_speed_lin, 'b', 'LineWidth', 1.5);
hold on;
plot(out_speed.TAS.Time, V_speed_nl, 'r--', 'LineWidth', 1.5);

grid on;
xlabel('Time (s)');
ylabel('Airspeed (m/s)');
title('1 m/s Speed Step - Linear vs Nonlinear Response');
legend('Linear', 'Nonlinear', 'Location', 'best');

% Figure 3 - Heading and roll during speed step

figure();

plot(out_speed.bodyangle.Time, rad2deg(psi_speed_nl), ...
    'b', 'LineWidth', 1.5);
hold on;

plot(out_speed.bodyangle.Time, rad2deg(phi_speed_nl), ...
    'r', 'LineWidth', 1.5);

yline(0, 'k--', 'LineWidth', 1.5);

grid on;
xlabel('Time (s)');
ylabel('Angle (deg)');
title('Heading and Roll Response During Speed Step');
legend('Heading', 'Roll', 'Heading reference', ...
    'Location', 'best');

% Figure 4 - Control surface commands during speed step

figure();

plot(t_speed, rad2deg(de_cmd_speed_lin), 'b--', ...
    'LineWidth', 1.5);
hold on;

plot(out_speed.de_cmd.Time, rad2deg(de_cmd_speed_nl), ...
    'b', 'LineWidth', 1.5);

plot(out_speed.da_cmd.Time, rad2deg(da_cmd_speed_nl), ...
    'r', 'LineWidth', 1.5);

plot(out_speed.dr_cmd.Time, rad2deg(dr_cmd_speed_nl), ...
    'g--', 'LineWidth', 1.5);

grid on;
xlabel('Time (s)');
ylabel('Control surface command (deg)');
title('Control Surface Commands During Speed Step');

legend('Elevator (Linear)', 'Elevator (Nonlinear)', ...
    'Aileron (Nonlinear)', 'Rudder (Nonlinear)', ...
    'Location', 'best');

% Figure 5 - Throttle command during speed step

figure();

plot(t_speed, dt_cmd_speed_lin, 'b', ...
    'LineWidth', 1.5);
hold on;

plot(out_speed.dt_cmd.Time, dt_cmd_speed_nl, ...
    'r--', 'LineWidth', 1.5);

yline(1, 'k--', 'Upper limit');
yline(0, 'k--', 'Lower limit');

grid on;
xlabel('Time (s)');
ylabel('Normalized throttle command');
title('Throttle Command During Speed Step');
legend('Linear', 'Nonlinear', 'Location', 'best');

ylim([-0.05 1.05]);

%% Q1(d) - Nonlinear 90 deg heading step

Tsim = 60;

% Reference commands
ru_ref = 0;
rh_ref = [0 0; Tsim 0];
rpsi_ref = deg2rad(90);

% Nonlinear simulation
out_heading = sim("drone_6dof_LQT","StopTime","60");

% Scaled linear predictions for 90 deg heading step

psi_heading_lin = 3*psi;
phi_heading_lin = 3*phi;
beta_heading_lin = 3*beta;

% Actual actuator deflections
da_heading_lin = 3*da;
dr_heading_lin = 3*dr;

% Actuator commands
da_cmd_heading_lin = 3*ua;
dr_cmd_heading_lin = 3*ur;

% Heading reference
rpsi_heading_lin = 3*rpsi;

% Extract nonlinear heading response

t_heading_nl = out_heading.h.Time;

% Total altitude and airspeed
h_heading_nl = out_heading.h.Data;
V_heading_nl = out_heading.TAS.Data;

% Heading, roll and sideslip
psi_heading_nl = out_heading.bodyangle.Data(:,3);
phi_heading_nl = out_heading.bodyangle.Data(:,1);
beta_heading_nl = squeeze(out_heading.beta.Data);

% Actual rudder deflection
dr_heading_nl = squeeze(out_heading.dr.Data);

% Total actuator commands
de_cmd_heading_nl = squeeze(out_heading.de_cmd.Data);
da_cmd_heading_nl = squeeze(out_heading.da_cmd.Data);
dr_cmd_heading_nl = squeeze(out_heading.dr_cmd.Data);
dt_cmd_heading_nl = squeeze(out_heading.dt_cmd.Data);

% Linear longitudinal predictions during heading change

h_heading_lin = ACData.h0*ones(size(t_lat));
V_heading_lin = Ue*ones(size(t_lat));

% Altitude reference
rh_heading_total = ACData.h0*ones(size(t_lat));

% Linear total elevator and throttle commands
de_cmd_heading_lin = trim_SL.delta_e*ones(size(t_lat));
dt_cmd_heading_lin = trim_SL.delta_T*ones(size(t_lat));

% Figure 1 - Altitude during heading change

figure();

plot(t_lat, rh_heading_total, 'k--', 'LineWidth', 1.5);
hold on;
plot(t_lat, h_heading_lin, 'b', 'LineWidth', 1.5);
plot(t_heading_nl, h_heading_nl, 'r--', 'LineWidth', 1.5);

grid on;
xlabel('Time (s)');
ylabel('Altitude (m)');
title('90 deg Heading Step - Altitude Response');
legend('Reference', 'Linear', 'Nonlinear', 'Location', 'best');

% Figure 2 - Airspeed during heading change

figure();

plot(t_lat, V_heading_lin, 'b', 'LineWidth', 1.5);
hold on;
plot(out_heading.TAS.Time, V_heading_nl, 'r--', ...
    'LineWidth', 1.5);

grid on;
xlabel('Time (s)');
ylabel('Airspeed (m/s)');
title('90 deg Heading Step - Airspeed Response');
legend('Linear', 'Nonlinear', 'Location', 'best');

% Figure 3 - Heading and roll during heading change
figure();

plot(t_lat, rad2deg(rpsi_heading_lin), 'k--', 'LineWidth', 1.5);
hold on;

plot(t_lat, rad2deg(psi_heading_lin), 'b--', 'LineWidth', 1.5);
plot(out_heading.bodyangle.Time, rad2deg(psi_heading_nl), ...
    'b', 'LineWidth', 1.5);

plot(t_lat, rad2deg(phi_heading_lin), 'r--', 'LineWidth', 1.5);
plot(out_heading.bodyangle.Time, rad2deg(phi_heading_nl), ...
    'r', 'LineWidth', 1.5);

grid on;
xlabel('Time (s)');
ylabel('Angle (deg)');
title('90 deg Heading Step - Heading and Roll Response');

legend('Heading Reference', ...
    'Heading (Linear)', 'Heading (Nonlinear)', ...
    'Roll (Linear)', 'Roll (Nonlinear)', ...
    'Location', 'best');

% Figure 4 - Control surface commands during heading change
figure();

plot(t_lat, rad2deg(de_cmd_heading_lin), 'b--', 'LineWidth', 1.5);
hold on;
plot(out_heading.de_cmd.Time, rad2deg(de_cmd_heading_nl), ...
    'b', 'LineWidth', 1.5);

plot(t_lat, rad2deg(da_cmd_heading_lin), 'r--', 'LineWidth', 1.5);
plot(out_heading.da_cmd.Time, rad2deg(da_cmd_heading_nl), ...
    'r', 'LineWidth', 1.5);

plot(t_lat, rad2deg(dr_cmd_heading_lin), 'g--', 'LineWidth', 1.5);
plot(out_heading.dr_cmd.Time, rad2deg(dr_cmd_heading_nl), ...
    'g', 'LineWidth', 1.5);

grid on;
xlabel('Time (s)');
ylabel('Total Deflection Commands (deg)');
title('90 deg Heading Step - Actuator Commands');

legend('Elevator (Linear)', 'Elevator (Nonlinear)', ...
    'Aileron (Linear)', 'Aileron (Nonlinear)', ...
    'Rudder (Linear)', 'Rudder (Nonlinear)', ...
    'Location', 'best');

% Figure 5 - Throttle command during speed step
figure();

plot(t_lat, dt_cmd_heading_lin, 'b', 'LineWidth', 1.5);
hold on;
plot(out_heading.dt_cmd.Time, dt_cmd_heading_nl, ...
    'r--', 'LineWidth', 1.5);

yline(1, 'k--');
yline(0, 'k--');

grid on;
xlabel('Time (s)');
ylabel('Normalized Throttle');
title('90 deg Heading Step - Throttle Command');
legend('Linear', 'Nonlinear', 'Upper Limit', 'Lower Limit', ...
    'Location', 'best');

ylim([-0.05 1.05]);

% Required numerical results for 90 deg heading step

% Peak bank angle
phi_peak_lin = max(abs(rad2deg(phi_heading_lin)));
phi_peak_nl = max(abs(rad2deg(phi_heading_nl)));

% Peak sideslip
beta_peak_lin = max(abs(rad2deg(beta_heading_lin)));
beta_peak_nl = max(abs(rad2deg(beta_heading_nl)));

% Peak actual rudder deflection
dr_peak_lin = max(abs(rad2deg(dr_heading_lin)));
dr_peak_nl = max(abs(rad2deg(dr_heading_nl)));

% Maximum altitude lost during the turn
h_loss_lin = ACData.h0-min(h_heading_lin);
h_loss_nl = ACData.h0-min(h_heading_nl);

% Display results
fprintf('\n--- 90 deg Heading Step Results ---\n');

fprintf('\n                         Linear    Nonlinear\n');
fprintf('Peak bank angle (deg)   %8.4f    %8.4f\n', ...
    phi_peak_lin, phi_peak_nl);

fprintf('Peak sideslip (deg)     %8.4f    %8.4f\n', ...
    beta_peak_lin, beta_peak_nl);

fprintf('Peak rudder (deg)       %8.4f    %8.4f\n', ...
    dr_peak_lin, dr_peak_nl);

fprintf('Altitude lost (m)       %8.4f    %8.4f\n', ...
    h_loss_lin, h_loss_nl);