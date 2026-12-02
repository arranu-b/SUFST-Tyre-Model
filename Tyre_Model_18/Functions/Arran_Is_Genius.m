clear
clc
close all

%% =========================================================
%  STEP 1 - LOAD SI TTC DATA
%  =========================================================

% Find project folder
projectFolder = fileparts(fileparts(mfilename('fullpath')));

% Define data file
fileName = 'B1464run23.mat';

% Locate data file
filePath = fullfile(projectFolder, 'Data', fileName);

if ~isfile(filePath)
    error('Data file not found: %s',filePath)
end

load(filePath);


%% =========================================================
%  STEP 2 - EXTRACT DATA CHANNELS
%  =========================================================

SA_data = SA;              % Slip angle [deg]
FY_data = -FY;             % Lateral force [N]
FZ_data = abs(FZ);         % Vertical load [N]
IA_data = IA;              % Inclination angle [deg]


%% =========================================================
%  REMOVE INVALID MEASUREMENTS
%  =========================================================

validData = isfinite(SA_data) & isfinite(FY_data) & isfinite(FZ_data) & isfinite(IA_data);

SA_data = SA_data(validData);
FY_data = FY_data(validData);
FZ_data = FZ_data(validData);
IA_data = IA_data(validData);


%% =========================================================
%  DISPLAY DATASET INFORMATION
%  =========================================================

fprintf('\nSI TTC DATASET\n')
fprintf('File = %s\n',fileName)

fprintf('SA range = %.2f to %.2f deg\n',min(SA_data),max(SA_data))
fprintf('FY range = %.2f to %.2f N\n', min(FY_data),max(FY_data))
fprintf('FZ range = %.2f to %.2f N\n', min(FZ_data),max(FZ_data))
fprintf('IA range = %.2f to %.2f deg\n', min(IA_data),max(IA_data))


%% =========================================================
%  STEP 3 - PLOT COMPLETE RAW DATA
%  =========================================================

figure

scatter(SA_data, FY_data, 5, FZ_data, 'filled')
xlabel('Slip angle [deg]')
ylabel('Lateral force Fy [N]')
cb = colorbar;
ylabel(cb,'Vertical load Fz [N]')
title('Raw TTC Lateral Tyre Data')
xline(0,'k--','HandleVisibility','off')
yline(0,'k--','HandleVisibility','off')
grid on


%% =========================================================
%  STEP 4 - DEFINE VERTICAL-LOAD CASES
%  =========================================================

targetLoads = [220 450 650 900 1100 1200];    % N

% Non-overlapping load tolerances
loadTolerances = [25 35 40 50 50 40];         % N

numberOfLoads = length(targetLoads);

% Approximately zero inclination angle
targetIA = 0;                                  % deg
IA_tolerance = 0.1;                            % deg

% Slip-angle range
SA_limit = 13;                                 % deg

% Cleaning settings
binWidth = 0.25;                               % deg
minimumMeasurementsPerBin = 10;

edges = -SA_limit:binWidth:SA_limit;
centres = edges(1:end-1) + binWidth/2;


%% =========================================================
%  PREALLOCATE STORAGE
%  =========================================================

SA_clean_all = cell(numberOfLoads,1);
FY_clean_all = cell(numberOfLoads,1);
FZ_clean_all = cell(numberOfLoads,1);

meanFz_values = NaN(numberOfLoads,1);
minimumFz_values = NaN(numberOfLoads,1);
maximumFz_values = NaN(numberOfLoads,1);

SAmin_values = NaN(numberOfLoads,1);
SAmax_values = NaN(numberOfLoads,1);
SAspan_values = NaN(numberOfLoads,1);

sampleCounts = zeros(numberOfLoads,1);
cleanPointCounts = zeros(numberOfLoads,1);


%% =========================================================
%  STEP 5 - CLEAN EACH VERTICAL-LOAD CASE
%  =========================================================

