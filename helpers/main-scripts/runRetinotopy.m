function runRetinotopy(configs, stim, type)
arguments
    configs (1, :) cell
    stim (1, 1) struct
    type (1, :) char = 'Eccen'  % ['Polar', 'Eccen']
end

% This code displays stimuli that enable mapping of population receptive
% fields (pRFs). Even more than with conventional retinotopic mapping, it
% is very important to know at each timepoint where on the screen these
% stimuli are, so a main feature of this code is that it stores these
% positions (which the old retinotopy code doesn't). However, the code is
% designed such that it is backwards compatible, i.e. it can also be used
% to do conventional retinotopic mapping.

% ORIGINAL SETTINGS
% S.nCycles = 8;                          % number of cycles in a run
% S.onTime = 24;                          % in TRs
% S.offTime = 0;                          % in TRs


% TODO pass in filehandler and save data if file doesn't exist

%% Initialize
% Some initial settings
[g, d, t, s, pix, k] = configs{:}; % Unpack parameters
windowID = d.windowID;
winH = d.windowRect(4);  % window height
keyhandler = KeyHandler(k.quit);  % initialise keyhandler


%% First we draw fixation to the screen so participants can already be looking
Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
Screen('Flip', windowID);


%% REPLACE PROMPT WITH INPUTS HERE
Parameters.Direction = '+'; % [+, -]
Parameters.Stimulus = type;  % [Eccen, Polar]

%STIMULI:
Parameters.CheckerTF = 2;           %Update frequency of checkerboard in Hz;

%DESIGN:
TR = g.scanFrequency;               %Duration in s of 1 TR (most other times are multiples of this)

% Stimulus parameters
S.nCycles = 2;                          % number of cycles in a run
S.onTime = 2;                          % in TRs
S.offTime = 0;                          % in TRs
S.cycleTime = S.onTime + S.offTime;     % in TRs

Parameters.nStepsPerCycle = S.cycleTime; %Number of steps per stimulus cycle is locked to the number of TRs in each cycle, i.e. 1 step = 1 TR

switch Parameters.Stimulus
    case 'Polar'
        Parameters.Aperture='Wedge';            % Stimulus type
        Parameters.Aperture_Width=72;           % Width of wedge in degrees
        Parameters.Rotate_Stimulus=true;        % Does checkerboard rotate with aperture?
        Parameters.Sine_Rotation=0;             % No rotation back & forth 
    case 'Eccen'
        Parameters.Aperture='Ring';
        Parameters.Aperture_Width=d.windowRect(4)/8;   % Width of ring in pixels
        Parameters.Rotate_Stimulus=false;       % Does checkerboard rotate with aperture?
        Parameters.Sine_Rotation=2;             % Rotation back & forth 
end

% Letter 'RSVP' task parameters:
L.distractors = ["A", "H", "I", "N", "T", "V", "W", "Y"];
L.targets = ["X","Z"];
L.all = [ L.targets, L.distractors ];

L.color = [255 255 0];  % Color of the letters (yellow)
L.duration = 0.5;       % How much time between letters (s0)     
L.interval = 0.5;       % How long does each letter stay on screen for (s)
L.initialDelay = 0.5;   % How soon into the cycling should the task start (s)


% Initialise number of volumes (what is a volume?)
Parameters.numVols = S.nCycles*S.cycleTime;
fprintf(['\nNumber of volumes: ', num2str(Parameters.numVols), '\n']);

% Get refresh rate
RefreshDur = 1/d.framerate;
slack = RefreshDur/2;

% Fixation settings
fixDiamPix = pix.fixRad * 2; 
elDiam = floor(fixDiamPix/3);

% Checkerboard settings
checkEccen = 7;
checkAngle = 5;

% StimRect of checkerboard
StimRect = [0 0 winH winH];


%% Initialise stimulus textures
% Initialise aperture texture
AppTexture = Screen('MakeTexture', windowID, 127 * ones(d.windowRect([4 3])));

% Create winH x winH checkerboard textures (normal and inverse)
cbTextures = zeros(winH, winH, 2);
cb = cc2(winH/2, checkEccen, checkAngle);
cbTextures(1) = Screen('MakeTexture', windowID, cb);

cbInv = cc2(winH/2, checkEccen, checkAngle, true);  % create inverse checkerboard
cbTextures(2) = Screen('MakeTexture', windowID, cbInv);
      
% Create letter textures
letterTextures = zeros(1, length(L.all));
for i = 1 : length(L.all)
    l = char(L.all(i));

    % Get size of each letter as drawn to screen in pix
    letterRect = ceil(Screen('TextBounds', windowID, l));

    % Create texture for each letter
    letterBg = zeros(letterRect(4), letterRect(3), 2);
    letterTextures(i) = Screen('MakeTexture', windowID, letterBg);
    Screen('DrawText', letterTextures(i), l, 0, 0, L.color);  % not sure why we have to draw but we do
end


%% WAIT FOR TRIGGER AND PRESENT TEXT ON SCREEN
textY = winH/2 + (0.1*winH);
DrawFormattedText(windowID, char("Waiting for scanner..."), 'center', textY, 0);

% Draw texture and flip screen
Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
Screen('Flip', windowID);

% Handle second wait until trigger
keyhandler = keyhandler.update(true);  % update before new waits to reset any held down keys
while true
    keyhandler = keyhandler.update(); % Reset so we need a new keypress
    if (g.inScanner && keyhandler.downThisFrame(k.trigger)) || (~g.inScanner && (keyhandler.downThisFrame(k.clockwise) || keyhandler.downThisFrame(k.anticlockwise))); break; end
end
SessStart = GetSecs();

Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
Screen('Flip', windowID); %This gives us our first timestamp


%% Calculate onset times relative to SessStart
StimPeriod = S.onTime + S.offTime;
SessDur = StimPeriod * S.nCycles * TR; %Session Duration in Seconds
SessEnd = SessStart + SessDur;

% Stimulus script (we have ON and OFF periods)
StimulusOnsetTimes = SessStart + (0:StimPeriod*TR:SessDur);
StimulusOffsetTimes = SessStart + (S.onTime*TR:...
    StimPeriod*TR:StimPeriod*TR*S.nCycles);

% RSVP script & timing stuff:
LetterOnsetTimes = SessStart + (L.initialDelay:L.duration+L.interval:...
    SessDur - L.duration - L.interval);
LetterOffsetTimes = LetterOnsetTimes + L.duration;


%% Initialise letter order
% First we figure out how many targets and distractors we need
% We repeat the array until we have enough sets, shuffle, and then crop. 
% This ensures that the proportions stay the same but uneven values are handled nicely

% A set contains all distractors and all targets
totalNLetters = length(LetterOnsetTimes);
nSets = ceil(length(LetterOnsetTimes) / length(L.all));

% Create nLetters * nSets matrix and shuffle rows (shuffles each set)
letterIdxs = repmat((1:length(L.all)), nSets, 1);

% Iterate through rows; shuffle and then flip if the starting letter is the same as the previous ending letter, ensures no duplicates
for i = 1:size(letterIdxs,1)
    letterIdxs(i,:) = letterIdxs(i, randperm(size(letterIdxs, 2)));

    % flip if the first idx of this row is the same as the previous idk of the last row
    if (i ~= 1) && (letterIdxs(i, 1) == letterIdxs(i-1, end)); letterIdxs(i, :) = fliplr(letterIdxs(i, :)); end
end

% Return to single dimension and crop
letterIdxs = letterIdxs(:);
letterIdxs = letterIdxs(1:totalNLetters);


%% Initialise behavioral feedback table
Behaviour = table();
Behaviour.isTarget = ismember(letterIdxs, 1:length(L.targets));
Behaviour.Response = zeros(length(letterIdxs), 1);


%% Start Stimulus loop
% This is frame-based. We update the screen every frame. Between
% updates, we decide what the contents should be for the next refresh. The
% only special flip is the very first one, which we want to make sure
% occurs as shortly after the requested onset of the first stimulation
% period as possible.

NextFlip = StimulusOnsetTimes(1);
stimperiod_idx = 0;
letter_idx = 0;
HasResponded = false;


%% Initialise current state as table with rows containing information about each frame
totalNFrames = S.cycleTime * S.nCycles * TR * d.framerate;
CurrState = table();
CurrState.flipTime = nan(totalNFrames, 1);
CurrState.stim_on = nan(totalNFrames, 1);
CurrState.CurrPos = nan(totalNFrames, 1);
CurrState.checker_contrast_idx = nan(totalNFrames, 1);


%% Start loop
flipIdx = 1;
while NextFlip < SessEnd
    cs = CurrState(flipIdx, :);  % get reference to current row of CurrState table
            
    %%%%%%%%%%%%%%%%%%%%%%%%% DYNAMICS %%%%%%%%%%%%%%%%%%%%%%%%%
    if stimperiod_idx < length(StimulusOnsetTimes) %Only attempt to update the index if the current isn't the last       
        if NextFlip >= StimulusOnsetTimes(stimperiod_idx+1) 
            stimperiod_idx = stimperiod_idx + 1; %If we are in the ON time of the next stimulus period, update the period idx 
        end 
    end

    NextFlipTime = NextFlip - SessStart; %Time of next flip relative to the start of the first cycle
    cs.checker_contrast_idx = square(Parameters.CheckerTF*2*pi*NextFlipTime)/2+1.5;

    CycleFraction = NextFlipTime/(S.cycleTime*TR); %Keeps accumulating during mean luminance periods
    switch Parameters.Stimulus
        case 'Polar'
            if strcmpi(Parameters.Direction, '+')
                CurrAngle = 90 - Parameters.Aperture_Width/2 + CycleFraction * 360;
            elseif strcmpi(Parameters.Direction, '-')
                CurrAngle = 90 - Parameters.Aperture_Width/2 - CycleFraction * 360;
            end            
            cs.CurrPos = mod(CurrAngle, 360); %For storage in CurrState

        case 'Eccen'
            if strcmpi(Parameters.Direction, '+')
                CurrScale = 0 + mod(NextFlipTime, S.cycleTime*TR)/(S.cycleTime*TR) * StimRect(4); %This is in pixels
            elseif strcmpi(Parameters.Direction, '-')
                CurrScale = StimRect(4) - mod(NextFlipTime, S.cycleTime*TR)/(S.cycleTime*TR) * StimRect(4);
            end            
            CurrScaleDeg = CurrScale / d.pixPerDeg;
            cs.CurrPos = CurrScaleDeg/2; %The current (mean) radius of the ring
    end
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    
    
    %%%%%%%%%%%%%%%%%%%%% UPDATE APERTURE %%%%%%%%%%%%%%%%%%%%%%       
    if NextFlip >= StimulusOnsetTimes(stimperiod_idx) && NextFlip < StimulusOffsetTimes(stimperiod_idx)
        %We only need to do this computation when we are in an ON period
        cs.stim_on = true;
        
        if ~strcmp(Parameters.Stimulus, 'Bar')
            Screen('Fillrect', AppTexture, g.bgColor);

            if strcmpi(Parameters.Aperture, 'Ring')
                Screen('FillOval', AppTexture, [0 0 0 0], CenterRect([0 0 repmat(CurrScale+Parameters.Aperture_Width,1,2)], d.windowRect)); %Outer circle
                Screen('FillOval', AppTexture, [g.bgColor], CenterRect([0 0 repmat(CurrScale,1,2)], d.windowRect)); %Inner circle
                % Wrapping around?
                WrapAround = CurrScale+Parameters.Aperture_Width-StimRect(4); %This is the "excess radius" which is spilling off the screen
                if WrapAround < 0
                    WrapAround = 0;
                end
                Screen('FillOval', AppTexture, [0 0 0 0], CenterRect([0 0 repmat(WrapAround,1,2)], d.windowRect));
            elseif strcmpi(Parameters.Aperture, 'Wedge')
                Screen('FillArc', AppTexture, [0 0 0 0], CenterRect([0 0 repmat(StimRect(4),1,2)], d.windowRect), CurrAngle, Parameters.Aperture_Width); %Wedge
                CutOutDiam = fixDiamPix+elDiam; %Diameter in pixels
                CutOutRect = [0 0 CutOutDiam CutOutDiam];
                Screen('FillArc', AppTexture, [127 127 127], CenterRect(CutOutRect, d.windowRect), 0, 360); %Cutout around fixation
            end
        end
    else
        cs.stim_on = false;
    end
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    
    
    
    %%%%%%%%%%%%%%%%%%%%%% DRAW STIMULUS %%%%%%%%%%%%%%%%%%%%%%%
    if cs.stim_on
        if Parameters.Rotate_Stimulus
            BgdAngle = CurrAngle;
        else        
            BgdAngle = 0;
        end    
        SineRotate = cos(NextFlipTime) * Parameters.Sine_Rotation;    % Rotate background movie?        
        Screen('DrawTexture', windowID, cbTextures(cs.checker_contrast_idx), StimRect, CenterRect(StimRect, d.windowRect), BgdAngle+SineRotate); %Draw checkerboard            
    end
    Screen('DrawTexture', windowID, AppTexture); %Draw aperture    
    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB); %Draw fixation    
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    
        
    %%%%%%%%%%%%%%%%%%%% LETTER PRESENTATION %%%%%%%%%%%%%%%%%%%%
    if letter_idx < totalNLetters %Only attempt to update the index if the current isn't the last       
        if NextFlip > LetterOnsetTimes(letter_idx+1)
            if letter_idx > 0 && HasResponded, Behaviour.Response(letter_idx) = 1; end
            letter_idx = letter_idx + 1;            
            HasResponded = false;            
        end
    end
    if letter_idx > 0
        if NextFlip > LetterOnsetTimes(letter_idx) && NextFlip < LetterOffsetTimes(letter_idx)        
            Screen('DrawTexture', windowID, letterTextures(letterIdxs(letter_idx)));        
        end    
    end
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
        
    Screen('DrawingFinished', windowID);
    
    %%%%%%%%%%%%%%%% CHECK KEYBOARD FOR quit %%%%%%%%%%%%%%%%    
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
    
    
    %%%%%%%%%%%%%%%%%%%%%% FLIP THE SCREEN %%%%%%%%%%%%%%%%%%%%%%    
    LastFlip = Screen('Flip', windowID, NextFlip-slack/2);
    NextFlip = LastFlip + RefreshDur;
    cs.flipTime = LastFlip - SessStart;
    CurrState(flipIdx, :) = cs;  % assign back to CurrState
    flipIdx = flipIdx + 1;
end

%% Dummys after end
Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
CurrTime = Screen('Flip', windowID);
while CurrTime < SessEnd
    WaitSecs(0.001);
    CurrTime = GetSecs;
end


%% Behavioural feedback
Behaviour.Hit = (Behaviour.Response==1) & (Behaviour.isTarget==1);
Behaviour.Miss = (Behaviour.Response==0) & (Behaviour.isTarget==1);
Behaviour.FalseAlarm = (Behaviour.Response==1) & (Behaviour.isTarget==0);
Behaviour.CorrectRejection = (Behaviour.Response==0) & (Behaviour.isTarget==0);


end

