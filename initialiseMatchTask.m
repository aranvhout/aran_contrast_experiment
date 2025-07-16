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
% k = keycode settings
c = config();
[g, d, t, s, k] = deal(c.g, c.d, c.t, c.s, c.k);

% Check if trial duration is valid
if mod(t.durTrial, g.scanFrequency)
    errordlg(sprintf('Trial duration (%3.2f s) MUST be an integer multiple of TR length (%3.2f s)', t.durTrial, g.scanFrequency), 'Timing Error')
    return;
end 


%% Generate BIDS-compatible filename (automatically, with manual override)
% Initialise the filename templates according to the BIDS standard.
fileHandler = BIDSFileHandler(g.rootSavepath, g.projectNameDefault, 'beh.mat');
fileHandler = fileHandler.findNextAvailableFilepath(g.nSessions, g.nRuns);

% Show dialogue, allow user to override default values
p = displayDialogue( ...
    "Experiment info", ...
    {"projectName", "subjectNumber", "sessionNumber", "runNumber"}, ...
    {"Project name:", "Subject number:", "Session number:", "Run number:"}, ...
    {g.projectNameDefault, fileHandler.subjectN, fileHandler.sessionN, fileHandler.runN},  ...
    g.showDialogue ...  % Skip actually displaying and use defaults if true
);

% Generate the filename for saving data
p.filename = fileHandler.genPath(suffix='beh.mat');  
if exist(p.filename, 'file') && g.showDialogue
    errordlg(sprintf('File %s already exists. Please choose a different filename.', p.filename), 'File Error')
    return;
end


%% Optionally, we just go straight to the feedback without doing anything
if g.onlyFeedback
    % Generate fake behavioral errors
    RT = 10;  % just a dummy value for now...
    if g.genFakeBehavErrors; behavErrors = fakeBehavErrors(deg2rad(10), 20, 4);
    else; behavErrors = []; end

    % Show feedback with fake data
    generateFeedback(fileHandler, g.nTrials, d.screenNumber, RT, d.pixTextSize, behavErrors)
    return
end


%% Open Screen
KbName('UnifyKeyNames'); % Provide a consistent mapping of keyCodes to key names on all operating systems
Screen('Preference', 'DefaultFontName', g.displayFont);
Screen('Preference', 'DefaultFontStyle', 1);  % Bold font
Screen('Preference', 'DefaultFontSize', d.pixTextSize);

[d.windowID, d.windowRect] = Screen('OpenWindow', d.screenNumber, g.bgColor); % Open grey screen

Screen('BlendFunction', d.windowID, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');
Screen('TextFont', d.windowID, g.displayFont);
Screen('TextSize', d.windowID, d.pixTextSize);

% Get gamma-corrected colour lookup table (CLUT) if exists, and load it
d.hardwareCLUT = loadScreenCalibration(d.CLUT, d.windowID);

% Hide cursor and turn off keyboard input to the MATLAB console (not anything else)
HideCursor;
ListenChar(2);


%% Call task script
try 
    % Setup eyetracker
    % Eyelink('Shutdown')
    eyetracker = Eyetracker(fileHandler.runN, d, g, g.eyetracking, fileHandler.genPath(suffix='eyetracker.edf'));
    eyetracker.initialize();  % Do this in two calls so that object can be aborted if error occurs

    % Run task, pass in window and all settings arguments
    runMatchTask(d.windowID, p, {g, d, t, s, k}, eyetracker, fileHandler);

catch expError
    disp({expError, expError.message, expError.stack});

    % Reload the original lookup table
    try
    if ~isnan(d.hardwareCLUT); Screen('LoadCLUT', d.windowID, d.hardwareCLUT); end
    catch error; disp('error caught')
    end

    % Abort eyetracking session if running
    eyetracker.abort();

    % Reset settings
    ShowCursor;
    Screen('Close'); Screen('CloseAll');
    if g.saveDebug; saveInFolder(fileHandler.genPath(suffix='debug.mat')); end
    ListenChar; ListenChar(0);
    rethrow(expError);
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