% B777_CONFIG  Simulation configuration for b777_6dof.slx (model InitFcn)
%
% Loads the B777-class data and sets the initial conditions from the trim in
% ACData. Does NOT clear the workspace, so controller gains are kept.
%
% Optional variables you may set before running the model:
%   Tsim      stop time [s]                           (default 120)
%   wind_NED  constant wind, NED axes [m/s] (3x1)     (default zeros)
%   rfault    rudder fault (struct, see below)        (default: no fault)
%   beta0     initial sideslip [rad]                  (default 0)
%
% rfault.type : 0 none, 1 hunting (oscillation added to the rudder),
%               2 stuck at rfault.value, 3 hard-over to rfault.value
% rfault.t0   : start time [s];  rfault.A, rfault.w : hunting amplitude [rad]
%               and frequency [rad/s];  rfault.value : stuck/hard-over [rad]

if ~exist('vehicle', 'var') || ~exist('ACData', 'var') || ~isfield(ACData, 'Mach')
    load('b777_data.mat', 'vehicle', 'ACData');
end
if ~exist('Tsim', 'var'),     Tsim = 120;          end
if ~exist('wind_NED', 'var'), wind_NED = [0; 0; 0]; end
if ~exist('beta0', 'var'),    beta0 = 0;           end
if ~exist('rfault', 'var')
    rfault = struct('type', 0, 't0', 0, 'A', 0, 'w', 0, 'value', 0);
end

rlim = deg2rad(vehicle.controls.delta_r_lim_deg);   % rudder limits for the fault block
if ~exist('dr_noise_sigma', 'var'), dr_noise_sigma = deg2rad(0.1); end   % rudder sensor noise, rms [rad]
Xe0 = [0 0 -ACData.h0];
lat_i = ACData.lat0;  lon_i = ACData.lon0;  href = 0;  rho_sl = 1.225;
Vb0 = ACData.U0*[cos(ACData.alphae)*cos(beta0), sin(beta0), sin(ACData.alphae)*cos(beta0)];
EulerAngle0    = [0, ACData.theta_e, 0];
RotationRates0 = [0, 0, 0];
