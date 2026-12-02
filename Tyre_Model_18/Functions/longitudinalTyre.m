function Fx = longitudinalTyre(SL, Fz)

% Load fitted longitudinal model once
persistent model

if isempty(model)

    % Find main project folder
    projectFolder = fileparts(fileparts(mfilename('fullpath')));

    % Locate fitted model
    modelPath = fullfile(projectFolder, ...
        'global_longitudinal_model_SL.mat');
    % Load model
    data = load(modelPath);
    model = data.globalLongModel;

end

% Extract fitted coefficients
p = model.p;
FZ_ref = model.FZ_ref;

% Normalised vertical load change
dfz = (Fz - FZ_ref) ./ FZ_ref;

% Load-dependent stiffness factor
B = p(1) + p(2).*dfz;

% Shape factor
C = p(3);

% Load-dependent friction coefficient
mu = p(4) + p(5).*dfz;

% Peak longitudinal force
D = mu .* Fz;

% Curvature factor
E = p(6);

% Longitudinal Magic Formula
Fx = D .* sin(C .* atan( ...
    B.*SL - E.*(B.*SL - atan(B.*SL)) ...
    ));

end