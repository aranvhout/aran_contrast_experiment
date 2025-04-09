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
% C = configuration settings
% D = display settings
[c, d] = config();

% Show the initial dialogue
p = showDialogue( ...
    "Run info", ...
    {"runNumber", "subjectID", "confidenceMap"}, ...
    {"Run number:", "Subject ID:", "Confidence mapping (a/b)?"}, ...
    {1, "1", "a"},  ...
    c.skipDialogue ...  % Skip actually displaying and use defaults if true
);

% Save the data filename
p.filename = incrementFilename(p.runNumber, p.subjectID, c.savepath);

% Screen settings
% Task parameters
p.trialLength = 1.5; % TR length in seconds
p.nTrials = 20; % Number of trials per run

% Set duration of dixation window at start and end of the run
if c.inScanner
    p.PreFixDur = 4.5;
    p.PostFixDur = 15;
else
    p.PreFixDur = 1.5;
    p.PostFixDur = 0;
end

p.ITIDur = 1.5; % Duration of inter-trial interval (seconds)

p.StimCueOnset = -0.5; % Onset of stimulus cue (seconds before trial onset)
p.StimCueDur = 0.1; % Duration of stimulus cue
p.StimDur = 1.5; % Duration of stimulus presentation (seconds)
if c.trainingMode
    p.FixDur = 1.5; % Duration of fixation/decoding window (seconds)
else p.FixDur = 6; % Duration of fixation/decoding window (seconds)
end
p.MatchDur = 4.5; % Duration of match response window (seconds)
p.MatchDimOnset = -1; % Relative timepoint (with respect to end of response window) from which match stimulus should start disappearing (seconds)
p.MatchOnset = p.StimDur + p.FixDur; % Onset of match response window (seconds)
p.ConfDur = 4.5; % Duration of the confidence response window (seconds)
p.ConfOnset = p.StimDur + p.FixDur + p.MatchDur; % Onset of the confidence response window (seconds)
p.ConfDimOnset = -1; % Relative timepoint(with respect to end of the confidence window) from which confidence number should start disappearing (seconds)

if c.askConfidence
    p.TrialDur = p.StimDur + p.FixDur + p.MatchDur + p.ConfDur + p.ITIDur; % Total duration of one trial
else
    p.TrialDur = p.StimDur + p.FixDur + p.MatchDur + p.ITIDur; % Total duration of one trial
end
if mod(p.TrialDur, p.trialLength)
    errordlg(sprintf('Trial duration (%3.2f s) MUST be an integer multiple of TR length (%3.2f s)', p.TrialDur, p.trialLength), 'Timing Error')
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
p.ConfRadPix = 2 * round((p.ConfRadDeg * d.pixPerDeg) / 2);
p.ConfWminDeg = 0.1;
p.ConfWminPix = 2 * round((p.ConfWminDeg * d.pixPerDeg) / 2);
p.ConfWmaxDeg = 0.5;
p.ConfWmaxPix = 2 * round((p.ConfWmaxDeg * d.pixPerDeg) / 2);
p.ConfDotRadDeg = 0.1/2;
p.ConfDotRadPix = 2 * round((p.ConfDotRadDeg * d.pixPerDeg) / 2);
p.ConfSym = 1; % Make the confidence wedge increase symmetrically (on the inside and outside of the circle)
p.ConfContrast = 0.4;
p.ConfWdgCol = 0;
p.ConfWdgLum = p.ConfContrast * p.ConfWdgCol + (1 - p.ConfContrast) * d.bgColor;
p.ConfDotCol = 255;
p.ConfDotLum = p.ConfContrast * p.ConfDotCol + (1 - p.ConfContrast) * d.bgColor;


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
    runTask(c, p, window);
catch error
    disp(error);
    disp(error.message);
    disp(error.stack);

    % Unload the lookup table
    if ~(strtrim(d.calibrationFilepath) == ""); Screen('LoadCLUT', d.screenNumber, d.HardwareCLUT); end

    % Abort eyetracking session
    if c.eyetracking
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