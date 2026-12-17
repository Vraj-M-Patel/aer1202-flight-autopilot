%% AER1202 Final Project - Question 2
% Flight Path and Approach Autopilot

%% Q2(a) - Lateral Path Following

% 1. Define waypoints [North, East] (m)

WP = [
    0,       0;
    2000,    0;
    2000,    10000;
    0,       10000
    ];

% Reference airspeed
V_ref = Ue;

% Controller error limits
y_max = 40;
psi_error_max = deg2rad(30);

% 2. Augment lateral model with cross-track error

% States: [v p r phi psi_error da dr y]'
% Inputs: [ua ur]'

Alat_path = [
    Alat_aug, zeros(7,1);
    1, 0, 0, 0, Ue, 0, 0, 0
    ];

Blat_path = [
    Blat_aug;
    zeros(1,2)
    ];

Clat_path = eye(8);
Dlat_path = zeros(8,2);

sys_lat_path = ss(Alat_path, Blat_path, ...
    Clat_path, Dlat_path);

disp('Alat_path =');
disp(Alat_path);

disp('Blat_path =');
disp(Blat_path);

% Open-loop eigenvalues
disp('Open-loop eigenvalues:');
disp(eig(Alat_path));

% 3. Lateral path-following LQT controller design

% States: [v p r phi psi_error da dr y]'
% Inputs: [ua ur]'

% Nominal maximum state magnitudes
phi_max = deg2rad(20);

% State weighting matrix - Bryson's rule
Qlat_path = diag([
    0, ...
    0, ...
    0, ...
    1/phi_max^2, ...
    1/psi_error_max^2, ...
    0, ...
    0, ...
    1/y_max^2
    ]);

% Input weighting matrix (same as Q1)
umax_lat = [deg2rad(10), deg2rad(5)];

Rlat_path = diag(1./umax_lat.^2);

% Calculate optimal state-feedback gain
Klat_path = lqr(Alat_path, Blat_path, ...
    Qlat_path, Rlat_path);

% Closed-loop state matrix
Alat_path_CL = Alat_path - Blat_path*Klat_path;

% Closed-loop eigenvalues
eig_lat_path_CL = eig(Alat_path_CL);

% Display results
disp('Qlat_path =');
disp(Qlat_path);

disp('Rlat_path =');
disp(Rlat_path);

disp('Klat_path =');
disp(Klat_path);

disp('Closed-loop eigenvalues:');
disp(eig_lat_path_CL);

% 4. Linear response to 100 m initial cross-track error

% Closed-loop state-space model
sys_lat_path_CL = ss(Alat_path_CL, Blat_path, ...
    Clat_path, Dlat_path);

% Simulation time
t_path = (0:0.01:60)';

% Initial condition: [v p r phi psi_error da dr y]'
x_path0 = [0; 0; 0; 0; 0; 0; 0; 100];

% Initial condition response
[x_path, t_path] = initial(sys_lat_path_CL, ...
    x_path0, t_path);

% Extract states
v_path = x_path(:,1);
p_path = x_path(:,2);
r_path = x_path(:,3);
phi_path = x_path(:,4);
psi_error_path = x_path(:,5);
da_path = x_path(:,6);
dr_path = x_path(:,7);
y_path = x_path(:,8);

% Sideslip angle
beta_path = v_path/Ue;

% Control commands
u_path = -x_path*Klat_path';

ua_path = u_path(:,1);
ur_path = u_path(:,2);

% 5. Cross-track error response

figure;
plot(t_path, y_path, 'b', 'LineWidth', 1.5);
hold on;
yline(0, 'k--', 'LineWidth', 1.5);

xlabel('Time (s)');
ylabel('Cross-track error (m)');
title('Lateral LQT: Cross-Track Error Response');
legend('Response', 'Reference', 'Location', 'best');
grid on;

% 6. Heading error and bank angle response

figure;
plot(t_path, rad2deg(psi_error_path), 'b', ...
    t_path, rad2deg(phi_path), 'r--', ...
    'LineWidth', 1.5);

