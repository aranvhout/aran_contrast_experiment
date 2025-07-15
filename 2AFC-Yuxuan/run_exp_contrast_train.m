function run_exp_contrast_train

% Contrast pilot training task
% This function sets task parameters and then calls function to start the
% task itself

Screen('Preference', 'SkipSyncTests', 1);

%% set environment
addpath('Local_Functions')
addpath('Calibration')

if ~exist('tmp','dir')
    mkdir('tmp')
end

%% input parameters
subjID = input('Subject Number?: ', 's');
situation = input('Experiment situation? (MyPC/Rembrandt/Blab2/Prisma): ', 's');
train_run = input('Training run?: ', 's');
training_contrast = input('Training contrast?: ', 's');
ref_orientation = input('Reference orientation? (22.5/157.5): ', 's');
stc = input('Using staircase? (y/n): ', 's');

p = struct;
p.SubjectID = subjID;
p.Situation = situation;
p.runNr = str2num(train_run);
p.stc = stc=='y';

% if no staircase, set orientation difference to 12
if ~p.stc
    p.OrisDiff = 15;
end


%% Set up task parameters
if isstruct(p)

    switch p.Situation
        case 'MyPC'
            p.savepath = fullfile('C:\Experiments\Contrast_Exp\PilotData\', sprintf('Subj%s', p.SubjectID));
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
            p.savepath = fullfile('/home/viscomp/yuxdai/ExtNoi/MRI_Pilot/', sprintf('Subj%s', p.SubjectID));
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

    if p.stc
        p.filename = ['d', datestr(now,'yyyymmdd'), '_', p.SubjectID, '_train_run', num2str(p.runNr,'%03d')];
    else
        p.filename = ['d', datestr(now,'yyyymmdd'), '_', p.SubjectID, '_woStcTrain_run', num2str(p.runNr,'%03d')];
    end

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

    p.nTrials = 30; % cut-off number of trials per run - if staircase doesn't stop before

    % generate design matrix
    designMat = struct;
    [designMat(1:p.nTrials).run] = deal(p.runNr);
    [designMat(1:p.nTrials).contrast] = deal(str2double(training_contrast));
    tmp = num2cell(Shuffle([ones(1,p.nTrials/2)*str2double(ref_orientation), str2double(ref_orientation)*ones(1,p.nTrials/2)]));
    [designMat(1:p.nTrials).orientation] = tmp{:};
    tmp = num2cell(Shuffle([ones(1,p.nTrials/2)*1, 2*ones(1,p.nTrials/2)]));
    [designMat(1:p.nTrials).ref_map] = tmp{:};

    p.designMat = designMat;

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


    % if strcmp(p.Situation,'Prisma')
    %     p.PreFixDur = 4.5; % Duration of fixation window at the start of the run (seconds)
    %     p.PostFixDur = 15; % Duration of fixation window at the end of the run (seconds)
    % else
        p.PreFixDur = 1.5; % Duration of fixation window at the start of the run (seconds)
        p.PostFixDur = 1; % Duration of fixation window at the end of the run (seconds)
    % end

    p.ITIDur = 0.5; % Duration of inter-trial interval (seconds)

    %%% add ISI
    % if strcmp(p.train,'y')
    %     p.ISIDur = 1;
    % else
    %     p.ISIDur = 6;
    % end
    p.ISIDur = 1;

    p.StimCueOnset = -0.5; % Onset of stimulus cue (seconds before trial onset)
    p.StimCueDur = 0.25; % Duration of stimulus cue
    p.StimDur = 0.5; % Duration of stimulus presentation (seconds)
    % if strcmp(p.train,'y')
    %     p.FixDur = 0; % Duration of fixation/decoding window (seconds)
    % else p.FixDur = 6; % Duration of fixation/decoding window (seconds)
    % end
    p.RespDur = 3; % Duration of match response window (seconds)

    % p.MatchOnset = p.StimDur + p.FixDur; % Onset of match response window (seconds)
    p.RespOnset = 2*p.StimDur + p.ISIDur; % Onset of match response window (seconds)

    % p.ConfDur = 4.5; % Duration of the confidence response window (seconds)
    % p.ConfOnset = p.StimDur + p.FixDur + p.MatchDur; % Onset of the confidence response window (seconds)
    % p.ConfDimOnset = -1; % Relative timepoint(with respect to end of the confidence window) from which confidence number should start disappearing (seconds)

    %%%
    % p.TrialDur = p.StimDur + p.FixDur + p.MatchDur + p.ITIDur; % Total duration of one trial
    p.TrialDur = 2*p.StimDur + p.ISIDur + p.RespDur + p.ITIDur; % Total duration of one trials

    % if mod(p.TrialDur, p.TRlength)
    %     errordlg(sprintf('Trial duration (%3.2f s) MUST be an integer multiple of TR length (%3.2f s)', p.TrialDur, p.TRlength), 'Timing Error')
    %     return;
    % end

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

    p.ContrastList = [p.designMat.contrast];

    p.SineAmp = p.SineMean * p.ContrastList;

    % Fixation parameters
    p.FixRadDeg = 0.75/2; % Fixation bull's eye radius in degrees
    p.FixRadPix = round(p.FixRadDeg * p.ScrPixPerDeg / 2) * 2; % Fixation radius in pixels

    % response fix cross parameters
    p.FixCrossColor = [255 0 0]; % red fixation cross
    p.FixCrossDiamDeg = 0.8/2; % Fixation cross size in degrees
    p.FixCrossDiamPix = round(p.FixCrossDiamDeg * p.ScrPixPerDeg / 2) * 2; % Fixation cross size in pixels

    %% Set up staircase
    % staircase parameters
    % p.iniStepSize = 8;
    p.StopRev = 10; % stop after 10 reversals
    p.StepPoint = [1,3,7]; % change step size by 1st, 3rd, 7th reversals

    % % construct staircase structure list
    % stc_file = sprintf('tmp/stc_sub%s.mat', p.SubjectID);
    % if exist(stc_file, "file")
    %     load(stc_file);
    % else
    %     % number of differenr staircases
    %     contrast_level = p.contrast_level;
    %     n_stc = 2*length(contrast_level);

    %     % construct staircase structure list
    %     q_list = struct;
    %     tmp = num2cell(repmat(contrast_level, 1, 2));
    %     [q_list(1:n_stc).contrast] = tmp{:};
    %     tmp = num2cell(repmat([-6, 6], 1, length(contrast_level))); % initial orientation difference (direction of staircase)
    %     [q_list(1:n_stc).iniOriDiff] = tmp{:};
    %     [q_list(1:n_stc).nReversal] = deal(0);
    %     [q_list(1:n_stc).iniStepSize] = deal(p.iniStepSize);
    %     [q_list(1:n_stc).StepPoint] = deal(p.StepPoint);
    %     [q_list(1:n_stc).nDown] = deal(2);
    %     [q_list(1:n_stc).nUp] = deal(1);
    %     [q_list(1:n_stc).nTrial] = deal(1);
    %     [q_list(1:n_stc).RespList] = deal(nan(1, p.nTrials));
    %     [q_list(1:n_stc).OrisDiff] = deal(nan(1, p.nTrials));
    %     [q_list(1:n_stc).tmpDiff] = deal(nan);

    %     % repeat
    %     new_q_list = q_list;
    %     n_rep = max([p.designMat.stc_rep]);
    %     fn = fieldnames(q_list);
    %     for fn_idx = 1:length(fn)
    %         for rep_idx = 1:n_rep
    %             [new_q_list(n_stc*(rep_idx-1)+1:n_stc*rep_idx).(fn{fn_idx})] = deal(q_list.(fn{fn_idx}));
    %         end
    %     end
    %     tmp = num2cell(repelem(1:n_rep, n_stc));
    %     [new_q_list(1:n_stc*n_rep).stc_rep] = tmp{:};
    %     q_list = new_q_list;

    %     % save staircase
    %     save(stc_file, 'q_list');
    % end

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
% if p.runNr == 1
[windowPtr,windowRect] = Screen('OpenWindow', p.ScrNum, p.BackGrColor); % Open grey screen
%     save('tmp/windowInfo.mat', 'windowPtr', "windowRect");
% else
%     load('tmp/windowInfo.mat');
% end

Screen('BlendFunction', windowPtr, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');
Screen('TextFont', windowPtr, p.TextFont);
Screen('TextSize', windowPtr, p.TextSizePix);

if ~ isempty(p.CalibFile)
    p.HardwareCLUT = Screen('LoadCLUT',windowPtr);
    Screen('LoadCLUT',windowPtr, p.CLUT);
end

% HideCursor;
% ListenChar(2);

%% Call task script

try
    task_contrast_moa_train(p, windowPtr, windowRect);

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

