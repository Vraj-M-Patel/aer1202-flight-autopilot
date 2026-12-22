%% reexport_mission_from_mat.m
% Load saved Q2(c) workspace and rewrite showcase/public/data/mission.json
proj = fileparts(mfilename('fullpath'));
cd(proj);
S = load('q2c_out.mat');
out = S.out;
WP = S.WP;
h0 = S.h0;
run('export_mission.m');
