%% run_q2c_export.m
% Runs Q1 + Q2 through Q2(c), then writes showcase/public/data/mission.json
% Usage (batch):
%   matlab -batch "run('run_q2c_export.m')"

proj = fileparts(mfilename('fullpath'));
cd(proj);

set(0, 'DefaultFigureVisible', 'off');
warning('off', 'all');

fprintf('=== [1/3] Project_Q1 (controllers + models; several sims) ===\n');
tic;
run('Project_Q1.m');
fprintf('Q1 done in %.1f s\n', toc);

fprintf('=== [2/3] Project_Q2 through Q2(c) mission sim ===\n');
tic;
run('Project_Q2_upto_c.m');
fprintf('Q2(c) done in %.1f s\n', toc);

fprintf('=== [3/3] Export mission.json for showcase ===\n');
run('export_mission.m');

fprintf('Done. Refresh the showcase demo to load real Q2(c) data.\n');
