%% LONGITUDINAL TYRE MODEL USING SL
%
% Uses:
%   SL = slip ratio based on effective radius RE
%
% The TTC documentation states:
%   SL = 0 gives FX = 0
%
% This script:
%   1. Loads the longitudinal run
%   2. Cleans the data
%   3. Selects SA approximately 0 deg and IA approximately 0 deg
%   4. Separates the four load cases
%   5. Creates representative curves
%   6. Fits a bounded longitudinal Magic Formula
%   7. Checks effective and loaded radius
%
% Expected metric units:
%   FX, FZ  = N
%   SL      = dimensionless
%   SA, IA  = deg
%   V       = km/h
%   N       = rpm
%   RE, RL  = cm

clear;
clc;
close all;


%% 1. LOAD DATA

scriptFolder = fileparts(mfilename('fullpath'));

dataFile = fullfile(scriptFolder,'RawData_DriveBrakeTTC5_Matlab_SI','B1464run29.mat');
load(dataFile);


%% 2. CHECK REQUIRED CHANNELS

requiredChannels = {'SL','FX','FZ','SA','IA','RE','RL','V','N'};

for i = 1:length(requiredChannels)

    if ~exist(requiredChannels{i},'var')
       error('Required channel "%s" was not found.',requiredChannels{i});
    end

end

fprintf('\nAll required channels were found.\n');


%% 3. COPY RAW CHANNELS

% Copy the raw channels so the imported data is not overwritten.

SL_long = SL;
FX_long = FX;
FZ_long = FZ;
SA_long = SA;
IA_long = IA;

RE_long = RE;
RL_long = RL;
V_long  = V;
N_long  = N;


%% 4. REMOVE INVALID DATA

valid = isfinite(SL_long) & isfinite(FX_long) & isfinite(FZ_long) & isfinite(SA_long) & isfinite(IA_long) & isfinite(RE_long) & isfinite(RL_long) & isfinite(V_long)  & isfinite(N_long);

SL_long = SL_long(valid);
FX_long = FX_long(valid);
FZ_long = FZ_long(valid);
SA_long = SA_long(valid);
IA_long = IA_long(valid);

RE_long = RE_long(valid);
RL_long = RL_long(valid);
V_long  = V_long(valid);
N_long  = N_long(valid);


%% 5. BASIC DATASET CHECK

fprintf('LONGITUDINAL DATASET CHECK\n');
fprintf('Number of valid points = %d\n',length(SL_long));
fprintf('SL range = %.4f to %.4f\n',min(SL_long),max(SL_long));
fprintf('FX range = %.1f to %.1f N\n',min(FX_long),max(FX_long));
fprintf('FZ range = %.1f to %.1f N\n',min(FZ_long),max(FZ_long));
fprintf('SA range = %.2f to %.2f deg\n',min(SA_long),max(SA_long));
fprintf('IA range = %.2f to %.2f deg\n',min(IA_long),max(IA_long));
fprintf('RE range = %.3f to %.3f cm\n',min(RE_long),max(RE_long));
fprintf('RL range = %.3f to %.3f cm\n',min(RL_long),max(RL_long));
fprintf('V range = %.2f to %.2f km/h\n',min(V_long),max(V_long));
fprintf('N range = %.1f to %.1f rpm\n',min(N_long),max(N_long));


%% 6. RAW LONGITUDINAL DATA

figure;
scatter(SL_long,FX_long,8,-FZ_long,'filled');
grid on;
xlabel('Slip Ratio SL');
ylabel('Longitudinal Force F_x [N]');
title('Raw Longitudinal Data Using SL');
cb = colorbar;
cb.Label.String = 'Vertical Load |F_z| [N]';
colormap turbo;


%% 7. CHECK OPERATING CONDITIONS

figure;
tiledlayout(2,1);

