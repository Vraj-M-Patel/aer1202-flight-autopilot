%% AER1202 Final Project - Question 3(a)

clear;
clc;
close all;

load("b777_data.mat");

%% 1. Lateral-directional state-space model

% Aircraft parameters
rho = ACData.rho;
S = vehicle.S_m2;
b = vehicle.b_m;
m = vehicle.mass_kg;
g = ACData.g;

Ixx = vehicle.Ix_kgm2;
Izz = vehicle.Iz_kgm2;
Ixz = vehicle.Ixz_kgm2;

% Trim conditions
V = ACData.Ue;
alpha_e = ACData.alphae;
theta_e = ACData.theta_e;

Ue = V*cos(alpha_e);
We = V*sin(alpha_e);

Qe = 0.5*rho*V^2;

aero = vehicle.lat;

% Sideslip derivatives
Yv = Qe*S/V*aero.CYb;
Lv = Qe*S*b/V*aero.Clb;
Nv = Qe*S*b/V*aero.Cnb;

% Roll-rate derivatives
Yp = Qe*S*b/(2*V)*aero.CYp;
Lp = Qe*S*b^2/(2*V)*aero.Clp;
Np = Qe*S*b^2/(2*V)*aero.Cnp;

% Yaw-rate derivatives
Yr = Qe*S*b/(2*V)*aero.CYr;
Lr = Qe*S*b^2/(2*V)*aero.Clr;
Nr = Qe*S*b^2/(2*V)*aero.Cnr;

% Aileron derivatives
Ydelta_a = Qe*S*aero.CYda;
Ldelta_a = Qe*S*b*aero.Clda;
Ndelta_a = Qe*S*b*aero.Cnda;

% Rudder derivatives
Ydelta_r = Qe*S*aero.CYdr;
Ldelta_r = Qe*S*b*aero.Cldr;
Ndelta_r = Qe*S*b*aero.Cndr;

% Inertia terms
Ixxprime = Izz/(Ixx*Izz - Ixz^2);
Izzprime = Ixx/(Ixx*Izz - Ixz^2);
Ixzprime = Ixz/(Ixx*Izz - Ixz^2);

% States: [v p r phi]
% Inputs: [delta_a delta_r]

Alat = [
    Yv/m, Yp/m + We, Yr/m - Ue, g*cos(theta_e);

    Ixxprime*Lv + Ixzprime*Nv, ...
    Ixxprime*Lp + Ixzprime*Np, ...
    Ixxprime*Lr + Ixzprime*Nr, 0;

    Izzprime*Nv + Ixzprime*Lv, ...
    Izzprime*Np + Ixzprime*Lp, ...
    Izzprime*Nr + Ixzprime*Lr, 0;

    0, 1, tan(theta_e), 0
];

Blat = [
    Ydelta_a/m, Ydelta_r/m;

    Ixxprime*Ldelta_a + Ixzprime*Ndelta_a, ...
    Ixxprime*Ldelta_r + Ixzprime*Ndelta_r;

    Izzprime*Ndelta_a + Ixzprime*Ldelta_a, ...
    Izzprime*Ndelta_r + Ixzprime*Ldelta_r;

    0, 0
];

disp('Alat =');
disp(Alat);

disp('Blat =');
disp(Blat);

%% 2. Open-loop Dutch-roll characteristics

lambda = eig(Alat);
lambda_DR = lambda(imag(lambda)>0);

wn_DR = abs(lambda_DR);
zeta_DR = -real(lambda_DR)/wn_DR;
wd_DR = imag(lambda_DR);
T_DR = 2*pi/wd_DR;

fprintf('\n--- Open-loop Dutch Roll ---\n');

disp('Dutch-roll eigenvalues:');
disp([lambda_DR; conj(lambda_DR)]);

fprintf('Natural frequency = %.4f rad/s\n',wn_DR);
fprintf('Damping ratio = %.4f\n',zeta_DR);
fprintf('Period = %.4f s\n',T_DR);

%% 3. Uncontrolled nonlinear response

