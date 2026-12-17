% DRONE_CONFIG  Simulation configuration for drone_6dof.slx (model InitFcn)
%
% Loads the drone data and sets the initial conditions from the trim in
% ACData. Unlike the 2025 A5 configuration this script does NOT clear the
% workspace, so controller gains computed beforehand are kept.
%
% Optional variables you may set before running the model:
%   Tsim      stop time [s]                       (default 180)
%   wind_NED  constant wind, NED axes [m/s] (3x1) (default zeros)
%   psi0      initial heading [rad]               (default 0, north)

if ~exist('vehicle', 'var') || ~exist('ACData', 'var')
    load('drone_data.mat', 'vehicle', 'ACData');
end
if ~exist('Tsim', 'var'),     Tsim = 180;          end
if ~exist('wind_NED', 'var'), wind_NED = [0; 0; 0]; end
if ~exist('psi0', 'var'),     psi0 = 0;            end

% initial position: NED, origin on the ground below the start point
Xe0 = [0 0 -ACData.h0];
lat_i = ACData.lat0;  lon_i = ACData.lon0;
href  = 0;                          % reference height for Flat Earth to LLA
rho_sl = 1.225;

% initial body velocity (no wind): airspeed along the trim angle of attack
Vb0 = [ACData.U0*cos(ACData.alphae), 0, ACData.U0*sin(ACData.alphae)];

% initial attitude and rates
EulerAngle0    = [0, ACData.theta_e, psi0];
RotationRates0 = [0, 0, 0];
