%% SET TASK PARAMETERS AND CALL FUNCTION TO START THE TASK ITSELF
function analyseStaircase

% Load in helper packages from folders
addpath(genpath('helpers'))
beep off    % turn off annoying MATLAB error noise
close all   % close existin open plots

% Load initial variables from config file
% g = general settings
% d = display settings
% t = trial timing settings
% s = stimulus settings
% k = keycode settings
c = config();
[g, d, t, s, k] = deal(c.g, c.d, c.t, c.s, c.k);

% Initialise the filename templates according to the BIDS standard.
sesN = 1; runN = 5;
fileHandler = BIDSFileHandler(g.rootSavepath, g.projectNameDefault, 'stair.mat');
path = fileHandler.genPath(runN=runN, sessionN=sesN);
tInfo = load(path).tInfo;

% Calculate correct and remove trials with no response
tInfo = tInfo(~isnan(tInfo.resp), :);
tInfo.correct = tInfo.resp == tInfo.expResponse;
tInfo.correct

% Calculate percentage correct for each contrast level
% nCon levels = unique values in tInfo.contrast
conLvls = unique(tInfo.stimContrast);
sumStats = grpstats(tInfo, 'stimContrast', 'sum', 'DataVars', 'correct');
meanStats = grpstats(tInfo, 'stimContrast', 'mean', 'DataVars', 'correct');

% Run minimisation
mu = 0.01; sigma = 0.01;
x0 = [mu; sigma];  % starting parameters to minimise
lb = [0, 0];  % lower bounds for mu and sigma
n = sumStats.GroupCount;  k = sumStats.sum_correct;  % need to be in workspace for minimisation to work, annoyingly no way to pass

% Call our fmincon function
% Include anonymous wrapper function so we can pass fixed variables along with params
fminVals = fmincon(@(params) nllGaussianCDF(params, conLvls, n, k), x0, [], [], [], [], lb);

% Plot our minimised CDF
xBuffer = 0.02;
xValsPlot = linspace(-xBuffer, max(conLvls)+xBuffer, 100);
yValsPlot = 0.5 + 0.5*normcdf((xValsPlot-fminVals(1))/fminVals(2));

figure; hold on;
plot(meanStats.stimContrast, meanStats.mean_correct, 'o', 'MarkerSize', 10, 'LineWidth', 2);
plot(xValsPlot, yValsPlot, 'r-', 'LineWidth', 2);

% Plot the actual data
plot(tInfo.stimContrast, tInfo.correct, 'o', 'MarkerSize', 10, 'LineWidth', 2);


%% Now we want to convert this Gaussian CDF into our likelihood function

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