% Initialize controller and actuator variables
Kr = 0;
omega_w = 0.3;
Kp = 0;
tau = 2;

Ta = vehicle.controls.da_T;
Tr = vehicle.controls.dr_T;

% Fault monitor parameters
J = deg2rad(0.4);
tp = 0.2;
Ts_fd = 0.01;

beta0 = deg2rad(2);
yd_off = 1;

Ka = zeros(1,5);
reconfig_enable = 0;

% No rudder fault
rfault.type = 0;
rfault.t0 = 10;
rfault.A = 0;
rfault.w = 0;
rfault.value = 0;

out = sim("b777_6dof.slx","StopTime","30");

t = out.beta.Time;
beta = rad2deg(out.beta.Data);

% Logarithmic decrement (Lecture 10, Slide 35)
beta_ss = beta(end);
beta_decay = beta - beta_ss;

[pks,locs] = findpeaks(beta_decay,t);

N = 3;
delta = (1/N)*log(pks(1)/pks(4));

zeta_NL = delta/sqrt(4*pi^2 + delta^2);
T_NL = (locs(4)-locs(1))/N;

fprintf('\n--- Uncontrolled Nonlinear Dutch Roll ---\n');
fprintf('Damping ratio = %.4f\n',zeta_NL);
fprintf('Period = %.4f s\n',T_NL);

%% 4. Yaw damper design

Alat_aug = [Alat, Blat;
    zeros(2,4), diag([-1/Ta -1/Tr])];

Blat_aug = [zeros(4,2);
    diag([1/Ta 1/Tr])];

% Washout filter augmentation
tau_w = 1/omega_w;

Ayd = [Alat_aug, zeros(6,1);
    0 0 omega_w 0 0 0 -omega_w];

Byd = [Blat_aug;
    zeros(1,2)];

% Washed-out yaw rate: rw = r - xw
Cw = [0 0 1 0 0 0 -1];

% Rudder input
Br = Byd(:,2);

% LQR weights
Qyd = Cw'*Cw;
Ryd = 1;

% Full-state LQR gain
Kyd = lqr(Ayd,Br,Qyd,Ryd);

% Project gain onto washed-out yaw rate
Kr = -Kyd*pinv(Cw);

% Closed-loop system
Acl_yd = Ayd + Br*Kr*Cw;

lambda_yd = eig(Acl_yd);
lambda_DR_yd = lambda_yd(imag(lambda_yd)>0);

wn_DR_yd = abs(lambda_DR_yd);
zeta_DR_yd = -real(lambda_DR_yd)/wn_DR_yd;
T_DR_yd = 2*pi/imag(lambda_DR_yd);

fprintf('\n--- Linear Dutch Roll with Yaw Damper ---\n');
fprintf('Yaw damper gain = %.4f s\n',Kr);

disp('Closed-loop eigenvalues:');
disp(lambda_yd);

fprintf('Natural frequency = %.4f rad/s\n',wn_DR_yd);
fprintf('Damping ratio = %.4f\n',zeta_DR_yd);
fprintf('Period = %.4f s\n',T_DR_yd);

%% 5. Controlled nonlinear response

beta0 = deg2rad(2);
yd_off = 0;

out_yd = sim("b777_6dof.slx","StopTime","30");

t_yd = out_yd.beta.Time;
beta_yd = rad2deg(out_yd.beta.Data);

% Compare nonlinear responses
figure;
plot(t,beta,'b','LineWidth',1.5);
hold on;
plot(t_yd,beta_yd,'r','LineWidth',1.5);
xlabel('Time (s)');
ylabel('\beta (deg)');
title('Dutch Roll With and Without Yaw Damper');
legend('Without yaw damper','With yaw damper', ...
    'Location','best');
grid on;
% Controlled nonlinear damping estimation

beta_ss_yd = beta_yd(end);
beta_decay_yd = beta_yd - beta_ss_yd;

% Find negative peaks
[pks_yd,locs_yd] = findpeaks(-beta_decay_yd,t_yd);