xlabel('Time (s)');
ylabel('Angle (deg)');
title('Lateral LQT: Heading Error and Bank Angle');
legend('Heading Error', 'Bank Angle', 'Location', 'best');
grid on;

% 7. Numerical performance results

fprintf('\n--- 100 m Cross-Track Error Response ---\n');

fprintf('Final cross-track error: %.6f m\n', ...
    y_path(end));

fprintf('Peak bank angle: %.4f deg\n', ...
    max(abs(rad2deg(phi_path))));

fprintf('Peak heading error: %.4f deg\n', ...
    max(abs(rad2deg(psi_error_path))));

fprintf('Peak sideslip: %.4f deg\n', ...
    max(abs(rad2deg(beta_path))));

fprintf('Peak aileron deflection: %.4f deg\n', ...
    max(abs(rad2deg(da_path))));

fprintf('Peak rudder deflection: %.4f deg\n', ...
    max(abs(rad2deg(dr_path))));

fprintf('Peak aileron command: %.4f deg\n', ...
    max(abs(rad2deg(ua_path))));

fprintf('Peak rudder command: %.4f deg\n', ...
    max(abs(rad2deg(ur_path))));

% 2% settling time
info_path = stepinfo(y_path, t_path, 0, 100);

fprintf('2%% settling time: %.4f s\n', ...
    info_path.SettlingTime);

% Waypoint switching with turn anticipation
% Lecture 10 - Slide 50

% Nominal turn bank angle
phi_turn = deg2rad(20);

% Heading change between segments
delta_psi = deg2rad(90);

% Coordinated turn radius
R_turn = Ue^2/(g*tan(phi_turn));

% Turn anticipation distance
d_ant = R_turn*tan(delta_psi/2);

fprintf('\n--- Turn Anticipation ---\n');
fprintf('Turn radius: %.4f m\n', R_turn);
fprintf('Anticipation distance: %.4f m\n', d_ant);

% Waypoint differences
dN = diff(WP(:,1));
dE = diff(WP(:,2));

% Segment lengths
L_seg = sqrt(dN.^2 + dE.^2);

% Segment headings
psi_seg = atan2(dE,dN);

% Switching distances
x_switch = L_seg - d_ant;

% No anticipation at the final waypoint
x_switch(end) = L_seg(end);

disp('Segment lengths (m):');
disp(L_seg);

disp('Segment headings (deg):');
disp(rad2deg(psi_seg));

disp('Switching distances (m):');
disp(x_switch);

%% Q2(b) - Vertical Path Following

% Glide-path parameters
gamma_glide = deg2rad(-4);

h_glide_start = 120;
h_glide_end = 20;

% Glide-path distance
d_glide = (h_glide_start - h_glide_end) ...
    / tan(abs(gamma_glide));

% Along-track position at start of descent
x_glide = L_seg(3) - d_glide;

% Vertical velocity
vs_glide = Ue*sin(gamma_glide);

fprintf('\n--- Glide Path Parameters ---\n');
fprintf('Glide distance: %.4f m\n', d_glide);
fprintf('Descent starts at: %.4f m\n', x_glide);
fprintf('Vertical velocity: %.4f m/s\n', vs_glide);

% Steady-state ramp tracking error
% Lecture 10 - Slide 25

kh = Klon(:,5);
Keps = Klon(:,8:9);

e_ss = -Keps\kh*vs_glide;

fprintf('\n--- Steady-State Ramp Errors ---\n');
fprintf('Speed error: %.4f m/s\n', e_ss(1));
fprintf('Altitude error: %.4f m\n', e_ss(2));

% Descent equilibrium

% Descent trim at sea level
trim_ss = drone_trim(vehicle, Ue, 0, gamma_glide, ACData.lat0);

% Equilibrium values
alpha_ss = trim_ss.alpha;
theta_ss = alpha_ss + gamma_glide;

de_ss = trim_ss.delta_e;
dT_ss = trim_ss.delta_T;

% Equilibrium body-axis velocities
ub_ss = Ue*cos(alpha_ss);
wb_ss = Ue*sin(alpha_ss);

% Comparison of equilibrium conditions

