function run_exp_mod

% Confidence task Laura - 2017/08/01
% This function sets task parameters and then calls function to start the
% task itself

addpath('Local_Functions')
addpath('Calibration')

%% Set parameters

p = [];

if ~isstruct(p)
    
    if exist('tmp/tmp_subjInfo.mat','file')
        load('tmp/tmp_subjInfo.mat');
    else
        p.SubjectID = [];
        p.Situation = [];
        p.confidenceMap = [];
        g.trainingMode = [];
        g.reportConfidence = [];
        p.runNr = [];
    end
        
    % record subject & run info - check to func "input" in future versions
    rsp = inputdlg({'Run number:','Subject ID:','Confidence mapping (a/b)?','Where are you? (MacTest/Blab2/Prisma)',...
        'Training (fast mode)? (y/n)','Confidence rating? (y/n)'},...
        'Run Info',1,{num2str(p.runNr),num2str(p.SubjectID),num2str(p.confidenceMap),num2str(p.Situation),num2str(g.trainingMode),num2str(g.reportConfidence)});
    
    while isempty(rsp{1}) || isempty(rsp{2}) || isempty(rsp{3}) || isempty(rsp{4}) || isempty(rsp{5}) || isempty(rsp{6})
        waitfor(errordlg('Please fill in all fields'))
        rsp = inputdlg({'Run number:','Subject ID:','Confidence mapping (a/b)?','Where are you? (MacTest/Blab2/Prisma)',...
            'Training (fast mode)? (y/n)','Confidence rating?'},'Run Info',1,rsp);
    end
    
    while isnan(str2double(rsp{1})) || ~any(strcmp(rsp{3},{'a','b'}))|| ~any(strcmp(rsp{4},{'MacTest','Blab2','Prisma'}))...
            || ~any(strcmp(rsp{5},{'y','n'})) || ~any(strcmp(rsp{6},{'y','n'}));
        waitfor(errordlg('It looks like you made a typo in one of the inputs, please check'))
        rsp = inputdlg({'Run number:','Subject ID:','Confidence mapping (a/b)?','Where are you? (MacTest/Blab2/Prisma)',...
            'Training (fast mode)? (y/n)','Confidence rating?'},'Run Info',1,rsp);
    end
    
    if strcmp(rsp{4},'Prisma') && strcmp(rsp{5},'y')
        cont = questdlg('You told me we are at the scanner, but you are about to run in train (i.e. fast) mode! Are you sure you want to continue?',...
            'CAUTION!','Continue','Abort','Abort');
    end
    if strcmp(cont,'Abort')
        return
    end
    
    if strcmp(rsp{5},'n') && strcmp(rsp{6},'n')
        cont = questdlg('You are about to run in test (i.e. slow) mode without confidence rating! Are you sure you want to continue?',...
            'CAUTION!','Continue','Abort','Abort');
    end
    if strcmp(cont,'Abort')
        return
    end
    
    p.runNr = str2double(rsp{1}); % Transform to number
    p.SubjectID = rsp{2};
    p.confidenceMap = rsp{3};
    p.Situation = rsp{4};
    g.trainingMode = rsp{5};
    g.reportConfidence = rsp{6};
    
    save('tmp/tmp_subjInfo.mat');
    
    switch p.Situation