% Logarithmic decrement over one cycle
delta_yd = log(pks_yd(1)/pks_yd(2));

zeta_NL_yd = delta_yd/sqrt(4*pi^2 + delta_yd^2);
T_NL_yd = locs_yd(2)-locs_yd(1);

fprintf('\n--- Controlled Nonlinear Dutch Roll ---\n');
fprintf('Damping ratio = %.4f\n',zeta_NL_yd);
fprintf('Period = %.4f s\n',T_NL_yd);

%% Q3(b) - Rudder hunting and pilot interaction

% Initial conditions
beta0 = 0;

% Rudder hunting fault
rfault.type = 1;
rfault.t0 = 10;
rfault.A = deg2rad(2);
rfault.w = wd_DR;
rfault.value = 0;

%% Case 1 - Without yaw damper

yd_off = 1;
Kp = 0;
tau = 2;

out1 = sim("b777_6dof.slx","StopTime","90");

%% Case 2 - With yaw damper

yd_off = 0;
Kp = 0;

out2 = sim("b777_6dof.slx","StopTime","90");

%% Case 3 - With yaw damper and pilot

yd_off = 0;
Kp = 1;
tau = 2;

out3 = sim("b777_6dof.slx","StopTime","90");

% Figure 1 - Sideslip angle

figure;

plot(out1.beta.Time,rad2deg(out1.beta.Data), ...
    'b','LineWidth',1.5);
hold on;

plot(out2.beta.Time,rad2deg(out2.beta.Data), ...
    'r','LineWidth',1.5);

plot(out3.beta.Time,rad2deg(out3.beta.Data), ...
    'k','LineWidth',1.5);

xlabel('Time (s)');
ylabel('\beta (deg)');
title('Sideslip Response to Rudder Hunting');

legend('Without yaw damper', ...
       'With yaw damper', ...
       'With yaw damper and pilot', ...
       'Location','best');

grid on;

% Figure 2 - Lateral load factor

figure;

plot(out1.ny.Time,out1.ny.Data, ...
    'b','LineWidth',1.5);
hold on;

plot(out2.ny.Time,out2.ny.Data, ...
    'r','LineWidth',1.5);

plot(out3.ny.Time,out3.ny.Data, ...
    'k','LineWidth',1.5);

xlabel('Time (s)');
ylabel('n_y (g)');
title('Lateral Load Factor During Rudder Hunting');

legend('Without yaw damper', ...
       'With yaw damper', ...
       'With yaw damper and pilot', ...
       'Location','best');

grid on;

% Figure 3 - Measured rudder and bank angle

figure;

subplot(2,1,1);

plot(out1.drpos.Time,rad2deg(out1.drpos.Data), ...
    'b','LineWidth',1.5);
hold on;

plot(out2.drpos.Time,rad2deg(out2.drpos.Data), ...
    'r','LineWidth',1.5);

plot(out3.drpos.Time,rad2deg(out3.drpos.Data), ...
    'k','LineWidth',1.5);

xlabel('Time (s)');
ylabel('\delta_r (deg)');
title('Measured Rudder Deflection');

legend('Without yaw damper', ...
       'With yaw damper', ...
       'With yaw damper and pilot', ...
       'Location','best');

grid on;

subplot(2,1,2);

plot(out1.phi.Time,rad2deg(out1.phi.Data), ...
    'b','LineWidth',1.5);
hold on;

plot(out2.phi.Time,rad2deg(out2.phi.Data), ...
    'r','LineWidth',1.5);

plot(out3.phi.Time,rad2deg(out3.phi.Data), ...
    'k','LineWidth',1.5);

xlabel('Time (s)');
ylabel('\phi (deg)');
title('Bank Angle');

grid on;

% Peak sideslip and lateral load factor

peak_beta = [
    max(abs(rad2deg(out1.beta.Data)));
    max(abs(rad2deg(out2.beta.Data)));
    max(abs(rad2deg(out3.beta.Data)))
];

