function initialiseMatchTask()
%% SET TASK PARAMETERS AND CALL FUNCTION TO START THE TASK ITSELF
% Load in helper packages from folders
addpath(genpath('helpers'))
beep off  % turn off annoying MATLAB error noise
close all

% Load initial variables from config file
% g = general settings
% d = display settings
% t = trial timing settings
% s = stimulus settings
% pix = pixel values (derived from degree settings)
% k = keycode settings
% conf = confidence settings
c = config();
[g, d, t, s, pix, k, conf] = deal(c.g, c.d, c.t, c.s, c.pix, c.k, c.conf);

% Check if trial duration is valid
if mod(t.durTrial, g.scanFrequency)
    errordlg(sprintf('Trial duration (%3.2f s) MUST be an integer multiple of TR length (%3.2f s)', t.durTrial, g.scanFrequency), 'Timing Error')
    return;
end 


%% Generate BIDS-compatible filename (automatically, with manual override)
% Initialise the filename templates according to the BIDS standard.
fileHandler = BIDSFileHandler(g.rootSavepath, 'match', g.projectNameDefault, 'match.mat');

% Show dialogue if enabled in config, allowing user to override default values
if g.showDialogue
    defaultSubjectN = max(1, fileHandler.subjectN -1);  % default to previous subject if exists
    p = displayDialogue( ...
        "Experiment info", ...
        {"New subject?", "newSub", false}, ...
        {"Subject number:", "subN", defaultSubjectN}, ...
        {"New session?", "newSes", true} ...
    );

    if p.newSub; fileHandler = fileHandler.newSubject();
    else; fileHandler.subjectN = p.subN; fileHandler = fileHandler.newSession(); end
    if ~p.newSes; fileHandler.sessionN = max(1, fileHandler.sessionN - 1); end
end

%% Assign screen settings and load the screen
KbName('UnifyKeyNames'); % Provide a consistent mapping of keyCodes to key names on all operating systems
Screen('Preference', 'DefaultFontName', g.displayFont);
Screen('Preference', 'DefaultFontStyle', 1);  % Bold font
Screen('Preference', 'DefaultFontSize', pix.textSize);
Screen('Preference', 'Verbosity', 2);  % 0 = no info, 1 = errors only, 2 = warnings, 3 = info

% Open screen
[d.windowID, d.windowRect] = Screen('OpenWindow', d.screenNumber, g.bgColor);

