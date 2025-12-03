function runRetinotopy(configs, stim, type, direction)
arguments
    configs (1, :) cell
    stim (1, 1) struct
    type (1, 1) string = "Eccen"  % ['Polar', 'Eccen']
    direction (1, 1) string = "+"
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
%STIMULI:
Parameters.CheckerTF = 2;           %Update frequency of checkerboard in Hz;

%DESIGN:
TR = g.scanFrequency;               %Duration in s of 1 TR (most other times are multiples of this)

% Stimulus parameters
S.type = type; % ['Eccen', 'Polar']
S.direction = direction;  % ['+', '-']
S.nCycles = 2;                          % number of cycles in a run
S.cycleTime = 2;                          % in TRs


% Handle stimulus-specific settings
switch S.type
    case 'Polar'
        Parameters.Aperture='Wedge';                    % Stimulus type
        Parameters.Aperture_Width=72;                   % Width of wedge in degrees
        Parameters.rotationPerFrame=0;                     % No rotation back & forth 
    case 'Eccen'
        Parameters.Aperture='Ring';
        Parameters.Aperture_Width=d.windowRect(4)/8;    % Width of ring in pixels
        Parameters.rotationPerFrame=2;                     % Rotation back & forth 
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

% Flip initial fixation
Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
Screen('Flip', windowID);


%% Calculate onset times relative to SessStart
SessDur = S.cycleTime * S.nCycles * TR; %Session Duration in Seconds
SessEnd = SessStart + SessDur;

% Stimulus script (we have ON and OFF periods)
cycleOnsetTimes = SessStart + (0:S.cycleTime*TR:SessDur);

% RSVP script & timing stuff:
LetterOnsetTimes = SessStart + (L.initialDelay:L.duration+L.interval:...
    SessDur - L.duration - L.interval);
LetterOffsetTimes = LetterOnsetTimes + L.duration;

% Initialise current state as table with rows containing information about each frame
totalNFrames = SessDur * d.framerate;
frameInfo = table();
frameInfo.flipTime = nan(totalNFrames, 1);
if S.type == "Polar"; frameInfo.currAngle = nan(totalNFrames, 1); end
if S.type == "Eccen"; frameInfo.currRadius = nan(totalNFrames, 1); end
frameInfo.isInverse = nan(totalNFrames, 1);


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

nextFlipT = cycleOnsetTimes(1);
currAngle = 0;

flipIdx = 1;
cycleIdx = 1;
letterIdx = 1;
HasResponded = false;