%         case 'LauraPC'
%             p.savepath = 'H:\visual\laugeu\Confidence\Experiment\TestData\';
%             p.LeftKeyCode = 70; % F
%             p.RightKeyCode = 74; % J
%             p.EscCode = 27; % Escape button
        case 'MacTest'
            p.savepath = '/Users/VisComp/Desktop/Laura/TestData/';
            p.LeftKeyCode = 9; % F
            p.RightKeyCode = 13; % J
            p.EscCode = 41; % Escape button
        case 'Blab2'
            p.savepath = '/Users/VisComp/Desktop/Laura/TrainData/';
            p.LeftKeyCode = 9; % F
            p.RightKeyCode = 13; % J
            p.EscCode = 41; % Escape button
        case 'Prisma'
            if p.runNr == 0
                p.savepath = '/Users/VisComp/Desktop/Laura/ScanData/Practice/';
            else
                p.savepath = '/Users/VisComp/Desktop/Laura/ScanData/';
            end
            p.LeftKeyCode = 35; % Left buttonbox blue button (index finger)
            p.RightKeyCode = 30; % Right buttonbox blue button (index finger)
            p.EscCode = 41; % Escape button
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
    
    t.nTrials = 20; % Number of trials per run
    if strcmp(p.Situation,'Prisma')
        t.durPreFix = 4.5; % Duration of fixation window at the start of the run (seconds)
        t.durPostFix = 15; % Duration of fixation window at the end of the run (seconds)
    else
        t.durPreFix = 1.5; % Duration of fixation window at the start of the run (seconds)
        t.durPostFix = 0; % Duration of fixation window at the end of the run (seconds)
    end
    
    t.durITI = 1.5; % Duration of inter-trial interval (seconds) % jitter?
    
    t.onsetCue = -0.5; % Onset of stimulus cue (seconds before trial onset)
    t.durCue = 0.1; % Duration of stimulus cue
    t.durStim = 1.5; % Duration of stimulus presentation (seconds)
    if strcmp(g.trainingMode,'y')
        t.durFix = 1.5; % Duration of fixation/decoding window (seconds)
    else t.durFix = 6; % Duration of fixation/decoding window (seconds)
    end
    t.durResp = 4.5; % Duration of match response window (seconds)
    t.onsetDim = -1; % Relative timepoint (with respect to end of response window) from which match stimulus should start disappearing (seconds)
    t.onsetResp = t.durStim + t.durFix; % Onset of match response window (seconds)
    t.durConf = 4.5; % Duration of the confidence response window (seconds)
    t.onsetConf = t.durStim + t.durFix + t.durResp; % Onset of the confidence response window (seconds)
    t.onsetConfDim = -1; % Relative timepoint(with respect to end of the confidence window) from which confidence number should start disappearing (seconds)
    
    if strcmp(g.reportConfidence,'y')
        t.durTrial = t.durStim + t.durFix + t.durResp + t.durConf + t.durITI; % Total duration of one trial
    else
        t.durTrial = t.durStim + t.durFix + t.durResp + t.durITI; % Total duration of one trial
    end
    if mod(t.durTrial, p.TRlength)
        errordlg(sprintf('Trial duration (%3.2f s) MUST be an integer multiple of TR length (%3.2f s)', t.durTrial, p.TRlength), 'Timing Error')
        return;
    end
    
    % Stimulus parameters
    s.stimSpatialFrequency = 1; % Spatial frequency of the sinusoidal grating stimulus in cycles per degree
    s.stimOuterRad = 7.5; % Outer radius in degrees
    s.stimInnerRad = 1.5; % Inner radius in degrees
    s.t.stimContrastDecreaseRange = 0.5; % Range over which stimulus contrast should decrease linearly (in degrees)
    
    p.SineOuterRadPix = round(s.stimOuterRad * p.ScrPixPerDeg); % Outer radius (of full contrast component) in pixels
    p.SineInnerRadPix = round(s.stimInnerRad * p.ScrPixPerDeg); % Inner radius (of full contrast component) in pixels
    p.SineConDecRangePix = round(s.t.stimContrastDecreaseRange * p.ScrPixPerDeg); % Range over which to decrease stimulus contrast, in pixels
    
    p.SineSpatFreqPix = 1 / (p.ScrPixPerDeg / s.stimSpatialFrequency); % Spatial frequency in cycles per pixel
    
    s.stimContrastModulation = 2; % Temporal frequency (in Hz) of the contrast modulation of the stimulus
    
    s.stimMeanBrightness = p.BackGrColor; % Mean of the grating stimulus
    s.stimContrast = 0.1; % Contrast
    s.stimAmplitude = s.stimMeanBrightness * s.stimContrast;
    
    % Fixation parameters
    s.fixRad = 0.75/2; % Fixation bull's eye radius in degrees
    p.FixRadPix = round(s.fixRad * p.ScrPixPerDeg / 2) * 2; % Fixation radius in pixels
    
    % Match stimulus parameters
    s.respContrast = 0.4; % Contrast of line stimulus
    s.respLineRadius = 2.8; % Line length in degrees
    s.respLineWidth = 0.1; % Line width in degrees
    p.LineWidthPix = 2 * round((s.respLineWidth * p.ScrPixPerDeg) / 2); % Line width in pixels
    p.LineLengthPix = 2 * round((s.respLineRadius * p.ScrPixPerDeg) / 2); % Line length in pixels;
    % Divide by 2 before rounding off and then mulitplying by two again to make
    % sure we end up with an even number, which is needed to be able to
    % position the line exactly in the center of the screen (which also has an
    % even number of pixels)
    
    % confidence parameters
    s.confRad = 1.4;
    deg2pix(p.ConfRadPix) = 2 * round((s.confRad * p.ScrPixPerDeg) / 2);
    s.confMinWidth = 0.1;
    p.ConfWminPix = 2 * round((s.confMinWidth * p.ScrPixPerDeg) / 2);
    s.confMaxWidth = 0.5;
    deg2pix(p.ConfWmaxPix) = 2 * round((s.confMaxWidth * p.ScrPixPerDeg) / 2);
    s.confDotRad = 0.1/2;
    deg2pix(p.ConfDotRadPix) = 2 * round((s.confDotRad * p.ScrPixPerDeg) / 2);
    s.confSymmetry = 1; % Make the confidence wedge increase symmetrically (on the inside and outside of the circle)
    s.confContrast = 0.4;
    p.ConfWdgCol = 0;
    s.confLum = s.confContrast * p.ConfWdgCol + (1 - s.confContrast) * p.BackGrColor;
    p.ConfDotCol = 255;
    s.confDotLum = s.confContrast * p.ConfDotCol + (1 - s.confContrast) * p.BackGrColor;
    
    