for loadIndex = 1:numberOfLoads

    targetFz = targetLoads(loadIndex);
    Fz_tolerance = loadTolerances(loadIndex);

    fprintf('TARGET VERTICAL LOAD = %.0f N\n',targetFz)


    %% Select measurements

    mask = abs(FZ_data - targetFz) <= Fz_tolerance & abs(IA_data - targetIA) <= IA_tolerance & SA_data >= -SA_limit & SA_data <= SA_limit;

    SA_selected = SA_data(mask);
    FY_selected = FY_data(mask);
    FZ_selected = FZ_data(mask);

    sampleCounts(loadIndex) = length(SA_selected);


    if isempty(SA_selected)

        fprintf('No measurements found for this load.\n')
        continue
    end


    %% Record load information

    meanFz_values(loadIndex) = mean(FZ_selected);
    minimumFz_values(loadIndex) = min(FZ_selected);
    maximumFz_values(loadIndex) = max(FZ_selected);

    fprintf('Raw samples = %d\n',sampleCounts(loadIndex))

    fprintf('Fz range = %.2f to %.2f N\n', minimumFz_values(loadIndex), maximumFz_values(loadIndex))
    fprintf('Mean Fz = %.2f N\n', meanFz_values(loadIndex))
    fprintf('Raw SA range = %.2f to %.2f deg\n', (SA_selected), max(SA_selected))


    %% Bin data by slip angle

    SA_temp = NaN(length(centres),1);
    FY_temp = NaN(length(centres),1);
    FZ_temp = NaN(length(centres),1);

    for i = 1:length(centres)

        inBin = SA_selected >= edges(i) & SA_selected < edges(i+1);

        if sum(inBin) >= minimumMeasurementsPerBin
            SA_temp(i) = median(SA_selected(inBin));
            FY_temp(i) = median(FY_selected(inBin));
            FZ_temp(i) = median(FZ_selected(inBin));
        end
    end


    %% Remove empty bins

    validBins = isfinite(SA_temp) & isfinite(FY_temp) & isfinite(FZ_temp);

    SA_clean = SA_temp(validBins);
    FY_clean = FY_temp(validBins);
    FZ_clean = FZ_temp(validBins);

    SA_clean = SA_clean(:);
    FY_clean = FY_clean(:);
    FZ_clean = FZ_clean(:);

    SA_clean_all{loadIndex} = SA_clean;
    FY_clean_all{loadIndex} = FY_clean;
    FZ_clean_all{loadIndex} = FZ_clean;

    cleanPointCounts(loadIndex) = length(SA_clean);


    if isempty(SA_clean)
        fprintf('No valid cleaned bins were generated.\n')
        continue
    end


    %% Record slip-angle coverage

    SAmin_values(loadIndex) = min(SA_clean);
    SAmax_values(loadIndex) = max(SA_clean);

    SAspan_values(loadIndex) = SAmax_values(loadIndex) - SAmin_values(loadIndex);

    fprintf('Cleaned points = %d\n', cleanPointCounts(loadIndex))

    fprintf('Cleaned SA range = %.2f to %.2f deg\n', SAmin_values(loadIndex), SAmax_values(loadIndex))
    fprintf('Cleaned SA span = %.2f deg\n', SAspan_values(loadIndex))
end


%% =========================================================
%  STEP 6 - PLOT CLEANED EXPERIMENTAL CURVES
%  =========================================================

figure
hold on

for loadIndex = 1:numberOfLoads

    if isempty(SA_clean_all{loadIndex})
        continue
    end

    plot( SA_clean_all{loadIndex}, FY_clean_all{loadIndex}, '.', 'MarkerSize',12, 'DisplayName',sprintf( 'Target %.0f N, mean %.0f N', targetLoads(loadIndex), meanFz_values(loadIndex)));
end

xlabel('Slip angle [deg]')
ylabel('Lateral force Fy [N]')
title('Representative TTC Curves at Multiple Vertical Loads')
legend('Location','best')
grid on
xline(0,'k--','HandleVisibility','off')
yline(0,'k--','HandleVisibility','off')











%% =========================================================
%  STEP 7 - PLOT SLIP-ANGLE COVERAGE
%  =========================================================

figure
hold on

for loadIndex = 1:numberOfLoads

    if ~isfinite(SAmin_values(loadIndex))
        continue
    end

    plot([meanFz_values(loadIndex), meanFz_values(loadIndex)], [SAmin_values(loadIndex), SAmax_values(loadIndex)], 'o-', 'LineWidth',2, 'MarkerSize',7)
end

