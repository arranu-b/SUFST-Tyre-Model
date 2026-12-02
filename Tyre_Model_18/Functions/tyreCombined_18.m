function [Fx, Fy, utilisation] = tyreCombined_18(Fz, SL, SA)
% TYRECOMBINED_18
%
% Combined lateral + longitudinal tyre model
%
% INPUTS:
%   Fz = instantaneous vertical load [N]
%   SL = longitudinal slip ratio [-]
%   SA = slip angle [deg]
%
% OUTPUTS:
%   Fx          = combined longitudinal force [N]
%   Fy          = combined lateral force [N]
%   utilisation = friction ellipse utilisation [-]
%
% The function:
%   1. Loads the saved lateral Pacejka model
%   2. Calculates pure lateral force
%   3. Calculates pure longitudinal force
%   4. Applies a first-version friction ellipse
%
% Intended to be called independently for each of the four tyres.


%% ---------------------------------------------------------
%  1. LOAD SAVED LATERAL MODEL
% ----------------------------------------------------------

persistent qLat Fz0Lat

if isempty(qLat)

    latModel = load('PacejkaLateral_GlobalLoadModel.mat', 'qGlobal', 'Fz0');

    qLat   = latModel.qGlobal;
    Fz0Lat = latModel.Fz0;

end


%% ---------------------------------------------------------
%  2. UNLOADED TYRE
% ---------------------------------------------------------

if Fz <= 0

    Fx = 0;
    Fy = 0;
    utilisation = 0;

    return

end


%% ---------------------------------------------------------
%  3. PURE LATERAL FORCE
% ---------------------------------------------------------

alpha = deg2rad(SA);

% Original lateral force from fitted TTC model
FyRaw = loadDependentPacejka( qLat, alpha, Fz, Fz0Lat);

% Lateral force predicted by model at zero slip angle
FyOffset = loadDependentPacejka( qLat, 0, Fz, Fz0Lat);

% Zero-reference the force for vehicle simulation
FyPure = FyRaw - FyOffset;

%% ---------------------------------------------------------
%  4. PURE LONGITUDINAL FORCE
% ---------------------------------------------------------

FxPure = longitudinalTyre(SL, Fz);


%% 5. FIND MAXIMUM LONGITUDINAL FORCE AT CURRENT LOAD

SL_search = linspace(-0.20, 0.20, 300);

Fx_search = zeros(size(SL_search));

for i = 1:length(SL_search)
    Fx_search(i) = longitudinalTyre(SL_search(i), Fz);
end

FxMax = max(abs(Fx_search));


%% ---------------------------------------------------------
%  6. FIND MAXIMUM LATERAL FORCE AT CURRENT LOAD
% ---------------------------------------------------------

SA_search = linspace(-13, 13, 300);

% Pacejka requires slip angle in radians
alpha_search = deg2rad(SA_search);

% Calculate lateral force across slip-angle range
Fy_search_raw = loadDependentPacejka( qLat, alpha_search, Fz .* ones(size(alpha_search)), Fz0Lat);

% Apply same zero-reference correction
Fy_search = Fy_search_raw - FyOffset;

% Maximum available lateral force
FyMax = max(abs(Fy_search));
%% ---------------------------------------------------------
%  7. PROTECT AGAINST DIVISION BY ZERO
% ---------------------------------------------------------

FxMax = max(FxMax, 1e-6);
FyMax = max(FyMax, 1e-6);


%% ---------------------------------------------------------
%  8. FRICTION ELLIPSE UTILISATION
% ---------------------------------------------------------

utilisation = sqrt( (FxPure ./ FxMax).^2 + (FyPure ./ FyMax).^2 );


%% ---------------------------------------------------------
%  9. COMBINED-SLIP LIMIT
% ---------------------------------------------------------

if utilisation > 1

    scale = 1 / utilisation;

else

    scale = 1;

end


%% ---------------------------------------------------------
%  10. FINAL COMBINED FORCES
% ---------------------------------------------------------

Fx = FxPure * scale;

Fy = FyPure * scale;

end