end


% Randomization
%p.RandSeed = sum(1000*clock); % old way to randomize seed, not recommended
%with current/newer versions of matlab
%rand('twister', p.RandSeed);
rng('shuffle');
p.RandSeed = rng;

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

    d.CLUT = mpcmaplist;

end

%% Check if eyetracking

p.Eyetracking = false;
if strcmp(p.Situation,'Prisma')
    if Eyelink('IsConnected')
        p.Eyetracking = true;
    end
end

%% Open Screen

KbName('UnifyKeyNames'); % Provide a consistent mapping of keyCodes to key names on all operating systems

Screen('Preference', 'DefaultFontName', p.TextFont);
Screen('Preference', 'DefaultFontStyle', 1); %Makes it bold-faced
Screen('Preference', 'DefaultFontSize', p.TextSizePix);

[windowPtr,windowRect] = Screen('OpenWindow', p.ScrNum, p.BackGrColor); % Open grey screen

Screen('BlendFunction', windowPtr, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');
Screen('TextFont', windowPtr, p.TextFont);
Screen('TextSize', windowPtr, p.TextSizePix);

if ~ isempty(p.CalibFile)
    d.HardwareCLUT = Screen('LoadCLUT',windowPtr);
    Screen('LoadCLUT',windowPtr, d.CLUT);
end

HideCursor;
ListenChar(2);

%% Call task script

try
    task_confidence_moa_LG(p,windowPtr,windowRect);
    
catch ME
    disp(ME);
    disp(ME.message);
    disp(ME.stack);
    if ~isempty(p.CalibFile)
        Screen('LoadCLUT', p.ScrNum, d.HardwareCLUT); end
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