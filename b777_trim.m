function tr = b777_trim(vehicle, V, h, gamma, lat)
%B777_TRIM  Trim of the B777-class model in steady wings-level flight.
%   Same aerodynamic and engine model as b777_6dof.slx:
%   CL = CL0 + CLa a + CLde de, CD = CD0 + CDa a + CDde de, Cm = Cm0 + Cma a + Cmde de,
%   T = num Tto (rho/rho_sl)^dc (1 - k M^2) dT.

if nargin < 5, lat = 43.78637; end
[~, a_snd, ~, rho] = atmosisa(h);
g = gravitywgs84(h, lat);
L = vehicle.long;  E = vehicle.engine;
m = vehicle.mass_kg;  S = vehicle.S_m2;  W = m*g;
qbar = 0.5*rho*V^2;  M = V/a_snd;
Tmax = E.num*E.Tto*(rho/1.225)^E.denisty_coeff*(1 - E.k*M^2);

    function r = resid(z)
        a = z(1);  de = z(2);  dT = z(3);  th = a + gamma;
        CL = L.CL0 + L.CLa*a + L.CLde*de;
        CD = L.CD0 + L.CDa*a + L.CDde*de;
        Cm = L.Cm0 + L.Cma*a + L.Cmde*de;
        X  = Tmax*dT + qbar*S*(CL*sin(a) - CD*cos(a)) - W*sin(th);
        Z  = qbar*S*(-CL*cos(a) - CD*sin(a)) + W*cos(th);
        r  = [X/W; Z/W; Cm];
    end

opts = optimoptions('fsolve', 'Display', 'off', 'FunctionTolerance', 1e-14, 'StepTolerance', 1e-14);
[z, ~, flag] = fsolve(@resid, [0.03; 0; 0.7], opts);
if flag <= 0, error('b777_trim: no trim found'); end
tr.alpha = z(1);  tr.delta_e = z(2);  tr.delta_T = z(3);
tr.rho = rho;  tr.g = g;  tr.Mach = M;
end