% Specify alpha blending 'functions' allowing for transparent objects to be superimposed
Screen('BlendFunction', d.windowID, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');

% Set text properties for the screen
Screen('TextFont', d.windowID, g.displayFont);
Screen('TextSize', d.windowID, pix.textSize);

% Get gamma-corrected colour lookup table (CLUT) if exists, and load it
d.hardwareCLUT = loadScreenCalibration(d.CLUT, d.windowID);

% Hide cursor and turn off keyboard input to the MATLAB console (not anything else)
HideCursor;
ListenChar(2);


%% OPTIONALLY display feedback directly (for debugging purposes)
if g.onlyFeedback
    % Generate fake behavioral errors
    RT = 10;  % just a dummy value for now...
    if g.genFakeBehavErrors; behavErrors = fakeBehavErrors(deg2rad(10), 20, 4);
    else; behavErrors = []; end

    % Show feedback with fake data
    try
        figImage = generateFeedback(d.screenDimPx, fileHandler, g.nTrialsInRun, RT, pix.textSize, behavErrors);
        figTexture = Screen('MakeTexture', d.windowID, figImage);
        Screen('DrawTexture', d.windowID, figTexture, [], [0 0 d.screenDimPx]);
        Screen('Flip', d.windowID);

    catch feedbackError; gracefulQuit(feedbackError);
    end

    while true; if getKey(); break; end; end
    gracefulQuit();
    return
end


%% Initialise eyetracker (if enabled)
targetOffsetPx = round(s.ETCalibTargetOffset * d.pixPerDeg);  % Offset for calibration targets in pixels
eyetracker = Eyetracker(g.eyetracking, g.bgColor, d.windowID, d.screenDimPx, targetOffsetPx);


%% Figure out which reward thresholds to use from the 2AFC analysis
% Generate a run table handling the reward thresholds for each run
% Have blocks of 4 (with 2 of each reward threshold) but randomise the order of runs within blocks
runTablePath = fileHandler.genSubjectPath(suffix='matchRunTable.csv');

if isnumeric(g.RToverride)  % skip loop if we have an RT override
elseif exist(runTablePath, 'file')
    gRunTable = readtable(runTablePath);
else
    % If the run table does not exist, we generate it from the 2AFC results
    filepath = fileHandler.genSubjectPath(suffix=g.fit2AFCSuffix);
    responseSigma = load(filepath, 'sigma').sigma;

    % Infer internal sigma from the 2AFC results
    internalSigma = responseSigma / sqrt(2);

    % Infer reward thresholds from the internal sigma
    % self.r_t = avg_sigma_0 / avg_alpha_0
    avgAlphaStars = [1/sqrt(6), 1];
    multiplicationFactor = 1;
    predictedAlpha0s = avgAlphaStars * multiplicationFactor;

    rewardThresholds = internalSigma ./ predictedAlpha0s;
    if any(rewardThresholds < 0) || any(rewardThresholds > 90)
        error('Illegal value for reward thresholds: %s', mat2str(rewardThresholds));
    end
    gRunTable = table();
    gRunTable.runN = (1:g.nRuns)';
    
    % Create a matrix where each column contains two of each reward threshold, to shuffle
    % Note nRuns must be divisible by 4
    RTs = repelem(repmat(rewardThresholds(:), 1, g.nRuns/4), 2, 1);
    for i = 1:size(RTs, 2); RTs(:, i) = RTs(randperm(size(RTs, 1)), i); end  % shuffle each column
    gRunTable.rewardThreshold = RTs(:);  % concat columns into longform
    
    % Set first block to alternate reward thresholds with counterbalanced starting RTs
    % Note we're locked into 2 RTs with the current logic
    firstBlock = [1; 2; 1; 2];
    startingRTIdx = mod(fileHandler.subjectN-1, 2) + 1;
    if startingRTIdx == 2; firstBlock = flip(firstBlock); end  % flip if even subject number
    gRunTable.rewardThreshold(1:4) = rewardThresholds(firstBlock);

    if ~exist(fileparts(runTablePath), 'dir'); mkdir(fileparts(runTablePath)); end
    writetable(gRunTable, runTablePath);
end


%% Initialise each match run
while fileHandler.trueRunN < max(g.nRuns)  
    fileHandler = fileHandler.findNextAvailableRun();

    try
        % Get reward threshold for this run
        if g.RToverride; RT = g.RToverride;
        else; RT = gRunTable.rewardThreshold(gRunTable.runN == fileHandler.trueRunN); end

        runMatchTask({g, d, t, s, pix, k, conf}, eyetracker, fileHandler, RT, fileHandler.trueRunN);

    catch expError; gracefulQuit(expError);
    end
end
gracefulQuit();

function gracefulQuit(expError)
    % Display any error that was passed
    hasError = exist('expError', 'var') && ~isempty(expError);
    if hasError; disp({expError, expError.message, expError.stack}); end

    % Reload the original lookup table
    try
        if ~isnan(d.hardwareCLUT); Screen('LoadCLUT', d.windowID, d.hardwareCLUT); end
    catch lookupError; disp('Error when reloading original CLUT!')
    end

    % Abort eyetracking session if running
    if exist('eyetracker','var'); eyetracker.shutdown(); end

    % Reset settings
    ShowCursor;
    Screen('Close'); Screen('CloseAll');
    if g.saveDebug; saveInFolder(fileHandler.genPath(suffix='debug.mat')); end
    ListenChar; ListenChar(0);

    % Rethrow any error that occurred
    if hasError; rethrow(expError); end
end

end


%% SUPPORTING FUNCTIONS
function behavErrors = fakeBehavErrors(sigma, nTrials, nRuns)
    % Sample from the normal distribution
    behavErrors = nrmrnd(0, sigma, [nTrials, nRuns]);
    behavErrors = max(min(rad2deg(behavErrors), 90), -90);  % limit to the range [-90, 90]
end

function nrmmatrix = nrmrnd(mu, sigma, size)
    nrmmatrix = mu+sigma*randn(size);
end