nexttile;
scatter(SL_long,SA_long,8,-FZ_long,'filled');
grid on;
xlabel('Slip Ratio SL');
ylabel('Slip Angle [deg]');
title('Slip Angle During Longitudinal Run');
cb = colorbar;
cb.Label.String = '|F_z| [N]';

nexttile;
scatter(SL_long,IA_long,8,-FZ_long,'filled');
grid on;
xlabel('Slip Ratio SL');
ylabel('Inclination Angle [deg]');
title('Inclination Angle During Longitudinal Run');
cb = colorbar;
cb.Label.String = '|F_z| [N]';


%% 8. SELECT PURE LONGITUDINAL CONDITION

% Keep only:
%   SA approximately 0 deg
%   IA approximately 0 deg

SA_target = 0;
IA_target = 0;

SA_tol = 0.25;
IA_tol = 0.25;

pureMask = abs(SA_long - SA_target) <= SA_tol & abs(IA_long - IA_target) <= IA_tol;

SL_pure = SL_long(pureMask);
FX_pure = FX_long(pureMask);
FZ_pure = FZ_long(pureMask);
RE_pure = RE_long(pureMask);
RL_pure = RL_long(pureMask);
V_pure  = V_long(pureMask);
N_pure  = N_long(pureMask);

fprintf('PURE LONGITUDINAL SELECTION\n');
fprintf('SA target = %.1f +/- %.2f deg\n',SA_target,SA_tol);
fprintf('IA target = %.1f +/- %.2f deg\n',IA_target,IA_tol);
fprintf('Number of selected points = %d\n',length(SL_pure));
fprintf('SL range = %.4f to %.4f\n',min(SL_pure),max(SL_pure));
fprintf('FX range = %.1f to %.1f N\n',min(FX_pure),max(FX_pure));
fprintf('|FZ| range = %.1f to %.1f N\n',min(-FZ_pure),max(-FZ_pure));



%% 9. PLOT PURE LONGITUDINAL DATA

figure;

scatter(SL_pure,FX_pure,10,-FZ_pure,'filled');
grid on;
xlabel('Slip Ratio SL');
ylabel('Longitudinal Force F_x [N]');
title(['Pure Longitudinal Data: ','SA approximately 0 deg, IA approximately 0 deg']);
cb = colorbar;
cb.Label.String = 'Vertical Load |F_z| [N]';
colormap turbo;


%% 10. DEFINE NOMINAL LOAD CASES

% L9 schedule values are in lbf.
% Experimental FZ channel is metric, in N.

loads_lbf = [50 150 200 250];
lbf_to_N = 4.44822;
loads_N = loads_lbf .* lbf_to_N;

% Permitted deviation from each scheduled load.
FZ_tol = 50;  % N

fprintf('NOMINAL LOAD CASES\n');

for i = 1:length(loads_N)

    fprintf('%3.0f lbf = %.1f N\n',loads_lbf(i),loads_N(i));
end


%% 11. SEPARATE THE LOAD CASES

figure;
hold on;
grid on;
colors = lines(length(loads_N));
for i = 1:length(loads_N)
    targetFZ = loads_N(i);
    loadMask = abs((-FZ_pure) - targetFZ) <= FZ_tol;

    SL_this = SL_pure(loadMask);
    FX_this = FX_pure(loadMask);

    scatter(SL_this,FX_this,8,colors(i,:),'filled');

    fprintf('%3.0f lbf: %d selected points\n',loads_lbf(i),sum(loadMask));
end

xlabel('Slip Ratio SL');
ylabel('Longitudinal Force F_x [N]');
title('Pure Longitudinal Data Separated by Load');
legend('50 lbf','150 lbf','200 lbf','250 lbf', ...
       'Location','best');
hold off;


%% 12. CREATE REPRESENTATIVE CURVES

% Slip-ratio bin edges.
% The range is taken from the selected data so that no valid data
% is needlessly excluded.

SL_bin_width = 0.005;