peak_ny = [
    max(abs(out1.ny.Data));
    max(abs(out2.ny.Data));
    max(abs(out3.ny.Data))
];

Case = [
    "Without yaw damper";
    "With yaw damper";
    "With yaw damper and pilot"
];

fprintf('\n--- Q3(b) Rudder Hunting Results ---\n');

disp(table(Case,peak_beta,peak_ny, ...
    'VariableNames',{'Case','Peak_beta_deg','Peak_ny_g'}));

% Pilot phase at the Dutch-roll frequency

phase_pilot = rad2deg(-wd_DR*tau);

fprintf('\n--- Pilot Phase ---\n');
fprintf('Pilot delay = %.2f s\n',tau);
fprintf('Phase lag = %.4f deg\n',phase_pilot);

% Effect of pilot reaction delay

yd_off = 0;
Kp = 1;

% Delay = 0.5 s
tau = 0.5;

out_tau05 = sim("b777_6dof.slx","StopTime","90");

% Delay = 1.0 s
tau = 1;

out_tau10 = sim("b777_6dof.slx","StopTime","90");

% Delay = 1.5 s
tau = 1.5;

out_tau15 = sim("b777_6dof.slx","StopTime","90");

% Peak lateral load factors
Delay = [0.5; 1; 1.5; 2];

peak_ny_delay = [
    max(abs(out_tau05.ny.Data));
    max(abs(out_tau10.ny.Data));
    max(abs(out_tau15.ny.Data));
    max(abs(out3.ny.Data))
];

% Pilot phase for each delay
Phase_deg = rad2deg(-wd_DR*Delay);

fprintf('\n--- Effect of Pilot Reaction Delay ---\n');

disp(table(Delay,Phase_deg,peak_ny_delay, ...
    'VariableNames',{'Delay_s','Phase_deg','Peak_ny_g'}));

% Restore original pilot delay
tau = 2;


%% Q3(c) - Fault detection

% Fault-free simulation
beta0 = deg2rad(2);
rfault.type = 0;

yd_off = 0;
Kp = 0;
tau = 2;

out_ff = sim("b777_6dof.slx","StopTime","90");

% Residual in degrees
t_res = out_ff.residual.Time;
res = rad2deg(out_ff.residual.Data);

rms_res = rms(res);
max_res = max(abs(res));

fprintf('\n--- Fault-Free Residual ---\n');
fprintf('RMS residual = %.4f deg\n',rms_res);
fprintf('Maximum residual = %.4f deg\n',max_res);

figure;
plot(t_res,res);
hold on;
yline(rad2deg(J),'r--','Threshold');
xlabel('Time (s)');
ylabel('Absolute residual (deg)');
title('Fault-Free Rudder Residual');
ylim([-0.4 0.4])
grid on;

% Check for false alarms
false_alarm = any(out_ff.fault.Data);

fprintf('False alarm = %d\n',false_alarm);

hold on;
yline(rad2deg(J),'r--','Threshold');

% Q3(c) - Hunting fault detection

beta0 = 0;
yd_off = 0;
Kp = 0;

rfault.type = 1;
rfault.t0 = 10;
rfault.A = deg2rad(2);
rfault.w = wd_DR;

out_hunt = sim("b777_6dof.slx","StopTime","90");

% Detection time
idx = find(out_hunt.fault.Data == 1,1);

t_detect = out_hunt.fault.Time(idx);
detection_delay = t_detect - rfault.t0;

fprintf('\n--- Hunting Fault Detection ---\n');
fprintf('Fault onset = %.4f s\n',rfault.t0);
fprintf('Declaration time = %.4f s\n',t_detect);
fprintf('Detection delay = %.4f s\n',detection_delay);

% Residual and fault declaration
figure;

subplot(2,1,1);
plot(out_hunt.residual.Time,rad2deg(out_hunt.residual.Data));
hold on;
yline(rad2deg(J),'r--','Threshold');
xline(rfault.t0,'k--','Fault onset');
xline(t_detect,'g--','Detection');
xlabel('Time (s)');
ylabel('Absolute residual (deg)');
title('Hunting Fault Residual');
xlim([9 15]);
grid on;

