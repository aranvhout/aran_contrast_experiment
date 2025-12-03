function runRetinotopy(configs, stim)

% This code displays stimuli that enable mapping of population receptive
% fields (pRFs). Even more than with conventional retinotopic mapping, it
% is very important to know at each timepoint where on the screen these
% stimuli are, so a main feature of this code is that it stores these
% positions (which the old retinotopy code doesn't). However, the code is
% designed such that it is backwards compatible, i.e. it can also be used
% to do conventional retinotopic mapping.

%% Initialize
% Some initial settings
[g, d, t, s, pix, k] = configs{:}; % Unpack parameters

KbName('UnifyKeyNames');
% Restrict KbCheck to checking of ESCAPE key,:
EnabledKeys=[KbName('ESCAPE') KbName('1!') KbName('5%')]; %Escape key for interrruption, 1! for response, 5% for scanner trigger
% RestrictKeysForKbCheck(EnabledKeys);

%% REPLACE PROMPT WITH INPUTS HERE
Parameters.Direction = '+'; % [+, -]
Parameters.Stimulus = 'Eccen';  % [Eccen, Polar]
Parameters.Windows = true;
Parameters.Situation = 'MyPC';   % not sure what the options are 

% Hard code these variables for now 
Parameters.scrnum = 1;
Parameters.pixPerDeg = 30;
Parameters.frameHz = 60;

subj_id = 'S01';  % TODO change this
runnr = 1;
filename = ['d', string(datetime('now','Format','yyyy.MM.dd')), '_', subj_id, '_pRFrun', sprintf('%03d', runnr)];  % todo make sure file doesn't already exist (cancel if it does)

% Parameters.savepath = savepath;
Parameters.filename = filename;   

wrect = [0, 0, 1920, 1080];
Parameters.BgdColor = 127;
Parameters.FontName = 'Verdana';
Parameters.FontSize = 0.5; %In degrees :)

%FIXATION:
Parameters.fixDiamDeg = 0.50;

%STIMULI:
Parameters.CheckerTF = 2;           %Update frequency of checkerboard in Hz;
Parameters.BarWidth = 1;            %Diameter of bar stimulus in degrees (this may need to become dependent on screen size)
Parameters.PosDirections = 0:45:315;%Possible directions for the bar stimulus


%RSVP TASK:
Parameters.targetProb = 0.2;
Parameters.LetterSet = {'A', 'H', 'I', 'N', 'T', 'V', 'W', 'X', 'Y', 'Z'};
Parameters.targetSet = {'X','Z'};

Parameters.LetterColour = [255 255 0];
Parameters.FontSize = 0.6; %Font size in degrees
Parameters.FontName = 'Verdana';

Parameters.FontSizePix = floor(Parameters.FontSize*Parameters.pixPerDeg);
if Parameters.Windows, Parameters.FontSizePix = round(Parameters.FontSizePix * 72/96); end %Fix the Mac/Windows font size problem 
if mod(Parameters.FontSizePix,2), Parameters.FontSizePix = Parameters.FontSizePix + 1; end %Make sure the font size is an even number

Parameters.LetterSpacing = 0.5;     %How much time between letters? (these times are all in seconds)
Parameters.LetterPresDur = 0.5;     %How long does each letter stay on screen for?
Parameters.LetterPresStart = 0.5;   %How soon into the cycling should the task start?

%DESIGN:
Parameters.TR = 1.5;                  %Duration in s of 1 TR (most other times are multiples of this)
Parameters.StimulusOnPeriod = 24;   %Duration in TRs of each stimulus ON period
Parameters.StimulusOffPeriod = 0;   %Duration in TRs of each stimulus OFF period
Parameters.StimulusCycle = 24;      %Duration in TRs of one stimulus cycle;

Parameters.nCycles = 8;             %Number of stimulus cycles
% Parameters.nStepsPerCycle = 12;     %Number of steps in which each stimulus cycle is completed. If left empty, cycling is performed smoothly (i.e. position is updated every [other] frame)
Parameters.nStepsPerCycle = Parameters.StimulusCycle; %Number of steps per stimulus cycle is locked to the number of TRs in each cycle, i.e. 1 step = 1 TR

