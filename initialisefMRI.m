% Load each run according to the protocol.
% Just have a runs list, have a .json file that loops through, and then call scripts according to the run 
% Either practice, funcLocaliser, or matchTask

function initialisefMRI(subN, sesN)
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

% HARDCODE FOR NOW
d.screenNumber = 0


%% Confirm valid trial duration according to TR
if mod(t.durTrial, g.scanFrequency)
    errordlg(sprintf('Trial duration (%3.2f s) MUST be an integer multiple of TR length (%3.2f s)', t.durTrial, g.scanFrequency), 'Timing Error')
    return;
end 


%% Generate BIDS-compatible filename (automatically, with manual override)
% Initialise the filename templates according to the BIDS standard.
% This includes a filehandler for the match task and for the functional localiser (no practice for now...)
% fileHandler = BIDSFileHandler(g.rootSavepath, g.projectName, g.taskNameMatch, g.behSuffix);
% if g.showDialogue && ~g.onlyFeedback; fileHandler = fileHandler.initialiseSession(); end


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
HideCursor;  % TODO doesn't currently work I think? 
ListenChar(2);


%% CREATE STIMULI TEXTURES THAT ONLY NEED TO EXIST ONCE AND ASSIGN TO STRUCT
stimuli = struct();
[stimuli.fix.BB, stimuli.fix.texture] = createFixation(d.windowID, pix.fixRad, 3, s.fixTexScaling);
stimuli.gabor = GaborHandler(pix.stimOuterRad, pix.stimInnerRad, pix.stimFadeRange);

% Pass in screen parameters
funcLocFilepath = BIDSFHRevised(g.rootSavepath, g.projectName, subN, "match").genPath(sesN=sesN, suffix="funcLoc.mat");
try
    % Don't pass trigger key for now, instead will use response key as default for trigger
    runFunctionalLocaliser( ...
        stimuli = stimuli, ...
        windowID = d.windowID, ...
        pixelsPerDegree = d.pixPerDeg, ...
        responseKey = d.clockwiseKey, ...
        quitKeyCode = k.quitKeyCode, ...
        savePath = funcLocFilepath ...
    );
catch expError
    gracefulQuit(expError);
end
return;

%% Read in the pp data .json file if it exists
% Read pp data into memory, or else define as struct
% BIDSFHRevised(g.rootSavepath, g.projectName).genPath(depth=2, suffix="participant.json")
% participantPath = fileHandler.genPath(depth=2, suffix="participant.json");
% if isfile(participantPath)
%     fid = fopen(participantPath,'r');
%     raw = fread(fid, inf, '*char')';
%     fclose(fid);
%     ppData = jsondecode(raw);
% else
%     ppData = struct();
%     ppData.currentRun = 1;
% end

%% Read in session state and session data
statefile = BIDSFHRevised(g.rootSavepath, g.projectName, subN, sesN).genPath(depth=3, suffix="sessionState.mat", includeTask=false);
if isfile(statefile)
    S = load(statefile);   % load into struct
else
    S = struct();          % create empty struct
    S.currentRunIDX = 1;    % initialise index
end

% % update field
% S.current_index = S.current_index + 1;

% % save struct back
% save(statefile, '-struct', 'S')

% For now, just hard code the session data 
uniqueRunIDs = [1, 2, 2, 2, 2, 2, 2, 1, 2, 2, 2, 2, 2, 2]; 
taskNames = ["funcLoc", "match"];


%% Initialise eyetracker (if enabled)
targetOffsetPx = round(s.ETCalibTargetOffset * d.pixPerDeg);  % Offset for calibration targets in pixels
eyetracker = Eyetracker(g.eyetracking, g.bgColor, d.windowID, d.screenDimPx, targetOffsetPx);


%% Initialise each session
while S.currentRunIDX < length(uniqueRunIDs)  
    runID = uniqueRunIDs(S.currentRunIDX);
    path = BIDSFHRevised(g.rootSavepath, g.projectName, subN, sesN).genPath()

    try
        runMatchTask({g, d, t, s, pix, k, conf}, eyetracker, fileHandler);
    catch expError
        gracefulQuit(expError);
        return;
    end
end

function gracefulQuit(expError)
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
    hasError = exist('expError', 'var') && ~isempty(expError);
    if ~hasError; return; end

    % Special case for user abort errors
    if strcmp(expError.identifier, 'exp:userabort'); fprintf('\nExperimented aborted by user.\n'); return; end
    
    % Handle errors passed as arguments differently
    if isempty(expError.stack); throw(expError)
    else; rethrow(expError); end
end

end