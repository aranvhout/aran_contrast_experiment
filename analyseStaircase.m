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
sesN = 1; runN = 2;
fileHandler = BIDSFileHandler(g.rootSavepath, g.projectNameDefault, 'stair.mat');
path = fileHandler.genPath(runN=runN, sessionN=sesN);
tInfo = load(path).tInfo;
fileHandler.genPath()

% Calculate percentage correct for each contrast level
% nCon levels = unique values in tInfo.contrast
conLvls = unique(tInfo.stimContrast); nConLvls = length(conLvls);
meanCorrect = grpstats(tInfo, 'stimContrast', 'mean', 'DataVars', 'correct');
meanCorrect = meanCorrect.mean_correct;

plot(conLvls, meanCorrect, 'o-')