SL_bin_min = floor(min(SL_pure)/SL_bin_width)*SL_bin_width;
SL_bin_max = ceil(max(SL_pure)/SL_bin_width)*SL_bin_width;

SL_bins = SL_bin_min:SL_bin_width:SL_bin_max;

% Require at least this many data points in a bin.
minimumPointsPerBin = 3;

% Storage for each load case.
SL_rep_all = cell(length(loads_N),1);
FX_rep_all = cell(length(loads_N),1);

FZ_rep_all = zeros(length(loads_N),1);
RE_rep_all = zeros(length(loads_N),1);
RL_rep_all = zeros(length(loads_N),1);

figure;
hold on;
grid on;

for i = 1:length(loads_N)
    targetFZ = loads_N(i);
    loadMask = abs((-FZ_pure) - targetFZ) <= FZ_tol;

    SL_this = SL_pure(loadMask);
    FX_this = FX_pure(loadMask);
    FZ_this = -FZ_pure(loadMask);

    RE_this = RE_pure(loadMask);
    RL_this = RL_pure(loadMask);

    SL_rep = [];
    FX_rep = [];

    for j = 1:length(SL_bins)-1

        inBin = SL_this >= SL_bins(j) & SL_this <  SL_bins(j+1);

        if sum(inBin) >= minimumPointsPerBin
            SL_rep(end+1,1) = mean(SL_this(inBin));
            FX_rep(end+1,1) = mean(FX_this(inBin));
        end
    end

    SL_rep_all{i} = SL_rep;
    FX_rep_all{i} = FX_rep;

    FZ_rep_all(i) = mean(FZ_this);
    RE_rep_all(i) = mean(RE_this);
    RL_rep_all(i) = mean(RL_this);

    plot(SL_rep,FX_rep,'LineWidth',2,'Color',colors(i,:));

    fprintf(['%3.0f lbf: %d representative points, ','mean FZ = %.1f N\n'],loads_lbf(i),length(SL_rep), FZ_rep_all(i));
end

xlabel('Slip Ratio SL');
ylabel('Longitudinal Force F_x [N]');
title('Representative Longitudinal Curves Using SL');
legend('50 lbf','150 lbf','200 lbf','250 lbf','Location','best');
hold off;


%% 13. CHECK THE ZERO-FORCE SLIP

SL_zero = NaN(length(loads_N),1);

for i = 1:length(loads_N)

    SL_curve = SL_rep_all{i};
    FX_curve = FX_rep_all{i};
    crossIdx = find(FX_curve(1:end-1).*FX_curve(2:end) <= 0);

    if isempty(crossIdx)
        fprintf('%d lbf: no FX = 0 crossing found.\n',loads_lbf(i));
        continue
    end

    possibleCrossings = NaN(length(crossIdx),1);

    for j = 1:length(crossIdx)
        k = crossIdx(j);
        SL1 = SL_curve(k);
        SL2 = SL_curve(k+1);
       
        FX1 = FX_curve(k);
        FX2 = FX_curve(k+1);

        if FX2 ~= FX1
            possibleCrossings(j) = SL1 + (0 - FX1)*(SL2 - SL1)/(FX2 - FX1);
        end
    end

    possibleCrossings = possibleCrossings(isfinite(possibleCrossings));

    if ~isempty(possibleCrossings)
        [~,closestIndex] = min(abs(possibleCrossings));
        SL_zero(i) = possibleCrossings(closestIndex);
    end
end

fprintf('MEASURED ZERO-FORCE SLIP USING SL\n');
fprintf('Load(lbf)     FZ(N)      SL at FX = 0\n');

for i = 1:length(loads_N)
    fprintf('%8.0f     %7.1f       %10.5f\n',loads_lbf(i),FZ_rep_all(i),SL_zero(i));
end

figure;
plot(FZ_rep_all,SL_zero,'o-','LineWidth',2, 'MarkerSize',8,'MarkerFaceColor',[0 0.4470 0.7410]);
grid on;
yline(0,'k--');
xlabel('Vertical Load |F_z| [N]');
ylabel('SL at F_x = 0');
title('Measured Zero-Force Slip Using SL');