trim_comparison = table( ...
    [rad2deg(alphae_SL); rad2deg(alpha_ss)], ...
    [rad2deg(thetae_SL); rad2deg(theta_ss)], ...
    [rad2deg(trim_SL.delta_e); rad2deg(de_ss)], ...
    [trim_SL.delta_T; dT_ss], ...
    'VariableNames', {'Alpha_deg', 'Theta_deg', ...
    'Elevator_deg', 'Throttle'}, ...
    'RowNames', {'Level', 'Descent'});

disp(trim_comparison);

% Descent equilibrium relative to level trim
x_ss = [ub_ss-ube_SL;
    wb_ss-wbe_SL;
    0;
    theta_ss-thetae_SL;
    0;
    de_ss-trim_SL.delta_e;
    dT_ss-trim_SL.delta_T;
    0;
    0];

u_ss = x_ss(6:7);



%% Q2(c) - Mission

% Vertical guidance parameters
h_start = 700;
h_approach = 120;
h_final = 20;

% Segment 2 descent conditions
x_descent = 500;
vs_descent = -1.2;

% Gradual transition duration [s]
T_transition = 2;

% Final glide-path slope
m_glide = tan(abs(gamma_glide));

% Vertical acceleration limit [m/s^2]
amax_descent = abs(vs_descent)/T_transition;

% Constant-rate descent duration [s]
T_descent = (h_start-h_approach)/abs(vs_descent) ...
    - T_transition;

% Time at which the level-off transition begins [s]
T_leveloff = T_transition + T_descent;

% Maximum mission simulation time [s]
Tsim = 1000;

out = sim("drone_6dof_Q2", "StopTime", num2str(Tsim));

% Mission results

fprintf('Mission duration: %.2f s\n', out.h.Time(end));
fprintf('Final segment: %.0f\n', out.k.Data(end));
fprintf('Final altitude: %.4f m\n', out.h.Data(end));
fprintf('Final cross-track error: %.4f m\n', out.y.Data(end));
fprintf('Final along-track distance: %.4f m\n', ...
    out.x_track.Data(end));

% Ground track

% Extract NED position
N = out.Xe.Data(:,1);
E = out.Xe.Data(:,2);
D = out.Xe.Data(:,3);

% Plot actual and desired flight paths
figure;
plot(E,N,'b','LineWidth',1.5);
hold on;
plot(WP(:,2),WP(:,1),'r--o','LineWidth',1.5);

xlabel('East position (m)');
ylabel('North position (m)');
title('Nonlinear Mission Ground Track');
legend('Actual flight path','Desired flight path',...
    'Location','best');
grid on;
axis equal;

% Altitude versus distance flown

% Cumulative horizontal distance flown [m]
distance = [0; cumsum(sqrt(diff(N).^2 + diff(E).^2))];

% Actual and reference absolute altitude [m]
h_actual = out.h.Data;
h_ref = out.rh.Data + h0;

% Interpolate distance onto the altitude signal time vectors
distance_h = interp1(out.Xe.Time,distance,out.h.Time);
distance_ref = interp1(out.Xe.Time,distance,out.rh.Time);

% Plot altitude and reference
figure;
plot(distance_h,h_actual,'b','LineWidth',1.5);
hold on;
plot(distance_ref,h_ref,'r--','LineWidth',1.5);

xlabel('Distance flown (m)');
ylabel('Altitude (m)');
title('Altitude Tracking During Nonlinear Mission');
legend('Actual altitude','Reference altitude',...
    'Location','best');
grid on;

% Airspeed, flight-path angle and bank angle

% Extract aircraft responses
V = out.TAS.Data;
gamma = rad2deg(out.gamma.Data);
phi = rad2deg(out.bodyangle.Data(:,1));

% Airspeed
figure;
plot(out.TAS.Time,V,'b','LineWidth',1.5);
hold on;
yline(Ue,'r--','LineWidth',1.5);
xlabel('Time (s)');
ylabel('Airspeed (m/s)');
title('Airspeed During Nonlinear Mission');
legend('Actual airspeed','Reference airspeed');
grid on;

