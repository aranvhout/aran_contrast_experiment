%% SET TASK PARAMETERS AND CALL FUNCTION TO START THE TASK ITSELF
function initialiseTask

% Load in helper packages from folders
addpath('Local_Functions')
addpath('Calibration')
addpath('helpers')

beep off  % turn off the annoying MATLAB error noise
clear;

%% LOAD PARAMETERS FROM 
% Load initial variables from config file
c = config();

% g = general settings
% d = display settings
% k = keycode settings
[g, d, k] = deal(c.g, c.d, c.k);

% Show the initial dialogue
p = showDialogue( ...
    "Run info", ...
    {"runNumber", "subjectID", "confidenceMap"}, ...
    {"Run number:", "Subject ID:", "Confidence mapping (a/b)?"}, ...
    {1, "1", "a"},  ...
    g.skipDialogue ...  % Skip actually displaying and use defaults if true
);

% Save the data filename
p.filename = incrementFilename(p.runNumber, p.subjectID, g.savepath);

% Check if trial duration is valid
if mod(t.durTrial, t.scanFrequency)
    errordlg(sprintf('Trial duration (%3.2f s) MUST be an integer multiple of TR length (%3.2f s)', t.durTrial, t.scanFrequency), 'Timing Error')
    return;
end

% Stimulus parameters
p.SineSpatFreqDeg = 1; % Spatial frequency of the sinusoidal grating stimulus in cycles per degree
p.SineOuterRadDeg = 7.5; % Outer radius in degrees
p.SineInnerRadDeg = 1.5; % Inner radius in degrees
p.SineConDecRangeDeg = 0.5; % Range over which stimulus contrast should decrease linearly (in degrees)

p.SineOuterRadPix = round(p.SineOuterRadDeg * d.pixPerDeg); % Outer radius (of full contrast component) in pixels
p.SineInnerRadPix = round(p.SineInnerRadDeg * d.pixPerDeg); % Inner radius (of full contrast component) in pixels
p.SineConDecRangePix = round(p.SineConDecRangeDeg * d.pixPerDeg); % Range over which to decrease stimulus contrast, in pixels

p.SineSpatFreqPix = 1 / (d.pixPerDeg / p.SineSpatFreqDeg); % Spatial frequency in cycles per pixel

p.SineConModTempFreq = 2; % Temporal frequency (in Hz) of the contrast modulation of the stimulus

p.SineMean = d.bgColor; % Mean of the grating stimulus
p.SineContrast = 0.1; % Contrast
p.SineAmp = p.SineMean * p.SineContrast;

% Fixation parameters
p.FixRadDeg = 0.75/2; % Fixation bull's eye radius in degrees
p.FixRadPix = round(p.FixRadDeg * d.pixPerDeg / 2) * 2; % Fixation radius in pixels

% Match stimulus parameters
p.MatchCon = 0.4; % Contrast of line stimulus
p.LineLengthDeg = 2.8; % Line length in degrees
p.LineWidthDeg = 0.1; % Line width in degrees
p.LineWidthPix = 2 * round((p.LineWidthDeg * d.pixPerDeg) / 2); % Line width in pixels
p.LineLengthPix = 2 * round((p.LineLengthDeg * d.pixPerDeg) / 2); % Line length in pixels;
% Divide by 2 before rounding off and then mulitplying by two again to make
% sure we end up with an even number, which is needed to be able to
% position the line exactly in the center of the screen (which also has an
% even number of pixels)

% confidence parameters
p.ConfRadDeg = 1.4;
p.ConfWminDeg = 0.1;
p.ConfWmaxDeg = 0.5;
p.ConfDotRadDeg = 0.1/2;
p.ConfSym = 1; % Make the confidence wedge increase symmetrically (on the inside and outside of the circle)
p.ConfContrast = 0.4;
p.ConfWdgBrightness = 0;
p.ConfDotBrightness = 255;
p.ConfWdgLum = calcLum(p.ConfContrast, p.ConfWdgBrightness, d.bgColor);
p.ConfDotLum = calcLum(p.ConfContrast, p.ConfDotBrightness, d.bgColor);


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
    runTask(window, g, p, d, k);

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