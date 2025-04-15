%% SET TASK PARAMETERS AND CALL FUNCTION TO START THE TASK ITSELF
function initialiseTask

% Load in helper packages from folders
% addpath('Local_Functions')
addpath(genpath('helpers'))

beep off  % turn off annoying MATLAB error noise
% clear;


%% LOAD VARIABLES
% Load initial variables from config file
c = config();

% g = general settings
% d = display settings
% t = trial settings
% s = stimulus settings
% k = keycode settings
[g, d, t, s, k] = deal(c.g, c.d, c.t, c.s, c.k);

% Show the initial dialogue
% This should ONLY be for BIDS-related data ideally.
% So experiment, session, run, participant
% Everything else should be worked out by run.
p = displayDialogue( ...
    "Run info", ...
    {"runNumber", "subjectID", "useConfMapA"}, ...
    {"Run number:", "Subject ID:", "Use confidence mapping a? (y/n)"}, ...
    {1, "1", true},  ...
    g.showDialogue ...  % Skip actually displaying and use defaults if true
);

% Save the data filename
p.filename = incrementFilename(p.runNumber, p.subjectID, g.savepath);

% Check if trial duration is valid
if mod(t.durTrial, t.scanFrequency)
    errordlg(sprintf('Trial duration (%3.2f s) MUST be an integer multiple of TR length (%3.2f s)', t.durTrial, t.scanFrequency), 'Timing Error')
    return;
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
    load(d.calibrationFilepath, 'gamInverse', 'dacsize');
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


%% Call task script
try
    % Run task, pass in window and all settings arguments
    runTask(window, p, {g, d, t, s, k});

catch error
    disp(error);
    disp(error.message);
    disp(error.stack);

    % Unload the lookup table
    if ~(strtrim(d.calibrationFilepath) == ""); Screen('LoadCLUT', d.screenNumber, d.HardwareCLUT); end

    % Abort eyetracking session
    if g.eyetracking
        Eyelink('Message', ['RUN_', sprintf('%03d', p.runNumber), '.SESSION_ABORTED']);
        if Eyelink('CheckRecording')==0
            Eyelink('StopRecording');
        end
        Eyelink('CloseFile');
        Eyelink('Command', 'clear_screen 0');
    end

    % Reset settings
    ShowCursor;
    Screen('Close');
    Screen('CloseAll')
    save DebugSaveFile;  % Change this to only save specific variables... 
    ListenChar;
    ListenChar(0);
    rethrow(error);
end

end