% Flight-path angle
figure;
plot(out.gamma.Time,gamma,'b','LineWidth',1.5);
xlabel('Time (s)');
ylabel('Flight-path angle (deg)');
title('Flight-Path Angle During Nonlinear Mission');
legend('Flight-path angle');
grid on;

% Bank angle
figure;
plot(out.bodyangle.Time,phi,'b','LineWidth',1.5);
xlabel('Time (s)');
ylabel('Bank angle (deg)');
title('Bank Angle During Nonlinear Mission');
legend('Bank angle');
grid on;

% Total actuator deflections

% Extract actual actuator positions
de = rad2deg(out.de.Data);
da = rad2deg(out.da.Data);
dr = rad2deg(out.dr.Data);
dt = out.dt.Data;

% Elevator
figure;
plot(out.de.Time,de,'b','LineWidth',1.5);
xlabel('Time (s)');
ylabel('Elevator deflection (deg)');
title('Total Elevator Deflection');
legend('Elevator');
grid on;

% Aileron
figure;
plot(out.da.Time,da,'b','LineWidth',1.5);
xlabel('Time (s)');
ylabel('Aileron deflection (deg)');
title('Total Aileron Deflection');
legend('Aileron');
grid on;

% Rudder
figure;
plot(out.dr.Time,dr,'b','LineWidth',1.5);
xlabel('Time (s)');
ylabel('Rudder deflection (deg)');
title('Total Rudder Deflection');
legend('Rudder');
grid on;

% Throttle
figure;
plot(out.dt.Time,dt,'b','LineWidth',1.5);
xlabel('Time (s)');
ylabel('Throttle setting');
title('Total Throttle Setting');
legend('Throttle');
grid on;

% Q2(c) - Tracking performance

% Extract segment number and cross-track error
k_mission = out.k.Data;
y_mission = out.y.Data;

% Match segment numbers to cross-track error time vector
k_y = interp1(out.k.Time,k_mission,out.y.Time,'previous');

% Maximum absolute cross-track error after each turn
y_max_turn1 = max(abs(y_mission(k_y == 2)));
y_max_turn2 = max(abs(y_mission(k_y == 3)));

% Final waypoint tracking errors
eh_final = h_final - out.h.Data(end);
ey_final = out.y.Data(end);

% Display results
fprintf('\n--- Q2(c) Mission Tracking Results ---\n');

fprintf('Maximum cross-track error after turn 1: %.4f m\n',...
    y_max_turn1);

fprintf('Maximum cross-track error after turn 2: %.4f m\n',...
    y_max_turn2);

fprintf('Final altitude error: %.4f m\n',eh_final);

fprintf('Final cross-track error: %.4f m\n',ey_final);
%% Q2(d) - Turbulence on the Final Approach
% Display results
fprintf('\n--- Q2(d) Turbulence on Final Approach Results ---\n');
% Preserve original controller gains and weights
Klon_original = Klon;
Klat_path_original = Klat_path;

Qlon_original = Qlon;
Rlon_original = Rlon;

% Dryden turbulence parameters
sigma_g = 0.75;      % Gust intensity (m/s)
L_g = 50;            % Turbulence scale length (m)
Ts_g = 0.01;         % Noise sample time (s)

% Independent noise seeds
seed_v = 1;
seed_w = 2;

% Dryden turbulence model (Assignment 4, Q1a)
Lg = L_g/Ue;

Aw = [0 1;
    -1/Lg^2 -2/Lg];

Bw = [0; 1];

Cw = sigma_g*sqrt(3/Lg)*[1/(sqrt(3)*Lg) 1];

Dw = 0;


