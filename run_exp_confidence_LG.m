function run_exp_confidence_LG

% Confidence task Laura - 2017/08/01
% This function sets task parameters and then calls function to start the
% task itself

addpath('Local_Functions')
addpath('Calibration')
addpath('helpers')
clear;

%% LOAD PARAMETERS FROM 
% Load initial variables from config file
c = config();

% Default default values for participant struct
% Probably change later
p = struct(...
    'runNr', 1, ...
    'subjectID', '1', ...
    'conf_map', 'a', ...
    'train', 'n', ...
    'rate_conf', 'y' ...
);

if (c.initialDialogue)
    % Open intial settings dialogue
    dialogueText = {
        'Run number:', ...
        'Subject ID:', ...
        'Confidence mapping (a/b)?', ...
        'Training (fast mode)? (y/n)', ... 
        'Confidence rating? (y/n)' ...
    };
    rsp = inputdlg(dialogueText, 'Run Info', 1);

    % If any fields are empty, use defaults, otherwise use responses
    if ~any(cellfun(@isempty, rsp))
        p = struct(...
            'runNr', str2double(rsp{1}), ...
            'subjectID', rsp{2}, ...
            'conf_map', rsp{3}, ...
            'train', rsp{4}, ...
            'rate_conf', rsp{5} ...
        );
    end
end
    
    % Save the data filename
    p.filename = ['d', datestr(now,'yyyymmdd'), '_', p.subjectID, '_run', num2str(p.runNr,'%03d')];
    disp(c.savepath)
    filenameIdx = 2;
    while exist(fullfile(c.savepath, [p.filename, '.mat']), 'file')
        p.filename = [p.filename, '_', str(filenameIdx)];
    end
    
    % Screen
    
    c.disp.bgColor = 127; % Set background color to grey
    
    p.ScrCenter = c.disp.windowRect(3:4)/2;
    
    p.TextFont = 'Verdana';
    p.TextSizeDeg = 0.75; % Text size in degrees
    p.TextSizePix = round(p.TextSizeDeg * c.disp.pixPerDeg); % Text size in pixels
    
    % Task parameters
    p.TRlength = 1.5; % TR length in seconds
    p.nTrials = 20; % Number of trials per run
    p.ITIDur = 1.5; % Duration of inter-trial interval (seconds)
    
    p.StimCueOnset = -0.5; % Onset of stimulus cue (seconds before trial onset)
    p.StimCueDur = 0.1; % Duration of stimulus cue
    p.StimDur = 1.5; % Duration of stimulus presentation (seconds)
    if strcmp(p.train,'y')
        p.FixDur = 1.5; % Duration of fixation/decoding window (seconds)
    else p.FixDur = 6; % Duration of fixation/decoding window (seconds)
    end
    p.MatchDur = 4.5; % Duration of match response window (seconds)
    p.MatchDimOnset = -1; % Relative timepoint (with respect to end of response window) from which match stimulus should start disappearing (seconds)
    p.MatchOnset = p.StimDur + p.FixDur; % Onset of match response window (seconds)
    p.ConfDur = 4.5; % Duration of the confidence response window (seconds)
    p.ConfOnset = p.StimDur + p.FixDur + p.MatchDur; % Onset of the confidence response window (seconds)
    p.ConfDimOnset = -1; % Relative timepoint(with respect to end of the confidence window) from which confidence number should start disappearing (seconds)
    
    if strcmp(p.rate_conf,'y')
        p.TrialDur = p.StimDur + p.FixDur + p.MatchDur + p.ConfDur + p.ITIDur; % Total duration of one trial
    else
        p.TrialDur = p.StimDur + p.FixDur + p.MatchDur + p.ITIDur; % Total duration of one trial
    end
    if mod(p.TrialDur, p.TRlength)
        errordlg(sprintf('Trial duration (%3.2f s) MUST be an integer multiple of TR length (%3.2f s)', p.TrialDur, p.TRlength), 'Timing Error')
        return;
    end
    
    % Stimulus parameters
    p.SineSpatFreqDeg = 1; % Spatial frequency of the sinusoidal grating stimulus in cycles per degree
    p.SineOuterRadDeg = 7.5; % Outer radius in degrees
    p.SineInnerRadDeg = 1.5; % Inner radius in degrees
    p.SineConDecRangeDeg = 0.5; % Range over which stimulus contrast should decrease linearly (in degrees)
    
    p.SineOuterRadPix = round(p.SineOuterRadDeg * c.disp.pixPerDeg); % Outer radius (of full contrast component) in pixels
    p.SineInnerRadPix = round(p.SineInnerRadDeg * c.disp.pixPerDeg); % Inner radius (of full contrast component) in pixels
    p.SineConDecRangePix = round(p.SineConDecRangeDeg * c.disp.pixPerDeg); % Range over which to decrease stimulus contrast, in pixels
    
    p.SineSpatFreqPix = 1 / (c.disp.pixPerDeg / p.SineSpatFreqDeg); % Spatial frequency in cycles per pixel
    
    p.SineConModTempFreq = 2; % Temporal frequency (in Hz) of the contrast modulation of the stimulus
    
    p.SineMean = c.disp.bgColor; % Mean of the grating stimulus
    p.SineContrast = 0.1; % Contrast
    p.SineAmp = p.SineMean * p.SineContrast;
    
    % Fixation parameters
    p.FixRadDeg = 0.75/2; % Fixation bull's eye radius in degrees
    p.FixRadPix = round(p.FixRadDeg * c.disp.pixPerDeg / 2) * 2; % Fixation radius in pixels
    
    % Match stimulus parameters
    p.MatchCon = 0.4; % Contrast of line stimulus
    p.LineLengthDeg = 2.8; % Line length in degrees
    p.LineWidthDeg = 0.1; % Line width in degrees
    p.LineWidthPix = 2 * round((p.LineWidthDeg * c.disp.pixPerDeg) / 2); % Line width in pixels
    p.LineLengthPix = 2 * round((p.LineLengthDeg * c.disp.pixPerDeg) / 2); % Line length in pixels;
    % Divide by 2 before rounding off and then mulitplying by two again to make
    % sure we end up with an even number, which is needed to be able to
    % position the line exactly in the center of the screen (which also has an
    % even number of pixels)
    
    % confidence parameters
    p.ConfRadDeg = 1.4;
    p.ConfRadPix = 2 * round((p.ConfRadDeg * c.disp.pixPerDeg) / 2);
    p.ConfWminDeg = 0.1;
    p.ConfWminPix = 2 * round((p.ConfWminDeg * c.disp.pixPerDeg) / 2);
    p.ConfWmaxDeg = 0.5;
    p.ConfWmaxPix = 2 * round((p.ConfWmaxDeg * c.disp.pixPerDeg) / 2);
    p.ConfDotRadDeg = 0.1/2;
    p.ConfDotRadPix = 2 * round((p.ConfDotRadDeg * c.disp.pixPerDeg) / 2);
    p.ConfSym = 1; % Make the confidence wedge increase symmetrically (on the inside and outside of the circle)
    p.ConfContrast = 0.4;
    p.ConfWdgCol = 0;
    p.ConfWdgLum = p.ConfContrast * p.ConfWdgCol + (1 - p.ConfContrast) * c.disp.bgColor;
    p.ConfDotCol = 255;
    p.ConfDotLum = p.ConfContrast * p.ConfDotCol + (1 - p.ConfContrast) * c.disp.bgColor;


