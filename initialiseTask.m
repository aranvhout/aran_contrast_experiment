%% SET TASK PARAMETERS AND CALL FUNCTION TO START THE TASK ITSELF
function initialiseTask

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
fileHandler = FileHandler(g.rootSavepath, g.projectNameDefault, g.nSessions, g.nRuns);

% Show dialogue, allow user to override default values
p = displayDialogue( ...
    "Experiment info", ...
    {"projectName", "subjectNumber", "sessionNumber", "runNumber"}, ...
    {"Project name:", "Subject number:", "Session number:", "Run number:"}, ...
    {g.projectNameDefault, fileHandler.subjectN, fileHandler.sessionN, fileHandler.runN},  ...
    g.showDialogue ...  % Skip actually displaying and use defaults if true
);

% Generate the filename for saving data
p.filename = fileHandler.genPath();  
if exist(p.filename, 'file') && g.showDialogue
    errordlg(sprintf('File %s already exists. Please choose a different filename.', p.filename), 'File Error')
    return;
end


%% Optionally, we just go straight to the feedback without doing anything
if g.onlyFeedback
    if fileHandler.runN > 1; generateFeedback(fileHandler, g.nTrials, d.screenNumber, d.pixTextSize); return; end
    warning('Must be at least one run to show feedback. Continuing experiment');
end


%% Open Screen
KbName('UnifyKeyNames'); % Provide a consistent mapping of keyCodes to key names on all operating systems
Screen('Preference', 'DefaultFontName', d.font);
Screen('Preference', 'DefaultFontStyle', 1);  % Bold font
Screen('Preference', 'DefaultFontSize', d.pixTextSize);

[window, d.windowRect] = Screen('OpenWindow', d.screenNumber, d.bgColor); % Open grey screen

Screen('BlendFunction', window, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');
Screen('TextFont', window, d.font);
Screen('TextSize', window, d.pixTextSize);

% Get gamma-corrected colour lookup table (CLUT) if exists, and load it
if ~(strtrim(d.calibrationFilepath) == "")
    % load(d.calibrationFilepath, 'gamInverse', 'dacsize');
    load(d.calibrationFilepath, 'gamInverse');
    p.amp = 0.5 * 1;  % Mean luminance of 0.5, contrast range of 1 (full range). Proobably don't need to change these
    ncolors = 255;
    mpcmaplist = zeros(256,3);
    temptrial = linspace(p.meanLum - p.amp, p.meanLum + p.amp, ncolors)';

    mpcmaplist(1:ncolors,:) = repmat(temptrial, [1 3]);
    mpcmaplist(256, 1:3) = 1;
    mpcmaplist = round(map2map(mpcmaplist, gamInverse));

    % Load table
    d.CLUT = mpcmaplist;
    d.HardwareCLUT = Screen('LoadCLUT',window);
    Screen('LoadCLUT',window, d.CLUT);
end

% Hide cursor and turn off keyboard input to the MATLAB console (not anything else)
HideCursor;
ListenChar(2);

eyetracker = Eyetracker(p, d, g.eyetracking);

%% Call task script
try
    % Run task, pass in window and all settings arguments
    runTask(window, p, {g, d, t, s, k}, eyetracker, fileHandler);

catch expError
    disp(expError);
    disp(expError.message);
    disp(expError.stack);

    % Unload the lookup table
    if ~(strtrim(d.calibrationFilepath) == ""); Screen('LoadCLUT', d.screenNumber, d.HardwareCLUT); end

    % Abort eyetracking session if running
    eyetracker.abort();

    % Reset settings
    ShowCursor;
    Screen('Close');
    Screen('CloseAll');
    if g.saveDebug; saveInFolder(fileHandler.genPath(fileHandler.debugPathTemplate)); end
    ListenChar;
    ListenChar(0);
    rethrow(expError);
end

end