xlabel('Mean vertical load Fz [N]')
ylabel('Available slip-angle range [deg]')
title('Slip-Angle Coverage at Each Vertical Load')
yline(-10,'r--','-10 deg reference')
yline(10,'r--','+10 deg reference')
grid on


%% =========================================================
%  STEP 8 - COLLECT ALL CLEANED DATA
%  =========================================================

alpha_global = [];
Fz_global = [];
Fy_global = [];
weight_global = [];
group_global = [];
includedLoads = [];

for loadIndex = 1:numberOfLoads

    if isempty(SA_clean_all{loadIndex}) || isempty(FY_clean_all{loadIndex}) || isempty(FZ_clean_all{loadIndex})
        continue
    end

    SA_current = SA_clean_all{loadIndex}(:);
    FY_current = FY_clean_all{loadIndex}(:);
    FZ_current = FZ_clean_all{loadIndex}(:);

    validCurrent = isfinite(SA_current) & isfinite(FY_current) & isfinite(FZ_current);

    SA_current = SA_current(validCurrent);
    FY_current = FY_current(validCurrent);
    FZ_current = FZ_current(validCurrent);

    if length(SA_current) < 8
        continue
    end

    includedLoads(end+1,1) = loadIndex;

    alpha_global = [alpha_global; deg2rad(SA_current)];

    Fz_global = [Fz_global; FZ_current];

    Fy_global = [Fy_global; FY_current];

    group_global = [group_global; repmat(loadIndex,length(SA_current),1)];

    % Give each load case approximately equal influence.
    % Without this, the largest-force curves dominate the fit.
    forceScale = max(abs(FY_current));

    if forceScale < 1
        forceScale = 1;
    end

    weight_global = [
        weight_global
        repmat(1/forceScale,length(SA_current),1)
        ];

end

if isempty(alpha_global)
    error('No cleaned data was available for the global fit.')
end


%% =========================================================
%  STEP 9 - REFERENCE VERTICAL LOAD
%  =========================================================

Fz0 = median(Fz_global);

fprintf('\nGLOBAL LOAD-DEPENDENT FIT\n')
fprintf('Total fit points = %d\n',length(alpha_global))
fprintf('Reference Fz = %.2f N\n',Fz0)
fprintf('Number of included load groups = %d\n', length(includedLoads))


%% =========================================================
%  STEP 10 - DEFINE GLOBAL MODEL
%  =========================================================

% Global parameter vector:
%
% q(1)  = pCy1
% q(2)  = pDy1
% q(3)  = pDy2
% q(4)  = pEy1
% q(5)  = pEy2
% q(6)  = pKy1
% q(7)  = pKy2
% q(8)  = pHy1 [rad]
% q(9)  = pHy2 [rad]
% q(10) = pVy1
% q(11) = pVy2

globalResidual = @(q) weight_global .* (loadDependentPacejka(q, alpha_global, Fz_global, Fz0) - Fy_global);


%% =========================================================
%  STEP 11 - INITIAL GLOBAL PARAMETERS
%  =========================================================

q0 = [ ...
    1.30 ...                  % pCy1
    2.50 ...                  % pDy1
   -0.30 ...                  % pDy2
    0.00 ...                  % pEy1
    0.00 ...                  % pEy2
    20.0 ...                  % pKy1
    1.00 ...                  % pKy2
    deg2rad(-0.3) ...         % pHy1
    0.00 ...                  % pHy2
    0.02 ...                  % pVy1
    0.00];                    % pVy2


%% =========================================================
%  GLOBAL PARAMETER BOUNDS
%  =========================================================

lbGlobal = [ ...
    0.5 ...                   % pCy1
    0.5 ...                   % pDy1
   -3.0 ...                   % pDy2
   -5.0 ...                   % pEy1
   -5.0 ...                   % pEy2
    0.1 ...                   % pKy1
    0.05 ...                  % pKy2
    deg2rad(-2) ...           % pHy1
    deg2rad(-2) ...           % pHy2
   -0.5 ...                   % pVy1
   -0.5];                     % pVy2

ubGlobal = [ ...
    2.5 ...                   % pCy1
    5.0 ...                   % pDy1
    1.0 ...                   % pDy2
    1.0 ...                   % pEy1
    5.0 ...                   % pEy2
    100 ...                   % pKy1
    5.0 ...                   % pKy2
    deg2rad(2) ...            % pHy1
    deg2rad(2) ...            % pHy2
    0.5 ...                   % pVy1
    0.5];                     % pVy2


