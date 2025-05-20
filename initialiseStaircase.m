%% SET TASK PARAMETERS AND CALL FUNCTION TO START THE TASK ITSELF
function initialiseStaircase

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


%% INITIALISE EXTRA VARIABLES FOR STAIRCASING
st = table();
st.contrastLims = {0, 0};    % 0.02 Lowest and highest contrast levels for the Gabor stimulus
st.nConLvls = 1;                   % Number of contrast levels for the Gabor stimulus
st.nTrialsPerLvl = 4;             % Number of trials per contrast level (must be /4)
st.refOri = -90;                   % Reference orientation for the Gabor stimulus (deg)
st.deltaOri = 1;                   % Orientation difference for the Gabor stimulus (deg)
st.showIntroScreen = true;         % Show the intro screen (true) or skip it (false)

% Timing variables
st.tDurPreFix = 1;                 % separate from timing table because it's only once per run
tt = table();
stimTime = 1;

tt.flash = 0.1;
tt.intro = 0;
tt.ref = stimTime;
tt.delay = 0.5;
tt.probe = stimTime;
tt.flash2 = 0.1;
tt.resp = 0.6;
tt.ITI = 0.2;


%% Generate BIDS-compatible filename (automatically, with manual override)
% Initialise the filename templates according to the BIDS standard.
fileHandler = BIDSFileHandler(g.rootSavepath, g.projectNameDefault, 'stair.mat');
fileHandler = fileHandler.findNextAvailableFilepath(g.nSessions, g.nRuns);  % we can call genpath for correct path
% TODO: maybe assign g.filepath and eyetracker path here so they're set once? Would make it easier to change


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
    eyetracker = Eyetracker(fileHandler.runN, d, g, g.eyetracking, fileHandler.genPath(suffix='eyetracker.edf'));
    eyetracker.initialize();  % Do this in two calls so that object can be aborted if error occurs

    eyetracker.eyetracking = false;  % Disable eyetracking for staircasing
    runStaircase({g, d, t, s, k}, eyetracker, fileHandler, tt, st);
    endExperiment(eyetracker);
    return;

catch expError
    disp(expError); disp(expError.message); disp(expError.stack);
    endExperiment(eyetracker);
    rethrow(expError);
end

end

function endExperiment(eyetracker)
    % Reload the original lookup table
    try if ~isnan(d.hardwareCLUT); Screen('LoadCLUT', d.windowID, d.hardwareCLUT); end
    catch error; end

    % Abort eyetracking session if running
    eyetracker.abort();

    % Reset settings
    ShowCursor;
    Screen('Close'); Screen('CloseAll');
    if g.saveDebug; saveInFolder(fileHandler.genPath('debug.mat')); end
    ListenChar; ListenChar(0);
end