% Verify theoretical gust RMS
wg_rms = sqrt(Cw*lyap(Aw,Bw*Bw')*Cw');
fprintf('Gust RMS = %.4f m/s\n',wg_rms);

% Gust disturbance matrices from A4 Q1a

% Vertical gust disturbance matrix
Glon = [-Alon(:,2);
    zeros(5,1)];

% Lateral gust disturbance matrix
Glat = [-Alat(:,1);
    zeros(3,1)];

% Gust-augmented closed-loop models

% Longitudinal
Acl_lon_g = [Alon_LQT-Blon_LQT*Klon, Glon*Cw;
    zeros(2,9), Aw];

Bn_lon = [zeros(9,1);
    Bw];

% Lateral
Acl_lat_g = [Alat_path-Blat_path*Klat_path, Glat*Cw;
    zeros(2,8), Aw];

Bn_lat = [zeros(8,1);
    Bw];

% Steady-state covariance
P_lon = lyap(Acl_lon_g, Bn_lon*Bn_lon');

% Output matrices
C_V = [1 0 0 0 0 0 0 0 0 0 0];
C_gamma = [0 -1/Ue 0 1 0 0 0 0 0 0 0];

% Predicted RMS errors
rms_V = sqrt(C_V*P_lon*C_V');
rms_gamma = rad2deg(sqrt(C_gamma*P_lon*C_gamma'));

% Display results
fprintf('RMS airspeed error = %.4f m/s\n',rms_V);
fprintf('RMS flight-path angle error = %.4f deg\n',rms_gamma);

% nonlinear simulation

seed_v = 1;
seed_w = 2;

out = sim("drone_6dof_Q2d.slx", ...
    "StopTime",num2str(Tsim));

% Nonlinear RMS errors

% Find start time of final glide path
t_glide = out.x_track.Time(find(out.x_track.Data >= x_glide ...
    & out.x_track.Data <= L_seg(3) ...
    & out.x_track.Time >= out.k.Time(find(out.k.Data == 3,1)),1));

% Select data during final glide
V = out.TAS.Data(out.TAS.Time >= t_glide);
gamma = out.gamma.Data(out.gamma.Time >= t_glide);

% RMS errors
rms_V_sim = rms(V-Ue);
rms_gamma_sim = rad2deg(rms(gamma-gamma_glide));

fprintf('RMS airspeed error = %.4f m/s\n',rms_V_sim);
fprintf('RMS flight-path angle error = %.4f deg\n',rms_gamma_sim);

% Altitude error during final glide
idx = out.h.Time >= t_glide;

h = out.h.Data(idx);
rh = out.rh.Data(out.rh.Time >= t_glide);

max_h_error = max(abs(h-(rh+h0)));

fprintf('Maximum altitude error = %.4f m\n',max_h_error);
% Actuator positions during final glide
de = rad2deg(out.de.Data(out.de.Time >= t_glide));
da = rad2deg(out.da.Data(out.da.Time >= t_glide));
dr = rad2deg(out.dr.Data(out.dr.Time >= t_glide));
dT = out.dt.Data(out.dt.Time >= t_glide);

% Percentage of samples at actuator limits
sat_de = 100*mean(abs(de) >= 15-1e-4);
sat_da = 100*mean(abs(da) >= 20-1e-4);
sat_dr = 100*mean(abs(dr) >= 25-1e-4);
sat_dT = 100*mean(dT <= 1e-4 | dT >= 1-1e-4);

fprintf('Elevator saturation = %.4f %%\n',sat_de);
fprintf('Aileron saturation = %.4f %%\n',sat_da);
fprintf('Rudder saturation = %.4f %%\n',sat_dr);
fprintf('Throttle saturation = %.4f %%\n',sat_dT);

%% Q2(d) - Tuned Controller

Cg = [0 -1/Ue 0 1 0 0 0 0 0];

Qlon = Qlon_original;

Qlon(1,1) = 16;
Qlon(5,5) = 9;

Qlon = Qlon + (Cg'*Cg)/deg2rad(1)^2;

Rlon = 0.02*Rlon_original;

Klon = lqr(Alon_LQT,Blon_LQT,Qlon,Rlon);


% Lateral controller tuning
Qlat_path(8,8) = 1/20^2;

Klat_path = lqr(Alat_path,Blat_path,...
    Qlat_path,Rlat_path);

% Gust-augmented closed-loop model
Acl_lon_g = [Alon_LQT-Blon_LQT*Klon, Glon*Cw;
    zeros(2,9), Aw];

% Steady-state covariance
P_lon = lyap(Acl_lon_g,Bn_lon*Bn_lon');

% Linear RMS errors
rms_V = sqrt(C_V*P_lon*C_V');
rms_gamma = rad2deg(sqrt(C_gamma*P_lon*C_gamma'));

fprintf('\n--- Tuned Linear Results ---\n');
fprintf('RMS airspeed error = %.4f m/s\n',rms_V);
fprintf('RMS flight-path angle error = %.4f deg\n',rms_gamma);

%% Tuned Nonlinear Simulation

seed_v = 1;
seed_w = 2;

out = sim("drone_6dof_Q2d.slx","StopTime",num2str(Tsim));

% Start of final glide path
t3 = out.k.Time(find(out.k.Data == 3,1));

t_glide = out.x_track.Time(find( ...
    out.x_track.Data >= x_glide & ...
    out.x_track.Time >= t3,1));

% RMS tracking errors
V = out.TAS.Data(out.TAS.Time >= t_glide);
gamma = out.gamma.Data(out.gamma.Time >= t_glide);

rms_V_sim = rms(V-Ue);
rms_gamma_sim = rad2deg(rms(gamma-gamma_glide));

% Maximum altitude error
idx = out.h.Time >= t_glide;
h = out.h.Data(idx);
rh = interp1(out.rh.Time,out.rh.Data,out.h.Time(idx));

max_h_error = max(abs(h-rh-h0));

% Actuator positions
de = rad2deg(out.de.Data(out.de.Time >= t_glide));
da = rad2deg(out.da.Data(out.da.Time >= t_glide));
dr = rad2deg(out.dr.Data(out.dr.Time >= t_glide));
dT = out.dt.Data(out.dt.Time >= t_glide);

% Actuator saturation
sat_de = 100*mean(abs(de) >= 15-1e-4);
sat_da = 100*mean(abs(da) >= 20-1e-4);
sat_dr = 100*mean(abs(dr) >= 25-1e-4);
sat_dT = 100*mean(dT <= 1e-4 | dT >= 1-1e-4);

% Display results
fprintf('\n--- Tuned Nonlinear Results ---\n');
fprintf('RMS airspeed error = %.4f m/s\n',rms_V_sim);
fprintf('RMS flight-path angle error = %.4f deg\n',rms_gamma_sim);
fprintf('Maximum altitude error = %.4f m\n',max_h_error);
fprintf('Elevator saturation = %.4f %%\n',sat_de);
fprintf('Aileron saturation = %.4f %%\n',sat_da);
fprintf('Rudder saturation = %.4f %%\n',sat_dr);
fprintf('Throttle saturation = %.4f %%\n',sat_dT);

% Full glide-path deviation
idx = out.h.Time >= t_glide;

t = out.h.Time(idx);
h = out.h.Data(idx);

rh = interp1(out.rh.Time,out.rh.Data,t);
y = interp1(out.y.Time,out.y.Data,t);

eh = h-rh-h0;

e_path = sqrt(y.^2+eh.^2);

max_path_error = max(e_path);

fprintf('Maximum glide-path deviation = %.4f m\n',max_path_error);

%% Q2(d) - Stability Margins at Plant Input

% Loop transfer matrices
Llon = ss(Alon_LQT, Blon_LQT, Klon, zeros(2,2));
Llat = ss(Alat_path, Blat_path, Klat_path, zeros(2,2));

% Frequency range
omega = logspace(-3,3,4000);

% Singular values of I + L
sv_lon = sigma(Llon, omega, 2);
sv_lat = sigma(Llat, omega, 2);

% Minimum return difference
alpha_lon = min(sv_lon(end,:));
alpha_lat = min(sv_lat(end,:));

% Peak sensitivity
Ms_lon = 1/alpha_lon;
Ms_lat = 1/alpha_lat;


% Results
fprintf('\n--- Plant Input Robustness ---\n');
fprintf('Longitudinal minimum return difference = %.4f\n',alpha_lon);
fprintf('Lateral minimum return difference = %.4f\n',alpha_lat);
fprintf('Longitudinal peak sensitivity = %.4f\n',Ms_lon);
fprintf('Lateral peak sensitivity = %.4f\n',Ms_lat);