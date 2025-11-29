function showFeedbackScreen(subN, sesN, runN, projectName)
    arguments
        subN (1,1) double {mustBePositive, mustBeInteger}
        sesN (1,1) double {mustBePositive, mustBeInteger}
        runN (1,1) double {mustBePositive, mustBeInteger}
        projectName (1,1) string = ""   % defaults to g.projectName if not specified
    end


%% SET TASK PARAMETERS AND CALL FUNCTION TO START THE TASK ITSELF
% Load in helper packages from folders
addpath(genpath('helpers'))
beep off  % turn off annoying MATLAB error noise
close all

% First we unload the settings variables from the config file
% g = general settings
% d = display settings
% t = trial timing settings
% s = stimulus settings
% pix = pixel values (derived from degree settings)
% k = keycode settings
% conf = confidence settings
c = config();
[g, d, pix, k, t] = deal(c.g, c.d, c.pix, c.k, c.t);
if projectName == ""; projectName = g.projectName; end


%% Generate BIDS-compatible filename and manually set parameters
% Initialise the filename templates according to the BIDS standard.
fileHandler = BIDSFilehandler( ...
    rootFolder = g.rootSavepath, ...
    projectName = projectName, ...
    taskName = g.taskNameMatch, ...
    subN = subN, ...
    sesN = sesN ...
);
fileHandler.subN = subN;
fileHandler.sesN = sesN;
fileHandler.runN = runN;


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
d.hardwareCLUT = Screen('LoadCLUT', d.windowID);
if ~isnan(d.CLUT); Screen('LoadCLUT', d.windowID, d.CLUT); end

% Hide cursor and turn off keyboard input to the MATLAB console (not anything else)
% ListenChar doesn't seem to work, not sure
HideCursor;
ListenChar(2);

keyhandler = KeyHandler(k.quit);


%% Display feedback directly (for debugging purposes)
% Generate feedback screen with previous data
fileHandler.defaultSuffix = g.suffixes(1);
try
    offscreenWin = generateFeedbackPTB(d.screenDimPx, fileHandler, d.windowID, g.bgColor);
    Screen('DrawTexture', d.windowID, offscreenWin);
    Screen('Flip', d.windowID);

    % Add minimum time to be looking at the feedback, for now we'll use minimum intro stim time
    WaitSecs(t.introStimWaitTime);

    % Try drawing the texture again but with a press button to continue text
    Screen('DrawTexture', d.windowID, offscreenWin);
    DrawFormattedText(d.windowID, char("Press a response key to continue"), 'center', 0.85*d.windowRect(4), 0);
    Screen('Flip', d.windowID);

    while true
        keyhandler = keyhandler.update();
        if ~isempty(keyhandler.keys); break; end
    end

    showResponseScreen(d.windowID, d.pixPerDeg, k.continue, k.anticlockwise, k.clockwise, k.quit);
    
catch feedbackError; gracefulQuit(d, [], feedbackError);
end

while true
    [~, ~, keys] = getKey();
    if ismember(k.quit, keys); break; end
    if isscalar(keys) && keys == k.quit; break; end

    WaitSecs(0.1);
end
gracefulQuit(d);
return

end