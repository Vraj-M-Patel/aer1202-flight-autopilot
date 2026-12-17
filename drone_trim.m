function tr = drone_trim(vehicle, V, h, gamma, lat)
%DRONE_TRIM  Trim of the drone in steady wings-level flight.
%
%   tr = drone_trim(vehicle, V, h, gamma, lat)
%
%   V      airspeed [m/s]
%   h      altitude [m] (ISA density, as in the Simulink atmosphere block)
%   gamma  flight-path angle [rad], negative in a descent
%   lat    latitude [deg], for the WGS84 gravity used by the 6-DOF model
%
%   Returns tr.alpha, tr.delta_e [rad], tr.delta_T [-], tr.J, tr.rho, tr.g.
%   Solves the body-axis force balance and Cm = 0 with the same aerodynamic
%   and propeller model as drone_6dof.slx (alpha_dot = q = 0 at trim).

if nargin < 5, lat = 43.78637; end
[~, ~, ~, rho] = atmosisa(h);
g = gravitywgs84(h, lat);              % Taylor series, as the model's gravity block
L = vehicle.long;  E = vehicle.engine;
m = vehicle.mass_kg;  S = vehicle.S_m2;  W = m*g;
qbar = 0.5*rho*V^2;
sigma = rho/E.rho_ref;

    function r = resid(z)
        a = z(1);  de = z(2);  dT = z(3);  th = a + gamma;
        CL = L.CL0 + L.CLa*a + L.CLde*de;
        CD = L.CD0 + L.CDa*a + L.CDde*de;
        Cm = L.Cm0 + L.Cma*a + L.Cmde*de;
        T  = sigma*(E.A_T*V^2 + E.B_T*V*dT + E.C_T2*dT^2);
        X  = T + qbar*S*(CL*sin(a) - CD*cos(a)) - W*sin(th);
        Z  = qbar*S*(-CL*cos(a) - CD*sin(a)) + W*cos(th);
        r  = [X/W; Z/W; Cm];
    end

opts = optimoptions('fsolve', 'Display', 'off', 'FunctionTolerance', 1e-14, ...
                    'StepTolerance', 1e-14);
[z, ~, flag] = fsolve(@resid, [0.01; 0.2; 0.8], opts);
if flag <= 0, error('drone_trim: no trim found at V = %g m/s, gamma = %g deg', V, rad2deg(gamma)); end
tr.alpha = z(1);  tr.delta_e = z(2);  tr.delta_T = z(3);
tr.J = V/(E.J_coeff*z(3));  tr.rho = rho;  tr.g = g;
if z(3) <= 0 || z(3) > 1, warning('drone_trim: throttle %.3f outside [0, 1]', z(3)); end
if tr.J > 0.97, warning('drone_trim: J = %.3f, propeller fit near negative thrust', tr.J); end
end