subplot(2,1,2);
stairs(out_hunt.fault.Time,out_hunt.fault.Data);
xlabel('Time (s)');
ylabel('Fault declaration');
title('Fault Monitor Response');
xlim([9 15]);
ylim([-0.1 1.1]);
grid on;

% Q3(c) - Minimum detectable hunting amplitude

Amin_theory = rad2deg(J/cos(wd_DR*tp/2));

for A = 0.01:0.01:2

    rfault.A = deg2rad(A);

    out_test = sim("b777_6dof.slx","StopTime","15");

    if out_test.fault.Data(end) == 1
        Amin_sim = A;
        idx = find(out_test.fault.Data == 1,1);
        delay_min = out_test.fault.Time(idx) - rfault.t0;
        break;
    end

end

fprintf('\n--- Minimum Detectable Hunting Amplitude ---\n');
fprintf('Theoretical minimum = %.4f deg\n',Amin_theory);
fprintf('Simulated minimum = %.4f deg\n',Amin_sim);
fprintf('Detection delay = %.4f s\n',delay_min);

rfault.A = deg2rad(2);

%% Q3(d) - Aileron-only fault-tolerant controller

% Augmented aileron-only model
Aa = [Alat, Blat(:,1);
    zeros(1,4), -1/Ta];

Ba = [zeros(4,1); 1/Ta];

% Controllability
fprintf('\n--- Aileron-Only LQR Controller ---\n');

% Bryson's rule (Lecture 11)
xmax = [V*deg2rad(0.5), ...
    deg2rad(5), ...
    deg2rad(0.25), ...
    deg2rad(10), ...
    deg2rad(10)];

Qa = diag(1./xmax.^2);
Ra = 1/deg2rad(10)^2;

% LQR gain
Ka = lqr(Aa,Ba,Qa,Ra);

disp('Aileron-only LQR gain:');
disp(Ka);

% Closed-loop eigenvalues
Acl_a = Aa - Ba*Ka;
lambda_a = eig(Acl_a);

disp('Closed-loop eigenvalues:');
disp(lambda_a);

% Dutch-roll characteristics
lambda_DR_a = lambda_a(imag(lambda_a)>0);

wn_DR_a = abs(lambda_DR_a);
zeta_DR_a = -real(lambda_DR_a)./wn_DR_a;

fprintf('Dutch-roll damping ratio = %.4f\n',zeta_DR_a);

% Stability margins at the aileron input
Li = ss(Aa,Ba,Ka,0);

[gm,pm,~,wpm] = margin(Li);

fprintf('Gain margin = %.4f dB\n',20*log10(gm));
fprintf('Phase margin = %.4f deg\n',pm);
fprintf('Gain crossover frequency = %.4f rad/s\n',wpm);

% Q3(d) - Hunting fault with reconfiguration

reconfig_enable = 1;

beta0 = 0;
yd_off = 0;
Kp = 1;
tau = 2;

rfault.type = 1;
rfault.t0 = 10;
rfault.A = deg2rad(2);
rfault.w = wd_DR;

out_ftc = sim("b777_6dof.slx","StopTime","90");

beta_ftc = rad2deg(out_ftc.beta.Data);
ny_ftc = out_ftc.ny.Data;

idx = find(out_ftc.fault.Data == 1,1);
delay_ftc = out_ftc.fault.Time(idx) - rfault.t0;

fprintf('\n--- Hunting Fault with Reconfiguration ---\n');
fprintf('Peak sideslip = %.4f deg\n',max(abs(beta_ftc)));
fprintf('Peak lateral acceleration = %.4f g\n',max(abs(ny_ftc)));
fprintf('Detection delay = %.4f s\n',delay_ftc);

figure;

subplot(3,1,1);
plot(out_ftc.beta.Time,beta_ftc);
yline(5,'r--');
yline(-5,'r--');
ylabel('\beta (deg)');
grid on;