%% =========================================================
%  STEP 12 - RUN GLOBAL FIT
%  =========================================================

globalOptions = optimoptions('lsqnonlin','Display','iter','MaxFunctionEvaluations',50000,'MaxIterations',10000,'FunctionTolerance',1e-10, 'StepTolerance',1e-10);

[qGlobal,resnorm,globalResidualVector,exitflag,output] = lsqnonlin(globalResidual, q0, lbGlobal, ubGlobal, globalOptions);
 

%% =========================================================
%  PRINT GLOBAL PARAMETERS
%  =========================================================

fprintf('\nGLOBAL LOAD-DEPENDENT PARAMETERS\n')
fprintf('pCy1 = %.6f\n',qGlobal(1))
fprintf('pDy1 = %.6f\n',qGlobal(2))
fprintf('pDy2 = %.6f\n',qGlobal(3))
fprintf('pEy1 = %.6f\n',qGlobal(4))
fprintf('pEy2 = %.6f\n',qGlobal(5))
fprintf('pKy1 = %.6f\n',qGlobal(6))
fprintf('pKy2 = %.6f\n',qGlobal(7))
fprintf('pHy1 = %.6f deg\n', rad2deg(qGlobal(8)))
fprintf('pHy2 = %.6f deg\n', rad2deg(qGlobal(9)))
fprintf('pVy1 = %.6f\n',qGlobal(10))
fprintf('pVy2 = %.6f\n',qGlobal(11))
fprintf('\nExit flag = %d\n',exitflag)
fprintf('Iterations = %d\n',output.iterations)
fprintf('Weighted residual norm = %.6f\n',resnorm)


%% =========================================================
%  CHECK PARAMETERS AGAINST BOUNDS
%  =========================================================

boundTolerance = 1e-4;

atLowerBound = abs(qGlobal - lbGlobal) <= boundTolerance.*max(1,abs(lbGlobal));

atUpperBound = abs(qGlobal - ubGlobal) <= boundTolerance.*max(1,abs(ubGlobal));

