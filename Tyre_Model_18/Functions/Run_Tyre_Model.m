%% SUFST Tyre Model
% Main script for running and demonstrating the tyre model

clear;
clc;
close all;

% Project location
projectRoot = fileparts(mfilename('fullpath'));

%Add project folders
addpath(genpath(projectRoot));



%  COMBINED TYRE MODEL DEMONSTRATION


% Example tyre operating condition
Fz = 450;       % Vertical load [N]
SL = 0.10;      % Longitudinal slip ratio [-]
SA = 5;         % Slip angle [deg]

% Run combined tyre model
[Fx, Fy, utilisation] = tyreCombined_18(Fz, SL, SA);

% Display results

fprintf('\n--- Combined Tyre Model ---\n');
fprintf('Vertical load: %.1f N\n',Fz);
fprintf('Slip ratio: %.3f\n',SL);
fprintf('Slip angle: %.1f deg\n',SA);
fprintf('Fx: %.1f N\n',Fx);
fprintf('Fy: %.1f N\n',Fy);
fprintf('Utilisation: %.3f\n',utilisation);