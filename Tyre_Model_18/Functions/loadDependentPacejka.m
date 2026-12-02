function Fy = loadDependentPacejka(q,alpha,Fz,Fz0)

% Force all inputs into column vectors
alpha = alpha(:);
Fz = Fz(:);

% Normalised vertical-load change
dfz = (Fz - Fz0)./Fz0;

% Shape factor
C = q(1);

% Load-sensitive friction coefficient
muY = q(2) + q(3).*dfz;

% Peak lateral force
D = Fz.*muY;

% Curvature factor
E = q(4) + q(5).*dfz;

% Load-dependent cornering stiffness
K = q(6).*Fz0.*sin(2.*atan(Fz./(q(7).*Fz0)));

% Stiffness factor
B = K./(C.*D + eps);

% Horizontal shift
Sh = q(8) + q(9).*dfz;

% Vertical shift
Sv = Fz.*(q(10) + q(11).*dfz);

% Shifted slip angle
alphaShifted = alpha + Sh;

% Load-dependent Magic Formula
Fy = ...
    D.*sin( ...
    C.*atan( ...
    B.*alphaShifted - ...
    E.*( ...
    B.*alphaShifted - ...
    atan(B.*alphaShifted) ...
    ))) + Sv;

end