if any(atLowerBound | atUpperBound)

    fprintf('\nWARNING: Global parameters at bounds:\n')

    parameterNames = { 'pCy1','pDy1','pDy2','pEy1','pEy2', pKy1','pKy2','pHy1','pHy2','pVy1','pVy2'};

    for parameterIndex = 1:length(qGlobal)

        if atLowerBound(parameterIndex)
            fprintf('%s is at its lower bound.\n', parameterNames{parameterIndex})
        end

        if atUpperBound(parameterIndex)
            fprintf('%s is at its upper bound.\n', parameterNames{parameterIndex})
        end
    end
end


%% =========================================================
%  STEP 13 - CHECK GLOBAL FIT AT EACH LOAD
%  =========================================================

globalRMSE = NaN(numberOfLoads,1);
globalR2 = NaN(numberOfLoads,1);

figure
hold on
colours = lines(numberOfLoads);
legendEntries = {};

for loadIndex = 1:numberOfLoads

    if isempty(SA_clean_all{loadIndex}) || isempty(FY_clean_all{loadIndex}) || isempty(FZ_clean_all{loadIndex})
        continue
    end

    SA_current = SA_clean_all{loadIndex}(:);
    FY_current = FY_clean_all{loadIndex}(:);
    FZ_current = FZ_clean_all{loadIndex}(:);

    alpha_current = deg2rad(SA_current);

    FY_pred_current = loadDependentPacejka(qGlobal,alpha_current,FZ_current,Fz0);
    residual_current = FY_current - FY_pred_current;

    globalRMSE(loadIndex) = sqrt(mean(residual_current.^2));

    SSE_current = sum(residual_current.^2);
    SST_current = sum((FY_current - mean(FY_current)).^2);

    if SST_current > 0

        globalR2(loadIndex) = 1 - SSE_current/SST_current;
    end

    fprintf('\nTarget load %.0f N, mean load %.1f N\n', targetLoads(loadIndex), meanFz_values(loadIndex))
    fprintf('Global RMSE = %.2f N\n', globalRMSE(loadIndex))
    fprintf('Global R^2 = %.6f\n', globalR2(loadIndex))


    %% Plot experimental points

    scatter(SA_current,FY_current,18,colours(loadIndex,:),'filled','HandleVisibility','off')


    %% Plot global model at mean load

    SA_plot_global = linspace(min( SA_current), max(SA_current),500);
    meanCurrentFz = mean(FZ_current);

    FY_plot_global = loadDependentPacejka(qGlobal, deg2rad(SA_plot_global(:)), meanCurrentFz.*ones(length(SA_plot_global),1), Fz0);

    plot( SA_plot_global, FY_plot_global, 'Color',colours(loadIndex,:), 'LineWidth',2, 'DisplayName',sprintf('Global model, Fz = %.0f N', meanCurrentFz));

    legendEntries{end+1} = sprintf('Global model, Fz = %.0f N', meanCurrentFz);
end

xlabel('Slip angle [deg]')
ylabel('Lateral force Fy [N]')
title('Global Load-Dependent Pacejka Fit')
legend('Location','best')
grid on
xline(0,'k--','HandleVisibility','off')
yline(0,'k--','HandleVisibility','off')


%% =========================================================
%  STEP 14 - CREATE GLOBAL RESULTS TABLE
%  =========================================================

globalResults = table(targetLoads(:), loadTolerances(:), meanFz_values, minimumFz_values, maximumFz_values, sampleCounts, cleanPointCounts, SAmin_values, SAmax_values, SAspan_values, globalRMSE, globalR2,'VariableNames',{'TargetFz_N','FzTolerance_N','MeanFz_N','MinimumFz_N','MaximumFz_N','RawSamples','CleanPoints','SAmin_deg','SAmax_deg','SAspan_deg','GlobalRMSE_N','GlobalR2'});
disp(globalResults)


%% =========================================================
%  STEP 15 - PLOT GLOBAL RESIDUALS
%  =========================================================

figure
hold on

for loadIndex = 1:numberOfLoads
    if isempty(SA_clean_all{loadIndex})
        continue
    end

    SA_current = SA_clean_all{loadIndex}(:);
    FY_current = FY_clean_all{loadIndex}(:);
    FZ_current = FZ_clean_all{loadIndex}(:);

    FY_pred_current = loadDependentPacejka(qGlobal, deg2rad(SA_current), FZ_current, Fz0);

    residual_current = FY_current - FY_pred_current;

    scatter(SA_current, residual_current, 24, colours(loadIndex,:),'filled', 'DisplayName',sprintf('Mean Fz = %.0f N',meanFz_values(loadIndex)));
end

xlabel('Slip angle [deg]')
ylabel('Global model residual [N]')
title('Global Pacejka Residuals')
legend('Location','best')
grid on
yline(0,'k--','HandleVisibility','off')


%% =========================================================
%  STEP 16 - PLOT PEAK FORCE AND FRICTION
%  =========================================================

Fz_plot = linspace(min(Fz_global), max(Fz_global), 500);
dfz_plot = (Fz_plot - Fz0)./Fz0;
muY_plot = qGlobal(2) + qGlobal(3).*dfz_plot;
D_plot = Fz_plot.*muY_plot;

figure

subplot(2,1,1)
plot(Fz_plot,D_plot,'LineWidth',2)
xlabel('Vertical load Fz [N]')
ylabel('Peak parameter D [N]')
title('Global Model Peak Lateral Force')
grid on


subplot(2,1,2)
plot(Fz_plot,muY_plot,'LineWidth',2)
xlabel('Vertical load Fz [N]')
ylabel('Effective lateral friction coefficient')
title('Global Model Load Sensitivity')
grid on



%% =========================================================
%  STEP 17 - SAVE GLOBAL MODEL
%  =========================================================


save('PacejkaLateral_GlobalLoadModel.mat', ...
    'qGlobal','Fz0','globalResults','globalRMSE', ...
    'targetLoads','loadTolerances','meanFz_values', ...
    'SA_clean_all','FY_clean_all','FZ_clean_all')
fprintf('\nGlobal model saved as:\n')
fprintf('PacejkaLateral_GlobalLoadModel.mat\n')


%% =========================================================
%  LOCAL FUNCTION - LOAD-DEPENDENT PACEJKA
%  =========================================================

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