%% 14. DEFINE LONGITUDINAL MAGIC FORMULA

% Parameter order:
% p(1) = B  stiffness factor
% p(2) = C  shape factor
% p(3) = D  peak factor [N]
% p(4) = E  curvature factor
% p(5) = Sh horizontal shift
% p(6) = Sv vertical shift [N]

pacejkaLong = @(p,SL_input) p(3).*sin(p(2).*atan(p(1).*(SL_input + p(5)) - p(4).*(p(1).*(SL_input + p(5)) - atan(p(1).*(SL_input + p(5)))))) + p(6);


%% 15. BOUNDED MAGIC FORMULA FIT

if exist('lsqcurvefit','file') ~= 2

    error(['lsqcurvefit was not found. ','The MATLAB Optimization Toolbox is required.']);
end

params_long = zeros(length(loads_N),6);
RMSE_long   = zeros(length(loads_N),1);

figure;
tiledlayout(2,2);

for i = 1:length(loads_N)
    SL_fit = SL_rep_all{i};
    FX_fit = FX_rep_all{i};
    peakFX = max(abs(FX_fit));

    % Initial parameter estimates.
    B0  = 15;
    C0  = 1.4;
    D0  = peakFX;
    E0  = 0;
    Sh0 = 0;
    Sv0 = 0;
    p0 = [B0 C0 D0 E0 Sh0 Sv0];

    % Parameter bounds.
    % Sh is kept close to zero because SL was constructed from
    % effective radius so that SL = 0 corresponds to FX = 0
    % A small range remains available to accommodate measurement
    % noise and minor asymmetry.

    lb = [ 1, 0.8, 0.7*peakFX, -2.0, -0.02, -250];        
    ub = [ 
        50, ...               % B
         2.0, ...             % C
         1.3*peakFX, ...      % D
         1.0, ...             % E
         0.02, ...            % Sh
         250];                % Sv

    options = optimoptions('lsqcurvefit','Display','off', 'MaxIterations',5000,'MaxFunctionEvaluations',20000);
    pFit = lsqcurvefit(pacejkaLong, p0, SL_fit, FX_fit, lb, ub, options);

    params_long(i,:) = pFit;
    FX_prediction = pacejkaLong(pFit,SL_fit);
    RMSE_long(i) = sqrt(mean((FX_prediction - FX_fit).^2));

    nexttile;
    hold on;
    grid on;

    scatter(SL_fit,FX_fit,25,'filled');
    SL_smooth = linspace( min(SL_fit), max(SL_fit), 500);
    FX_smooth = pacejkaLong(pFit,SL_smooth);
    plot(SL_smooth,FX_smooth, 'r-', 'LineWidth',2);
    xline(0,'k:');
    yline(0,'k:');
    xlabel('Slip Ratio SL');
    ylabel('Longitudinal Force F_x [N]');
    title(sprintf( '%d lbf | F_z = %.0f N | RMSE = %.1f N', loads_lbf(i), FZ_rep_all(i), RMSE_long(i)));
    legend('Representative data', 'Bounded Magic Formula', 'Location','best');
    hold off;
end


%% 16. PARAMETER SUMMARY

fprintf('SL-BASED LONGITUDINAL MAGIC FORMULA SUMMARY\n');
fprintf(['Load(lbf)   FZ(N)       B        C       D(N)', '     E        Sh       Sv(N)     RMSE\n']);

for i = 1:length(loads_N)

    fprintf('%8.0f %8.1f %8.3f %8.3f %10.1f %8.3f %9.5f %9.1f %9.1f\n', loads_lbf(i), FZ_rep_all(i), params_long(i,1), params_long(i,2), params_long(i,3), params_long(i,4), params_long(i,5), params_long(i,6), RMSE_long(i));
end


