function initialise2AFCTask()
%% INITIALISE FILE VARIABLES
% Load in helper packages from folders
addpath(genpath('helpers'))
beep off
close all

% Load initial variables from config file
% g = general settings
% d = display settings
% t = trial timing settings
% s = stimulus settings
% k = keycode settings
c = config();
[g, d, t, t2afc, s, k] = deal(c.g, c.d, c.t, c.t2afc, c.s, c.k);

starting_run_n = 1;  % can be overridden in case of crash


%% Generate BIDS-compatible filename (automatically, with manual override)
% Initialise the filename templates according to the BIDS standard.
fileHandler = BIDSFileHandler(g.rootSavepath, g.projectNameDefault, '2afc.mat');

% Show dialogue if enabled in config, allowing user to override default values
p = displayDialogue( ...
    "Experiment info", ...
    {"subjectN", "sessionN"}, ...
    {"Subject number:", "Session number:"}, ...
    {fileHandler.subjectN, fileHandler.sessionN},  ...
    g.showDialogue ...  % Skip actually displaying and use defaults if false
);

% Update fields with user input
fields = fieldnames(p); 
for i = 1:numel(fields)
    fileHandler.(fields{i}) = p.(fields{i});
end


%% Assign settings and open the screen
% Assign screen settings
KbName('UnifyKeyNames'); % Provide a consistent mapping of keyCodes to key names on all operating systems
Screen('Preference', 'DefaultFontName', g.displayFont);
Screen('Preference', 'DefaultFontStyle', 1);  % Bold font
Screen('Preference', 'DefaultFontSize', d.pixTextSize);

% Open screen
[d.windowID, d.windowRect] = Screen('OpenWindow', d.screenNumber, g.bgColor);

% Specify alpha blending 'functions' allowing for transparent objects to be superimposed
Screen('BlendFunction', d.windowID, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');

% Set text properties for the screen
Screen('TextFont', d.windowID, g.displayFont);
Screen('TextSize', d.windowID, d.pixTextSize);

% Get gamma-corrected colour lookup table (CLUT) if exists, and load it
d.hardwareCLUT = loadScreenCalibration(d.CLUT, d.windowID);

% Hide cursor and turn off keyboard input to the MATLAB console (not anything else)
HideCursor;
ListenChar(2);


%% Initialise eyetracker (if enabled)
eyetracker = Eyetracker(d, g, g.eyetracking, fileHandler.genPath(suffix='et2AFC.edf'));
eyetracker.initialize();


%%
% Initialise each 2AFC run
for runNr = starting_run_n:g.nRuns
    % Update filehandler with the current run number
    % TODO CURRENTLY THE FILENAME IS INDEPENDENT FROM THE LOOP, SO MAYBE WANT TO MAKE THIS A WHILE LOOP OR SOMETHING AND RELY MORE HAVILY ON THE FILE HANDLER LOGIC?
    fileHandler = fileHandler.findNextAvailableRun();
    filename = fileHandler.genPath();

    if exist(filename, 'file')
        errordlg(sprintf('File %s already exists. Please choose a different filename.', filename), 'File Error')
        return;
    end

    try
        run2AFCTask(filename, {g, d, t2afc, s, k}, eyetracker, fileHandler);
    catch expError
        disp({expError, expError.message, expError.stack});
        gracefulQuit();
        rethrow(expError);
    end

    % TODO Maybe wait for a key press to continue to the next run? Unsure if it'll detect it with the window closed...
    % SEE IF YOU CAN allow escape key to quit the experiment
end
gracefulQuit();


function gracefulQuit()
    % Reload the original lookup table
    try
    if ~isnan(d.hardwareCLUT); Screen('LoadCLUT', d.windowID, d.hardwareCLUT); end
    catch error; disp('error caught')
    end

    % Abort eyetracking session if running
    if exist('eyetracker','var'); eyetracker.abort(); end

    % Reset settings
    ShowCursor;
    Screen('Close'); Screen('CloseAll');
    if g.saveDebug; saveInFolder(fileHandler.genPath(suffix='debug.mat')); end
    ListenChar; ListenChar(0);
end

end