%% Start loop
while nextFlipT < SessEnd
    cf = frameInfo(flipIdx, :);  % get reference to current frame of frameInfo table

    % Calculate time of next flip relative to start of the first cycle onset, and the current inversion state
    NextFlipTime = nextFlipT - SessStart; %Time of next flip relative to the start of the first cycle
    checkerInversionState = square(Parameters.CheckerTF*2*pi*NextFlipTime)/2+1.5;

    % Calculate the current cycle fraction and which part of the screen should be visible
    CycleFraction = NextFlipTime/(S.cycleTime*TR); %Keeps accumulating during mean luminance periods

    % Reset background (needed between cycles or you get weird artefacts)
    Screen('Fillrect', AppTexture, g.bgColor);

    % Update the current mask for each stimulus type
    if S.type == "Polar"
        % Calculate the current angle
        if S.direction == "+"; currAngle = 90 - Parameters.Aperture_Width/2 + CycleFraction * 360;
        else; currAngle = 90 - Parameters.Aperture_Width/2 - CycleFraction * 360; end
        cf.currAngle = mod(currAngle, 360);

        % Draw the wedge cutout
        Screen('FillArc', AppTexture, [0 0 0 0], CenterRect([0 0 repmat(StimRect(4),1,2)], d.windowRect), currAngle, Parameters.Aperture_Width); %Wedge
        CutOutDiam = fixDiamPix+elDiam; %Diameter in pixels
        CutOutRect = [0 0 CutOutDiam CutOutDiam];
        Screen('FillArc', AppTexture, [127 127 127], CenterRect(CutOutRect, d.windowRect), 0, 360); %Cutout around fixation

    elseif S.type == "Eccen"
        % Current scale is in pixels for eccen
        if S.direction == "+"; CurrScale = 0 + mod(NextFlipTime, S.cycleTime*TR)/(S.cycleTime*TR) * StimRect(4);
        else; CurrScale = StimRect(4) - mod(NextFlipTime, S.cycleTime*TR)/(S.cycleTime*TR) * StimRect(4); end            
        CurrScaleDeg = CurrScale / d.pixPerDeg;
        cf.currRadius = CurrScaleDeg/2; %The current (mean) radius of the ring

        % Draw 'outer' circle
        Screen('FillOval', AppTexture, [0 0 0 0], CenterRect([0 0 repmat(CurrScale+Parameters.Aperture_Width,1,2)], d.windowRect));

        % Draw the 'inner' circle which wraps around at the end of the cycle
        Screen('FillOval', AppTexture, [g.bgColor], CenterRect([0 0 repmat(CurrScale,1,2)], d.windowRect));
    end
    
    % Draw checkerboard, rotated by angle
    sinRotate = cos(NextFlipTime) * Parameters.rotationPerFrame;  % rotationPerFrame determined per shape (0 for eccen)
    Screen('DrawTexture', windowID, cbTextures(checkerInversionState), StimRect, CenterRect(StimRect, d.windowRect), currAngle+sinRotate); %Draw checkerboard            
    Screen('DrawTexture', windowID, AppTexture); %Draw aperture    
    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB); %Draw fixation    

    % Draw the current letter if during a presentation period
    if (letterIdx > 0) && (nextFlipT > LetterOnsetTimes(letterIdx)) && (nextFlipT < LetterOffsetTimes(letterIdx))
        Screen('DrawTexture', windowID, letterTextures(letterIdxs(letterIdx)));           
    end
    
    % Send call that we've finished drawing...
    Screen('DrawingFinished', windowID);
    
    % Handle responses
    keyhandler = keyhandler.update(true);
    while GetSecs < (nextFlipT - slack)
        keyhandler = keyhandler.update();
        if (keyhandler.downThisFrame(k.clockwise) || keyhandler.downThisFrame(k.anticlockwise)); HasResponded = true; end
    end
    
    % Schedule the flip and update parameters
    currFlip = Screen('Flip', windowID, nextFlipT-slack/2);
    nextFlipT = currFlip + RefreshDur;

    % Update cycleIdx when we change cycle
    if nextFlipT >= cycleOnsetTimes(cycleIdx+1); cycleIdx = cycleIdx + 1; end

    % Handle responses to letter 
    if (letterIdx < totalNLetters) && (nextFlipT > LetterOnsetTimes(letterIdx+1))
        letterIdx = letterIdx + 1;

        if HasResponded; Behaviour.Response(letterIdx) = 1; end
        HasResponded = false;
    end

    % Update frameInfo table
    cf.isInverse = checkerInversionState - 1;
    cf.flipTime = currFlip - SessStart;
    frameInfo(flipIdx, :) = cf;  % assign back to CurrState
    flipIdx = flipIdx + 1;
end

%% Dummys after end
Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
CurrTime = Screen('Flip', windowID);
while CurrTime < SessEnd
    WaitSecs(0.001);
    CurrTime = GetSecs;
end


%% Display behavioral feedback
Behaviour.Hit = (Behaviour.Response==1) & (Behaviour.isTarget==1);
Behaviour.Miss = (Behaviour.Response==0) & (Behaviour.isTarget==1);
Behaviour.FalseAlarm = (Behaviour.Response==1) & (Behaviour.isTarget==0);
Behaviour.CorrectRejection = (Behaviour.Response==0) & (Behaviour.isTarget==0);
disp(Behaviour)

end