%% 17. EFFECTIVE AND LOADED RADIUS CHECK

% RE and RL are stored in centimeters in the metric dataset.

figure;
hold on;
grid on;

plot(FZ_rep_all,RE_rep_all, 'o-', 'LineWidth',2, 'MarkerSize',8);
plot(FZ_rep_all,RL_rep_all, 's-', 'LineWidth',2, 'MarkerSize',8);
xlabel('Vertical Load |F_z| [N]');
ylabel('Radius [cm]');
title('Effective and Loaded Radius vs Vertical Load');
legend('Effective radius RE', 'Loaded radius RL', 'Location','best');
hold off;


fprintf('RADIUS SUMMARY\n');
fprintf('Load(lbf)    FZ(N)      RE(cm)      RL(cm)\n');

for i = 1:length(loads_N)
    fprintf('%8.0f   %8.1f    %8.3f    %8.3f\n', loads_lbf(i), FZ_rep_all(i), RE_rep_all(i), RL_rep_all(i));
end


%% 18. SAVE FITTED MODEL DATA

modelData.Fz = FZ_rep_all;

modelData.B  = params_long(:,1);
modelData.C  = params_long(:,2);
modelData.D  = params_long(:,3);
modelData.E  = params_long(:,4);
modelData.Sh = params_long(:,5);
modelData.Sv = params_long(:,6);

modelData.RMSE = RMSE_long;

modelData.RE_cm = RE_rep_all;
modelData.RL_cm = RL_rep_all;

save('longitudinal_model_SL.mat','modelData');

fprintf('\nModel coefficients saved to:\n');
fprintf('longitudinal_model_SL.mat\n');



% LONGITUDINAL FRICTION COEFFICIENT vs SLIP RATIO


figure;
hold on;
grid on;
colors = lines(length(loads_N));

for i = 1:length(loads_N)
    % Representative slip and longitudinal force
    SL_this = SL_rep_all{i};
    FX_this = FX_rep_all{i};

    % Representative vertical load
    FZ_this = FZ_rep_all(i);

    % Longitudinal friction coefficient
    mu_x = FX_this ./ FZ_this;

    % Plot
    plot(SL_this, mu_x, 'LineWidth', 2, 'Color', colors(i,:));
end

xlabel('Slip Ratio SL');
ylabel('Longitudinal Friction Coefficient \mu_x = F_x/F_z');
title('Longitudinal Friction Coefficient vs Slip Ratio');
legend('50 lbf','150 lbf','200 lbf','250 lbf','Location','best');
xline(0,'k--','HandleVisibility','off');
yline(0,'k--','HandleVisibility','off');
hold off;




% 20. GLOBAL LOAD-DEPENDENT LONGITUDINAL MAGIC FORMULA
%     Fx = f(SL,Fz)


disp('GLOBAL LONGITUDINAL MODEL')

% Combine all representative curves into one dataset

SL_global = [];
FX_global = [];
FZ_global = [];

for i = 1:length(loads_N)

    SL_i = SL_rep_all{i}(:);
    FX_i = FX_rep_all{i}(:);

    % Representative Fz for this curve
    FZ_i = FZ_rep_all(i);

    SL_global = [SL_global; SL_i];
    FX_global = [FX_global; FX_i];
    FZ_global = [FZ_global; FZ_i .* ones(size(SL_i))];

end

% -------------------------------------------------------------
% Reference vertical load
% -------------------------------------------------------------

FZ_ref = mean(FZ_rep_all);

% Normalised change in vertical load
dfz_global = (FZ_global - FZ_ref) ./ FZ_ref;


% Load-dependent Magic Formula
%
% p(1) = B0
% p(2) = B1
% p(3) = C
% p(4) = mu0
% p(5) = mu1
% p(6) = E
%
% B  = B0 + B1*dfz
% mu = mu0 + mu1*dfz
% D  = mu*Fz

