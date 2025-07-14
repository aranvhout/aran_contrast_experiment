%% SET TASK PARAMETERS AND CALL FUNCTION TO START THE TASK ITSELF
function analyseStaircase

% Load in helper packages from folders
addpath(genpath('helpers'))
beep off    % turn off annoying MATLAB error noise
close all   % close existin open plots

% Load initial variables from config file:
% g(eneral), d(isplay), t(rial timing), s(timulus), k(eycode)
c = config(); [g, d, t, s, k] = deal(c.g, c.d, c.t, c.s, c.k);


%% ASSIGN MANUAL VARIABLES
ppN = 1;
runN = 5;
sesN = 1;

% Fmin variables
initialParamVals = [0.01; 0.01];  % starting mu and sigma for fmincon

% Plotting variables
xBuffer = 0.02;  % amount of x-axis past data bounds to show in plot
nXVals = 100;  % number of x-values to plot
markerSize = 100; % size of scatter plot markers

%% LOAD DATA
fileHandler = BIDSFileHandler(g.rootSavepath, g.projectNameDefault, 'stair.mat');
path = fileHandler.genPath(subjectN=ppN, runN=runN, sessionN=sesN);
tInfo = load(path).tInfo;


%% PREPROCESS DATA
% Calculate correct and remove trials with no response
tInfo = tInfo(~isnan(tInfo.resp), :);
tInfo.correct = tInfo.resp == tInfo.expResponse;

% Calculate percentage correct for each contrast level
% nCon levels = unique values in tInfo.contrast
conLvls = unique(tInfo.stimContrast);
groupStats = grpstats(tInfo, 'stimContrast', ["sum", "mean"], DataVars='correct');


%% RUN MINIMISATION
lb = [0, 0];  % lower bounds for mu and sigma
n = groupStats.GroupCount; k = groupStats.sum_correct;

% Call fmin function with anonymous wrapper so we can pass fixed variables along with params
[params] = fmincon(@(params) nllGaussianCDF(params, conLvls, n, k), initialParamVals, [], [], [], [], lb);
[mu, sigma] = matsplit(params)


%% Export data to a .mat file
writetable(tInfo(:, {'stimContrast', 'correct'}), 'data/staircase.csv')


%% PLOT THE FIGURE
figure; hold on;

% Plot the minimised CDF
xValsPlot = linspace(-xBuffer, max(conLvls)+xBuffer, nXVals);
yValsPlot = 0.5 + 0.5*normcdf((xValsPlot-mu)/sigma);  % Transpose this to match the min function
plot(xValsPlot, yValsPlot, '-', ...
    LineWidth=2 ...
);

% Plot the actual data points at 0 and 1, with x-jitter
barWidth = conLvls(2) - conLvls(1);
jitteredX = (barWidth/3) * (rand(size(tInfo.stimContrast)) - 0.5) + tInfo.stimContrast;
scatter(jitteredX, tInfo.correct, markerSize, "*", ...
    MarkerEdgeAlpha=0.5, ...
    MarkerEdgeColor=[0.5 0.5 0.5] ...
);
scatter(groupStats.stimContrast, groupStats.mean_correct, markerSize, "filled", ...
    MarkerFaceAlpha=1, ...
    MarkerFaceColor=[0.2 0.2 0.2] ...
);


% Plot the actual data
% plot(tInfo.stimContrast, tInfo.correct, 'o', 'MarkerSize', 10, 'LineWidth', 2);

end

function likelihood = nllGaussianCDF(params, xVals, n, k)
    [mu, sigma] = matsplit(params);

    % Generate CDF, assuming guess rate of 0.5 and lapse rate of 0
    cdf = 0.5 + 0.5*normcdf((xVals-mu)/sigma);
    if ~isequal(length(cdf), length(n), length(k)); error('cdf, n, and k must be the same length'); end

    function likelihood = binomialMLE(p, n, k)
        % Calculate the likelihood of observing k successes in n trials under a binomial model
        nck = nchoosek(n, k); r = n-k;
        likelihood = nck * p^k * (1-p)^r;
    end

    % Calculate the nll of observing data at a range of points under a Gaussian CDF
    nLvl = length(cdf);

    likelihood = zeros(1, nLvl);
    for i = 1:nLvl; likelihood(i) = -log(binomialMLE(cdf(i), n(i), k(i))); end
    likelihood = sum(likelihood);
end
