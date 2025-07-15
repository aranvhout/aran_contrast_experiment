function run_exp_contrast(p)

% Confidence task Laura - 2017/08/01
% This function sets task parameters and then calls function to start the
% task itself

if isstruct(p)

    switch p.Situation
        case 'MyPC'
            p.savepath = fullfile('C:\Experiments\ExtNoi\PilotData\', sprintf('Subj%s', p.SubjectID));
            p.LeftKeyCode = 74; % J
            p.RightKeyCode = 75; % K
            p.EscCode = 27; % Escape button

        case 'MacTest'
            p.savepath = '/Users/VisComp/Desktop/Laura/TestData/';
            p.LeftKeyCode = 9; % F
            p.RightKeyCode = 13; % J
            p.EscCode = 41; % Escape button

        case 'Blab2'
            p.savepath = fullfile('/home/viscomp/yuxdai/ExtNoi/Exp_Data/', sprintf('Subj%s', p.SubjectID));
            p.LeftKeyCode = 45; % J
            p.RightKeyCode = 46; % K
            p.EscCode = 10; % Escape button

        case 'Prisma'
            p.savepath = fullfile('/home/viscomp/yuxdai/ExtNoi/MRI_Beh/', sprintf('Subj%s', p.SubjectID));
            p.LeftKeyCode = 16; % Left buttonbox blue button (index finger)
            p.RightKeyCode = 11; % Right buttonbox blue button (index finger)
            p.EscCode = 10; % Escape button

        case 'Rembrandt'
            p.savepath = '/home/viscomp/yuxdai/ExtNoi/Exp_Data/';
            p.LeftKeyCode = 45; % J
            p.RightKeyCode = 46; % K
            p.EscCode = 10; % Escape button
    end

    if ~exist(p.savepath, 'dir');mkdir(p.savepath);end

    p.filename = ['d', datestr(now,'yyyymmdd'), '_', p.SubjectID, '_run', num2str(p.runNr,'%03d')];

    if exist([p.savepath, p.filename, '.mat'], 'file')
        rsp = questdlg('WARNING: Data file for this subject & run number already exists for this date. I will save the file from this run with suffix _TEMP. Continue?','Continue?', 'Yes', 'No', 'No');
        if strcmp(rsp, 'Yes')
            p.filename = [p.filename, '_TEMP'];
            if exist([p.savepath, p.filename, '.mat'], 'file')
                errordlg('Data file with suffix _TEMP already exists too. Please start again.')
                return;
            end
        else
            return;
        end
    end

    % Screen
    monitorInfo = GetMonitorInfo(p.Situation);

    p.ScrNum = monitorInfo.scrnum;
    p.FrameRate = monitorInfo.frameHz;
    p.ScrPixPerDeg = monitorInfo.pixPerDeg;
    windowRect = monitorInfo.bigRect;
    p.CalibFile = monitorInfo.calib_file;

    p.BackGrColor = 127; % Set background color to grey

    p.ScrCenter = windowRect(3:4)/2;

    p.TextFont = 'Verdana';
    p.TextSizeDeg = 0.75; % Text size in degrees
    p.TextSizePix = round(p.TextSizeDeg * p.ScrPixPerDeg); % Text size in pixels

    % Task parameters
    p.TRlength = 1.5; % TR length in seconds

    if p.runNr == 0
        p.nTrials = 15;
    else
        p.nTrials = 30; % cut-off number of trials per run - if staircase doesn't stop before
    end
    % if strcmp(p.Situation,'Prisma')
    %     p.PreFixDur = 4.5; % Duration of fixation window at the start of the run (seconds)
    %     p.PostFixDur = 15; % Duration of fixation window at the end of the run (seconds)
    % else
    p.PreFixDur = 1.5; % Duration of fixation window at the start of the run (seconds)
    p.PostFixDur = 1; % Duration of fixation window at the end of the run (seconds)
    % end

    p.ITIDur = 0.5; % Duration of inter-trial interval (seconds)

    p.ISIDur = 1;

    p.StimCueOnset = -0.5; % Onset of stimulus cue (seconds before trial onset)
    p.StimCueDur = 0.25; % Duration of stimulus cue
    p.StimDur = 0.5; % Duration of stimulus presentation (seconds)
    p.RespDur = 3; % Duration of match response window (seconds)

    % p.MatchOnset = p.StimDur + p.FixDur; % Onset of match response window (seconds)
    p.RespOnset = 2*p.StimDur + p.ISIDur; % Onset of match response window (seconds)

    %%%
    % p.TrialDur = p.StimDur + p.FixDur + p.MatchDur + p.ITIDur; % Total duration of one trial
    p.TrialDur = 2*p.StimDur + p.ISIDur + p.RespDur + p.ITIDur; % Total duration of one trials

    % Stimulus parameters
    p.SineSpatFreqDeg = 1; % Spatial frequency of the sinusoidal grating stimulus in cycles per degree
    p.SineOuterRadDeg = 7.5; % Outer radius in degrees
    p.SineInnerRadDeg = 1.5; % Inner radius in degrees
    p.SineConDecRangeDeg = 0.5; % Range over which stimulus contrast should decrease linearly (in degrees)

    p.SineOuterRadPix = round(p.SineOuterRadDeg * p.ScrPixPerDeg); % Outer radius (of full contrast component) in pixels
    p.SineInnerRadPix = round(p.SineInnerRadDeg * p.ScrPixPerDeg); % Inner radius (of full contrast component) in pixels
    p.SineConDecRangePix = round(p.SineConDecRangeDeg * p.ScrPixPerDeg); % Range over which to decrease stimulus contrast, in pixels

    p.SineSpatFreqPix = 1 / (p.ScrPixPerDeg / p.SineSpatFreqDeg); % Spatial frequency in cycles per pixel

    p.SineConModTempFreq = 2; % Temporal frequency (in Hz) of the contrast modulation of the stimulus

    p.SineMean = p.BackGrColor; % Mean of the grating stimulus

    % Contrast levels
    p.ContrastList = [p.run_designMat.contrast];

    p.SineAmp = p.SineMean * p.ContrastList;

    % Fixation parameters
    p.FixRadDeg = 0.75/2; % Fixation bull's eye radius in degrees
    p.FixRadPix = round(p.FixRadDeg * p.ScrPixPerDeg / 2) * 2; % Fixation radius in pixels

    % response fix cross parameters
    p.FixCrossColor = [255 0 0]; % red fixation cross
    p.FixCrossDiamDeg = 0.8/2; % Fixation cross size in degrees
    p.FixCrossDiamPix = round(p.FixCrossDiamDeg * p.ScrPixPerDeg / 2) * 2; % Fixation cross size in pixels

end


%% Gamma-corrected CLUT (screen calibration)
if ~ isempty(p.CalibFile)
    p.meanLum = 0.5;
    p.contrast = 1;
    p.amp = p.meanLum * p.contrast;

    load(p.CalibFile, 'gamInverse', 'dacsize');
    ncolors = 255;
    mpcmaplist = zeros(256,3);
    temptrial = linspace(p.meanLum - p.amp, p.meanLum + p.amp, ncolors)';

    mpcmaplist(1:ncolors,:) = repmat(temptrial, [1 3]);
    mpcmaplist(256, 1:3) = 1;
    mpcmaplist = round(map2map(mpcmaplist, gamInverse));

    p.CLUT = mpcmaplist;

end

%% Check if eyetracking

p.Eyetracking = false;
% if strcmp(p.Situation,'Prisma')
%     if Eyelink('IsConnected')
%         p.Eyetracking = true;
%     end
% end

%% Open Screen

KbName('UnifyKeyNames'); % Provide a consistent mapping of keyCodes to key names on all operating systems

Screen('Preference', 'DefaultFontName', p.TextFont);
Screen('Preference', 'DefaultFontStyle', 1); % Makes it bold-faced
Screen('Preference', 'DefaultFontSize', p.TextSizePix);

% warning: only for PC(dell) testing!
if p.Situation == "MyPC"
    Screen('Preference', 'SkipSyncTests', 1);
end

% Open window in the first run and then reuse it
% if mod(p.runNr,5) == 1
if p.runNr == 1
    [windowPtr,windowRect] = Screen('OpenWindow', p.ScrNum, p.BackGrColor); % Open grey screen
    save('tmp/windowInfo.mat', 'windowPtr', "windowRect");
else
    load('tmp/windowInfo.mat');
end

Screen('BlendFunction', windowPtr, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');
Screen('TextFont', windowPtr, p.TextFont);
Screen('TextSize', windowPtr, p.TextSizePix);

if ~ isempty(p.CalibFile)
    p.HardwareCLUT = Screen('LoadCLUT',windowPtr);
    Screen('LoadCLUT',windowPtr, p.CLUT);
end

HideCursor;
ListenChar(2);

%% Call task script

try
    task_contrast_moa(p, windowPtr, windowRect);

catch ME
    disp(ME);
    disp(ME.message);
    disp(ME.stack);
    if ~isempty(p.CalibFile)
        Screen('LoadCLUT', p.ScrNum, p.HardwareCLUT); end
    if p.Eyetracking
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