globalLongMF = @(p,X) ((p(4) + p(5).*X(:,2)) .* X(:,3)) .* sin(p(3) .* atan((p(1) + p(2).*X(:,2)) .* X(:,1) - p(6) .* ((p(1) + p(2).*X(:,2)) .* X(:,1) - atan((p(1) + p(2).*X(:,2)) .* X(:,1)))));


% Input matrix
%
% column 1 = SL
% column 2 = normalised load change dfz
% column 3 = Fz

X_global = [SL_global, dfz_global, FZ_global];


% -------------------------------------------------------------
% Initial guesses
% -------------------------------------------------------------

p0_global = [ 18 , -3 , 1.3 , 2.3 , -0.5 , -0.5];       


% -------------------------------------------------------------
% Parameter bounds
% -------------------------------------------------------------

lb_global = [1 , -20 , 0.5 , 0.5 , -2 , -1];

ub_global = [ ...
    40 ...       % B0
    20 ...       % B1
     2 ...       % C
     4 ...       % mu0
     1 ...       % mu1
     1];


% -------------------------------------------------------------
% Fit model
% -------------------------------------------------------------

options_global = optimoptions('lsqcurvefit', 'Display','off', 'MaxFunctionEvaluations',20000, 'MaxIterations',5000);

p_global = lsqcurvefit(globalLongMF,p0_global,X_global,FX_global,lb_global,ub_global,options_global);


% -------------------------------------------------------------
% Display fitted coefficients
% -------------------------------------------------------------

fprintf('\nGLOBAL LONGITUDINAL COEFFICIENTS\n')
fprintf('B0   = %.5f\n',p_global(1))
fprintf('B1   = %.5f\n',p_global(2))
fprintf('C    = %.5f\n',p_global(3))
fprintf('mu0  = %.5f\n',p_global(4))
fprintf('mu1  = %.5f\n',p_global(5))
fprintf('E    = %.5f\n',p_global(6))


% -------------------------------------------------------------
% Calculate overall RMSE
% -------------------------------------------------------------

FX_global_prediction = globalLongMF(p_global,X_global);
RMSE_global = sqrt(mean((FX_global - FX_global_prediction).^2));
fprintf('\nGlobal RMSE = %.2f N\n',RMSE_global);

% -------------------------------------------------------------
% Plot representative data against global model
% -------------------------------------------------------------

figure;
hold on;
grid on;
colors = lines(length(loads_N));
SL_plot = linspace(-0.23,0.21,500)';

for i = 1:length(loads_N)
    FZ_plot = FZ_rep_all(i);
    dfz_plot = (FZ_plot - FZ_ref) ./ FZ_ref;

    X_plot = [SL_plot, dfz_plot .* ones(size(SL_plot)), FZ_plot .* ones(size(SL_plot))];

    FX_model_plot = globalLongMF(p_global,X_plot);

    % Experimental representative curve
    plot(SL_rep_all{i},FX_rep_all{i}, '-', 'Color',colors(i,:), 'LineWidth',2);

    % Global model prediction
    plot(SL_plot,FX_model_plot, '--', 'Color',colors(i,:), 'LineWidth',2);
end

xlabel('Slip Ratio SL');
ylabel('Longitudinal Force F_x [N]');
title('Global Load-Dependent Longitudinal Magic Formula');
xline(0,'k--','HandleVisibility','off');
yline(0,'k--','HandleVisibility','off');
legend( '50 lbf data','50 lbf model', '150 lbf data','150 lbf model', '200 lbf data','200 lbf model', '250 lbf data','250 lbf model','Location','best');
hold off;

% -------------------------------------------------------------
% Save model
% -------------------------------------------------------------

globalLongModel.p = p_global;
globalLongModel.FZ_ref = FZ_ref;
globalLongModel.RMSE = RMSE_global;

save('global_longitudinal_model_SL.mat','globalLongModel');
disp('Global longitudinal model saved to:')
disp('global_longitudinal_model_SL.mat')