subplot(3,1,2);
plot(out_ftc.ny.Time,ny_ftc);
yline(0.2,'r--');
yline(-0.2,'r--');
ylabel('n_y (g)');
grid on;

subplot(3,1,3);
stairs(out_ftc.fault.Time,out_ftc.fault.Data);
ylabel('Fault');
xlabel('Time (s)');
ylim([-0.1 1.1]);
grid on;

sgtitle('Hunting Fault with Reconfiguration');

% Q3(d) - Stuck rudder fault

beta0 = 0;
yd_off = 0;
Kp = 1;
tau = 2;

rfault.type = 2;
rfault.t0 = 10;
rfault.value = deg2rad(3);

% Without reconfiguration
reconfig_enable = 0;
out_stuck = sim("b777_6dof.slx","StopTime","90");

% With reconfiguration
reconfig_enable = 1;
out_stuck_ftc = sim("b777_6dof.slx","StopTime","90");

figure;

subplot(3,1,1);
plot(out_stuck.beta.Time,rad2deg(out_stuck.beta.Data));
hold on;
plot(out_stuck_ftc.beta.Time,rad2deg(out_stuck_ftc.beta.Data));
ylabel('\beta (deg)');
legend('Without FTC','With FTC');
grid on;

subplot(3,1,2);
plot(out_stuck.ny.Time,out_stuck.ny.Data);
hold on;
plot(out_stuck_ftc.ny.Time,out_stuck_ftc.ny.Data);
ylabel('n_y (g)');
grid on;

subplot(3,1,3);
plot(out_stuck.phi.Time,rad2deg(out_stuck.phi.Data));
hold on;
plot(out_stuck_ftc.phi.Time,rad2deg(out_stuck_ftc.phi.Data));
ylabel('\phi (deg)');
xlabel('Time (s)');
grid on;

sgtitle('Stuck Rudder Fault Comparison');

fprintf('\n--- Stuck Rudder Fault Comparison ---\n');

fprintf('Peak sideslip without FTC = %.4f deg\n', ...
    max(abs(rad2deg(out_stuck.beta.Data))));

fprintf('Peak sideslip with FTC = %.4f deg\n', ...
    max(abs(rad2deg(out_stuck_ftc.beta.Data))));

fprintf('Peak ny without FTC = %.4f g\n', ...
    max(abs(out_stuck.ny.Data)));

fprintf('Peak ny with FTC = %.4f g\n', ...
    max(abs(out_stuck_ftc.ny.Data)));

fprintf('Peak bank without FTC = %.4f deg\n', ...
    max(abs(rad2deg(out_stuck.phi.Data))));

fprintf('Peak bank with FTC = %.4f deg\n', ...
    max(abs(rad2deg(out_stuck_ftc.phi.Data))));

idx = find(out_stuck_ftc.fault.Data == 1,1);

fprintf('Detection delay = %.4f s\n', ...
    out_stuck_ftc.fault.Time(idx)-rfault.t0);

psi_stuck = rad2deg(unwrap(out_stuck.psi.Data));
psi_stuck_ftc = rad2deg(unwrap(out_stuck_ftc.psi.Data));

fprintf('Final bank without FTC = %.4f deg\n', ...
    rad2deg(out_stuck.phi.Data(end)));

fprintf('Final bank with FTC = %.4f deg\n', ...
    rad2deg(out_stuck_ftc.phi.Data(end)));

fprintf('Heading change without FTC = %.4f deg\n', ...
    psi_stuck(end)-psi_stuck(1));

fprintf('Heading change with FTC = %.4f deg\n', ...
    psi_stuck_ftc(end)-psi_stuck_ftc(1));

figure;
plot(out_stuck.psi.Time,psi_stuck-psi_stuck(1));
hold on;
plot(out_stuck_ftc.psi.Time,psi_stuck_ftc-psi_stuck_ftc(1));
xlabel('Time (s)');
ylabel('Heading change (deg)');
title('Heading Drift with Stuck Rudder');
legend('Without FTC','With FTC');
grid on;