% Randomization
%p.RandSeed = sum(1000*clock); % old way to randomize seed, not recommended
%with current/newer versions of matlab
%rand('twister', p.RandSeed);
rng('shuffle');
p.RandSeed = rng;

%% Gamma-corrected CLUT (screen calibration)
if ~(strtrim(c.disp.calibrationFilepath) == "")
    p.meanLum = 0.5;
    p.contrast = 1;
    p.amp = p.meanLum * p.contrast;

    load(c.disp.calibrationFilepath, 'gamInverse', 'dacsize');
    ncolors = 255;
    mpcmaplist = zeros(256,3);
    temptrial = linspace(p.meanLum - p.amp, p.meanLum + p.amp, ncolors)';

    mpcmaplist(1:ncolors,:) = repmat(temptrial, [1 3]);
    mpcmaplist(256, 1:3) = 1;
    mpcmaplist = round(map2map(mpcmaplist, gamInverse));

    p.CLUT = mpcmaplist;

end

%% Open Screen

KbName('UnifyKeyNames'); % Provide a consistent mapping of keyCodes to key names on all operating systems

Screen('Preference', 'DefaultFontName', p.TextFont);
Screen('Preference', 'DefaultFontStyle', 1); %Makes it bold-faced
Screen('Preference', 'DefaultFontSize', p.TextSizePix);

[windowPtr, c.disp.windowRect] = Screen('OpenWindow', c.disp.screenNumber, c.disp.bgColor); % Open grey screen

Screen('BlendFunction', windowPtr, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');
Screen('TextFont', windowPtr, p.TextFont);
Screen('TextSize', windowPtr, p.TextSizePix);

if ~(strtrim(c.disp.calibrationFilepath) == "")
    p.HardwareCLUT = Screen('LoadCLUT',windowPtr);
    Screen('LoadCLUT',windowPtr, p.CLUT);
end

HideCursor;
ListenChar(2);

%% Call task script

try
    task_confidence_moa_LG(p,windowPtr, c.disp.windowRect);
    
catch ME
    disp(ME);
    disp(ME.message);
    disp(ME.stack);
    if ~(strtrim(c.disp.calibrationFilepath) == "")
        Screen('LoadCLUT', c.disp.screenNumber, p.HardwareCLUT); end
    if c.eyetracking
        Eyelink('Message', ['RUN_', sprintf('%03d', p.runNr), '.SESSION_ABORTED']);
        if Eyelink('CheckRecording')==0
            Eyelink('StopRecording');
        end
        Eyelink('CloseFile');
        Eyelink('Command', 'clear_screen 0');
    end
    ShowCursor;
    Screen('Close');
    Screen('CloseAll')
    ListenChar;
    save DebugSaveFile;
    %clear('SimKey'); %Can't be saved, prevent error
    ListenChar(0);
    rethrow(ME);
end

end