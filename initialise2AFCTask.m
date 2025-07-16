% COPIED FROM INITIALISETASK.M
%% SET TASK PARAMETERS AND CALL FUNCTION TO START THE TASK ITSELF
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
    {"projectName", "subjectNumber", "sessionNumber", "runNumber"}, ...
    {"Project name:", "Subject number:", "Session number:", "Run number:"}, ...
    {g.projectNameDefault, fileHandler.subjectN, fileHandler.sessionN, fileHandler.runN},  ...
    g.showDialogue ...  % Skip actually displaying and use defaults if false
);


%% Assign settings and initialise the runs
% Assign screen settings
KbName('UnifyKeyNames'); % Provide a consistent mapping of keyCodes to key names on all operating systems
Screen('Preference', 'DefaultFontName', g.displayFont);
Screen('Preference', 'DefaultFontStyle', 1);  % Bold font
Screen('Preference', 'DefaultFontSize', d.pixTextSize);

% Initialise each 2AFC run
for runNr = starting_run_n:n_run
    % Update filehandler with the current run number
    % CURRENTLY THE FILENAME IS INDEPENDENT FROM THE LOOP, SO MAYBE WANT TO MAKE THIS A WHILE LOOP OR SOMETHING AND RELY MORE HAVILY ON THE FILE HANDLER LOGIC?
    fileHandler = fileHandler.findNextAvailableFilepath(g.nSessions, g.nRuns);
    p.filename = fileHandler.genPath(); 

    disp(p.filename);  % TODO remove this line
    if exist(p.filename, 'file')
        errordlg(sprintf('File %s already exists. Please choose a different filename.', p.filename), 'File Error')
        return;
    end

    initialise2AFCRun(p, {g, d, t2afc, s, k}, fileHandler);

    % TODO Maybe wait for a key press to continue to the next run? Unsure if it'll detect it with the window closed...
    % SEE IF YOU CAN allow escape key to quit the experiment
end



%% INITIALISE EACH 2AFC RUN
function initialise2AFCRun(p, configs, fileHandler)
arguments
    p struct;                       % 'Temporary' for the run, including filename
    configs cell;                   % Cell array containing all configuration settings
    fileHandler BIDSFileHandler;    % File handler for saving data
end

% Unpack configuration settings
[g, d, t2afc, s, k] = configs{:};

% Open screen (can probably be moved into a function)
[d.windowID, d.windowRect] = Screen('OpenWindow', d.screenNumber, g.bgColor); % Open grey screen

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


% Call task script and handle exceptions
try 
    % Setup eyetracker
    % Eyelink('Shutdown')
    eyetracker = Eyetracker(fileHandler.runN, d, g, g.eyetracking, fileHandler.genPath(suffix='eyetracker.edf'));
    eyetracker.initialize();  % Do this in two calls so that object can be aborted if error occurs

    % Run task, pass in window and all settings arguments
    run2AFCTask(p, {g, d, t2afc, s, k}, eyetracker, fileHandler);
    gracefulQuit();

catch expError
    disp({expError, expError.message, expError.stack});
    gracefulQuit();
    rethrow(expError);
end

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