switch Parameters.Stimulus
    case 'Polar'
        Parameters.Aperture='Wedge';            % Stimulus type
        Parameters.Aperture_Width=72;           % Width of wedge in degrees
        Parameters.Rotate_Stimulus=true;        % Does checkerboard rotate with aperture?
        Parameters.Sine_Rotation=0;             % No rotation back & forth 
    case 'Eccen'
        Parameters.Aperture='Ring';
        Parameters.Aperture_Width=wrect(4)/8;   % Width of ring in pixels
        Parameters.Rotate_Stimulus=false;       % Does checkerboard rotate with aperture?
        Parameters.Sine_Rotation=2;             % Rotation back & forth 
end

Parameters.DummysBef = 0;           %Dummy volumes before first trial
Parameters.DummysAft = 0;           %Dummy volumes after last trial

%RANDOMIZATION:
Parameters.RandSeed = sum(100*clock); 

%% Final settings before we silence input

ListenChar(2); %Now that information has been entered, stop characters leaking through                             

%% Set the orientations for Bar stimulus
if strcmp(Parameters.Stimulus, 'Bar')
    
    nrpts = ceil(Parameters.nCycles/length(Parameters.PosDirections));
    shuffled = false;
    while ~shuffled
        DirList = Shuffle(repmat(Parameters.PosDirections', nrpts, 1));
        %Check if adjacent orientations don't differ by 180 degrees as they
        %can end and start at same place, thereby inducing a bias
        if ~any(abs(diff(DirList))==180), shuffled = true; end
    end
   
    if ~isempty(Parameters.nStepsPerCycle)
        stepfractions_in = linspace(0, 1, Parameters.nStepsPerCycle+1);
        stepfractions_in(end) = []; %These two variables determine how values of CycleFraction are mapped onto stimulus steps
        stepfractions_out = linspace(0, 1, Parameters.nStepsPerCycle);        
    end
end


try

%% Open Window

Parameters.numVols = Parameters.nCycles*Parameters.StimulusCycle+Parameters.DummysBef+Parameters.DummysAft;
fprintf(['\nNumber of volumes: ', num2str(Parameters.numVols), '\n']);
WaitSecs(1);

Parameters.FontSize = round(Parameters.FontSize*Parameters.pixPerDeg);
if Parameters.Windows, Parameters.FontSize = round(Parameters.FontSize * 72/96); end %Fix the Mac/Windows font size problem 

Screen('Preference', 'DefaultFontName', Parameters.FontName);
Screen('Preference', 'DefaultFontSize', Parameters.FontSizePix);
Screen('Preference', 'DefaultFontStyle', 1); %Makes it bold-faced

[wptr, wrect] = Screen('OpenWindow', Parameters.scrnum, Parameters.BgdColor);
[cx, cy] = RectCenter(wrect);
scr_centre = [cx cy];
Screen('BlendFunction', wptr, GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);

Screen('TextFont', wptr, Parameters.FontName);
Screen('TextSize', wptr, Parameters.FontSizePix);

RefreshDur = Screen('GetFlipInterval',wptr);
slack = RefreshDur/2;

HideCursor;

%% Initialize Aperture texture
if ~strcmp(Parameters.Stimulus, 'Bar')
    AppTexture = Screen('MakeTexture', wptr, 127 * ones(wrect([4 3])));
end

%% Make fixation bullseye
fixDiamPix = pix.fixRad * 2; 
elDiam = floor(fixDiamPix/3);


%% Put fixation + text on screen
%This allows subjects to start fixating while stimuli are being created

Screen('DrawTexture', wptr, stimuli.fix.texture, [], stimuli.fix.BB);
DrawFormattedText(wptr, 'Creating stimuli...', 50, 50, 255);
Screen('Flip', wptr);


%% Generate checkerboard movie (if necessary)
if ~strcmp(Parameters.Stimulus, 'Bar')
    Checkerboard = GenCheckerboard(wrect(4));
    StimRect = [0 0 size(Checkerboard.Stimulus,2) size(Checkerboard.Stimulus,1)];
    Checkerboard.Stimulus(:,:,2) = uint8(InvertContrastAbs(AbsImage(Checkerboard.Stimulus))*255);
    BgdTextures = zeros(StimRect(4),StimRect(3),size(Checkerboard.Stimulus,3));
    for f = 1:size(Checkerboard.Stimulus, 3)
        BgdTextures(f) = Screen('MakeTexture', wptr, Checkerboard.Stimulus(:,:,f));    
    end
end


%% Generate bar stimulus (if necessary)

if strcmp(Parameters.Stimulus, 'Bar')
    BarWidthPix = roundEven(wrect(4)/8); %Bar width equals 1/4 of the stimulus radius (i.e. 1/8 the diameter; Dumoulin * Wandell, 2008)
    CheckerWidthPix = BarWidthPix/2;    
    Parameters.ActualBarWidth = BarWidthPix/Parameters.pixPerDeg;

    bar = checkerboard(CheckerWidthPix, 1, ceil(0.5*wrect(4)/CheckerWidthPix)); %Multiplying by 2 generates an image that's twice the size, for aliasing purposes.
    bar = bar>0.5; %Convert gray to white
    bar(:,:,2) = 1-bar; %Second frame has inverted contrast
    bar = bar*255; %Resample to [0 255]
    BarRect = [0 0 size(bar, 2) size(bar, 1)];

    BarTextures(1) = Screen('MakeTexture', wptr, bar(:,:,1));
    BarTextures(2) = Screen('MakeTexture', wptr, bar(:,:,2));

    CyclePix = wrect(4) - BarWidthPix; %Since the stimulus appears at t0 at full width
    Parameters.CycleDeg = CyclePix/Parameters.pixPerDeg;
    if ~isempty(Parameters.nStepsPerCycle), Parameters.StepDeg = Parameters.CycleDeg/(Parameters.nStepsPerCycle-1); end
    
%% Generate circular aperture for bar

    [X,Y] = meshgrid(-wrect(3)/2:wrect(3)/2, -wrect(4)/2:wrect(4)/2);
    eccen = sqrt(X.^2+Y.^2);
    img = (eccen > wrect(4)/2)*255;
    app(:,:,1) = ones(size(img))*Parameters.BgdColor;
    app(:,:,2) = img;
    AppTexture = Screen('MakeTexture', wptr, app);
    
end

%% Create RSVP stimuli
Parameters.distractSet = Parameters.LetterSet(~ismember(Parameters.LetterSet, Parameters.targetSet));      %Select as distractors all letters which aren't in the targetSet             
Parameters.LetterSet = [Parameters.targetSet, Parameters.distractSet];                                                %LetterSet is reinitialized to have targets at the front

LetterTextures = zeros(length(Parameters.LetterSet),1);
for i = 1:length(Parameters.LetterSet)     %Pre-draw letter textures
    Letter = Parameters.LetterSet{i};
    LetterRect = Screen('TextBounds',wptr,Letter);    
    Bgd = zeros(LetterRect(4),LetterRect(3),2);
    LetterTextures(i) = Screen('MakeTexture',wptr,Bgd);
    Screen('DrawText',LetterTextures(i),Letter,0,0,Parameters.LetterColour);
end

%% Start execution (synchronized to scanner)

switch Parameters.Situation
    case {'Prisma', 'Skyra'}
        msg = 'Waiting for scanner...';
        sx = 50;
        sy = 50;
        Screen('DrawTexture', wptr, stimuli.fix.texture, [], stimuli.fix.BB);
    otherwise
        RestrictKeysForKbCheck([]); % Reenable all keys for KbCheck
        msg = 'Press any key to begin...';        
        sx = 'center';
        sy = 'center';
end

DrawFormattedText(wptr, msg, sx, sy, 255);
Screen('Flip', wptr);

SessStart = waitTrigger(Parameters.Situation); 

Screen('DrawTexture', wptr, stimuli.fix.texture, [], stimuli.fix.BB); %Remove text from screen
Screen('Flip', wptr); %This gives us our first timestamp

%% Calculate onset times relative to SessStart
% This all happens during the dummy volumes. Scripts are all in absolute
% time so we can compare them directly to flip time stamps.

StimPeriod = Parameters.StimulusOnPeriod+Parameters.StimulusOffPeriod;
SessDur = StimPeriod*Parameters.nCycles*Parameters.TR; %Session Duration in Seconds
SessEnd = SessStart + Parameters.DummysBef*Parameters.TR + SessDur;

% Stimulus script (we have ON and OFF periods)
StimulusOnsetTimes = SessStart + Parameters.DummysBef*Parameters.TR + (0:StimPeriod*Parameters.TR:SessDur);
StimulusOffsetTimes = SessStart + Parameters.DummysBef*Parameters.TR + (Parameters.StimulusOnPeriod*Parameters.TR:...
    StimPeriod*Parameters.TR:StimPeriod*Parameters.TR*Parameters.nCycles);

% RSVP script & timing stuff:
LetterOnsetTimes = SessStart + Parameters.DummysBef*Parameters.TR + (Parameters.LetterPresStart:Parameters.LetterPresDur+Parameters.LetterSpacing:...
    SessDur - Parameters.LetterPresDur - Parameters.LetterSpacing);
LetterOffsetTimes = LetterOnsetTimes + Parameters.LetterPresDur;

num_Pres = length(LetterOnsetTimes);
targetInd = 1:length(Parameters.targetSet);
distractInd = length(Parameters.targetSet)+1:length(Parameters.LetterSet);
LetterInd = Shuffle([repmat(targetInd,1,ceil(num_Pres*Parameters.targetProb/length(targetInd))), repmat(distractInd,1,ceil(num_Pres*(1-Parameters.targetProb)/length(distractInd)))]);
LetterInd(num_Pres+1:end) = [];

Behaviour.Letters = Parameters.LetterSet(LetterInd);
Behaviour.isTarget = ismember(LetterInd,1:length(Parameters.targetSet))';    %Targets always have indices 1:length(targetSet), e.g. 1 & 2 for 2 targets  

%% Stimulus loop
% This is frame-based. We update the screen every frame. Between
% updates, we decide what the contents should be for the next refresh. The
% only special flip is the very first one, which we want to make sure
% occurs as shortly after the requested onset of the first stimulation
% period as possible.

NextFlip = StimulusOnsetTimes(1);

old_step_idx = 0;
step_idx = 0;
stimperiod_idx = 0;
letter_idx = 0;
HasResponded = false;
Behaviour.Response = zeros(length(LetterInd),1);
CurrState = [];

while NextFlip < SessEnd
            
    %%%%%%%%%%%%%%%%%%%%%%%%% DYNAMICS %%%%%%%%%%%%%%%%%%%%%%%%%
    if stimperiod_idx < length(StimulusOnsetTimes) %Only attempt to update the index if the current isn't the last       
        if NextFlip >= StimulusOnsetTimes(stimperiod_idx+1) 
            stimperiod_idx = stimperiod_idx + 1; %If we are in the ON time of the next stimulus period, update the period idx 
            step_idx = 1;
        end 
    end
    NextFlipTime = NextFlip - SessStart - Parameters.DummysBef*Parameters.TR; %Time of next flip relative to the start of the first cycle
    checker_contrast_idx = square(Parameters.CheckerTF*2*pi*NextFlipTime)/2+1.5;
    if strcmp(Parameters.Stimulus, 'Bar')        
        CycleFraction = min(max(0, (NextFlip-StimulusOnsetTimes(stimperiod_idx))/(Parameters.StimulusCycle*Parameters.TR)), 1); %Explicitly limited to [0 1] and resets in each stimulus period
        if ~isempty(Parameters.nStepsPerCycle)            
            step_idx = find(CycleFraction >= stepfractions_in, 1, 'last' );
            CycleFraction = stepfractions_out(step_idx);
        end        
    else
        CycleFraction = NextFlipTime/(Parameters.StimulusCycle*Parameters.TR); %Keeps accumulating during mean luminance periods
    end
    switch Parameters.Stimulus
        case 'Polar'
            if strcmpi(Parameters.Direction, '+')
                CurrAngle = 90 - Parameters.Aperture_Width/2 + CycleFraction * 360;
            elseif strcmpi(Parameters.Direction, '-')
                CurrAngle = 90 - Parameters.Aperture_Width/2 - CycleFraction * 360;
            end            
            CurrPos = mod(CurrAngle, 360); %For storage in CurrState
        case 'Eccen'
            if strcmpi(Parameters.Direction, '+')
                CurrScale = 0 + mod(NextFlipTime, Parameters.StimulusCycle*Parameters.TR)/(Parameters.StimulusCycle*Parameters.TR) * StimRect(4); %This is in pixels
            elseif strcmpi(Parameters.Direction, '-')
                CurrScale = StimRect(4) - mod(NextFlipTime, Parameters.StimulusCycle*Parameters.TR)/(Parameters.StimulusCycle*Parameters.TR) * StimRect(4);
            end            
            CurrScaleDeg = CurrScale / Parameters.pixPerDeg;
            CurrPos = CurrScaleDeg/2; %The current (mean) radius of the ring
        case 'Bar'
            BarPosPol = (CycleFraction-0.5)*CyclePix*exp(1i*(DirList(stimperiod_idx)/360*2*pi));
            BarPos = scr_centre + [imag(BarPosPol) real(BarPosPol)];
            CurrBarRect = CenterRectOnPoint(BarRect, BarPos(1), BarPos(2));      
            CurrPos = [BarPos(1) wrect(4)-BarPos(2)]; %This makes it so that the lower left hand corner is (0,0) rather than the upper left (i.e. y is increasing in the up direction)
    end
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    
    
    %%%%%%%%%%%%%%%%%%%%% UPDATE APERTURE %%%%%%%%%%%%%%%%%%%%%%       
    if NextFlip >= StimulusOnsetTimes(stimperiod_idx) && NextFlip < StimulusOffsetTimes(stimperiod_idx)
        %We only need to do this computation when we are in an ON period
        stim_on = true;
        
        if ~strcmp(Parameters.Stimulus, 'Bar')
            Screen('Fillrect', AppTexture, Parameters.BgdColor);

            if strcmpi(Parameters.Aperture, 'Ring')
                Screen('FillOval', AppTexture, [0 0 0 0], CenterRect([0 0 repmat(CurrScale+Parameters.Aperture_Width,1,2)], wrect)); %Outer circle
                Screen('FillOval', AppTexture, [Parameters.BgdColor], CenterRect([0 0 repmat(CurrScale,1,2)], wrect)); %Inner circle
                % Wrapping around?
                WrapAround = CurrScale+Parameters.Aperture_Width-StimRect(4); %This is the "excess radius" which is spilling off the screen
                if WrapAround < 0
                    WrapAround = 0;
                end
                Screen('FillOval', AppTexture, [0 0 0 0], CenterRect([0 0 repmat(WrapAround,1,2)], wrect));
            elseif strcmpi(Parameters.Aperture, 'Wedge')
                Screen('FillArc', AppTexture, [0 0 0 0], CenterRect([0 0 repmat(StimRect(4),1,2)], wrect), CurrAngle, Parameters.Aperture_Width); %Wedge
                CutOutDiam = fixDiamPix+elDiam; %Diameter in pixels
                CutOutRect = [0 0 CutOutDiam CutOutDiam];
                Screen('FillArc', AppTexture, [127 127 127], CenterRect(CutOutRect, wrect), 0, 360); %Cutout around fixation
            end
        end
    else
        stim_on = false;
    end
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    
    
    
    %%%%%%%%%%%%%%%%%%%%%% DRAW STIMULUS %%%%%%%%%%%%%%%%%%%%%%%
    if stim_on
        if ~strcmp(Parameters.Stimulus, 'Bar')
            if Parameters.Rotate_Stimulus
                BgdAngle = CurrAngle;
            else        
                BgdAngle = 0;
            end    
            SineRotate = cos(NextFlipTime) * Parameters.Sine_Rotation;    % Rotate background movie?        
            Screen('DrawTexture', wptr, BgdTextures(checker_contrast_idx), StimRect, CenterRect(StimRect, wrect), BgdAngle+SineRotate); %Draw checkerboard            
        else
            Screen('DrawTexture', wptr, BarTextures(checker_contrast_idx), [], CurrBarRect, -DirList(stimperiod_idx));            
        end
    end
    Screen('DrawTexture', wptr, AppTexture); %Draw aperture    
    Screen('DrawTexture', wptr, stimuli.fix.texture, [], stimuli.fix.BB); %Draw fixation    
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    
        
    %%%%%%%%%%%%%%%%%%%% LETTER PRESENTATION %%%%%%%%%%%%%%%%%%%%
    if letter_idx < length(LetterInd) %Only attempt to update the index if the current isn't the last       
        if NextFlip > LetterOnsetTimes(letter_idx+1)
            if letter_idx > 0 && HasResponded, Behaviour.Response(letter_idx) = 1; end
            letter_idx = letter_idx + 1;            
            HasResponded = false;            
        end
    end
    if letter_idx > 0
        if NextFlip > LetterOnsetTimes(letter_idx) && NextFlip < LetterOffsetTimes(letter_idx)        
            Screen('DrawTexture', wptr, LetterTextures(LetterInd(letter_idx)));        
        end    
    end
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
        
    Screen('DrawingFinished', wptr);
    
    %%%%%%%%%%%%%%%% CHECK KEYBOARD FOR RESPONSE %%%%%%%%%%%%%%%%    
    CurrTime = GetSecs;    
    while CurrTime < NextFlip - slack;
        [keyIsDown, secs, keyCode] = KbCheck(-3);
        if keyIsDown
            keys = KbName(keyCode);  
            if ~iscell(keys)
                if strcmp(keys, '1!')
                    HasResponded = true;
                elseif strcmpi(keys, 'ESCAPE')
                    error('Execution terminated by user');
                end
            end            
        end
        CurrTime = secs;
    end        
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    
    
    %%%%%%%%%%%%%%%%%%%%%% FLIP THE SCREEN %%%%%%%%%%%%%%%%%%%%%%    
    LastFlip = Screen('Flip', wptr, NextFlip-slack/2);     
    FlipTime = LastFlip - SessStart;    
    if strcmp(Parameters.Stimulus, 'Bar'), direc = DirList(stimperiod_idx); else direc = []; end
    if ~isempty(Parameters.nStepsPerCycle)
        %If we're not moving the stimulus in discrete steps, we want to
        %record its position at every frame refresh
        CurrState = [CurrState; [FlipTime, stim_on, CurrPos, checker_contrast_idx, direc]]; %This is a matrix that is updated after every refresh. It contains a table with timestamps in the first column, and the state of the world in the other columns
    else
        %If we are moving in discrete steps, then we only want to record
        %the position for each step
        if step_idx ~= old_step_idx
            CurrState = [CurrState; FlipTime, stim_on, CurrPos, direc];
            old_step_idx = step_idx;
        end        
    end
    NextFlip = LastFlip + RefreshDur;
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
end

%% Dummys after end
Screen('DrawTexture', wptr, stimuli.fix.texture, [], stimuli.fix.BB);
CurrTime = Screen('Flip', wptr);
while CurrTime < SessEnd + Parameters.DummysAft*Parameters.TR
    WaitSecs(0.001);
    CurrTime = GetSecs;
end

%% Save & Clean up

% save([Parameters.savepath, Parameters.filename]); %save *everything*
% TODO make sure it saves again

ShowCursor;
Screen('Close');    %This closes all textures (should be done before CloseAll to prevent PTB whining)
Screen('CloseAll');
RestrictKeysForKbCheck([]); % Reenable all keys for KbCheck
ListenChar(0);

%% Behavioural feedback
Behaviour.Hit = (Behaviour.Response==1) & (Behaviour.isTarget==1);
Behaviour.Miss = (Behaviour.Response==0) & (Behaviour.isTarget==1);
Behaviour.FalseAlarm = (Behaviour.Response==1) & (Behaviour.isTarget==0);
Behaviour.CorrectRejection = (Behaviour.Response==0) & (Behaviour.isTarget==0);
fprintf('\n--BEHAVIOURAL DATA FOR THIS RUN--\n');
fprintf(['Hits:\t\t\t', num2str(sum(Behaviour.Hit)/sum(Behaviour.isTarget)*100), '%%\n']);
fprintf(['Misses:\t\t\t', num2str(sum(Behaviour.Miss)/sum(Behaviour.isTarget)*100), '%%\n']);
fprintf(['False Alarms:\t\t', num2str(sum(Behaviour.FalseAlarm)/sum(~Behaviour.isTarget)*100), '%%\n']);
fprintf(['Correct Rejections:\t', num2str(sum(Behaviour.CorrectRejection)/sum(~Behaviour.isTarget)*100), '%%\n\n']);


catch ME
    ShowCursor;
%     if Parameters.Situation ~= 0, Screen('LoadCLUT', Parameters.scrnum, HardwareCLUT); end
    Screen('Close');
    Screen('CloseAll'); 
    RestrictKeysForKbCheck([]); % Reenable all keys for KbCheck
    save DebugSaveFile;
    ListenChar(0);
    rethrow(ME);
end


end

