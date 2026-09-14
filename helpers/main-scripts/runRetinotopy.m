function respFilepath = runRetinotopy(v)
% RUNRETINOTOPY runs a retinotopic mapping experiment with specified stimulus and settings
%
%   runRetinotopy(d, k, fixStim, ret, bgColor) executes a retinotopy protocol
%   using the given display, key mappings, fixation stimulus, and optional settingret.
%
%   INPUTS:
%       stim     - string, type of retinotopy stimulus to present. Options are: ["Polar", "Eccentric"]
%       dir      - string, direction of retinotopy stimulus. Options are: ["+", "-"]
%       d        - struct defining 'display' parameters:
%                     windowID       : numeric,rightRect identifier for an ACTIVE PsychToolbox display window
%                     windowRect     : numeric array [left top right bottom], size of the window in pixels
%                     framerate      : numeric, display refresh rate in Hz
%                     pixPerDeg      : numeric, pixels per degree of visual angle
%       k        - struct defining response keycodes:
%                     quit          : keycode for quitting the experiment
%                     trigger       : keycode for scanner trigger or start
%                     left          : keycode for left response
%                     right         : keycode for right response
%       fixStim  - struct defining the fixation stimulus parameters with fields:
%                     texture       : numeric, texture handle for the fixation stimulus
%                     BB            : numeric array [left top right bottom], bounding box of the stimulus
%       ret      - struct containing experiment timing and check parameters with fields:
%                     cycleTime            : numeric, duration of one stimulus cycle in seconds
%                     nCycles              : numeric, number of stimulus cycles to run
%                     ret.checkEccen           : numeric, Eccentricity for the fixation check
%                     ret.checkAngle           : numeric, angle for the fixation check
%                     ret.checkUpdateFrequency : numeric, frequency of fixation check updates in Hz
%                     scanTR               : numeric, repetition time of the scan in seconds
%       filepath - string, path to save the output data
%       bgColor  - numeric (1×1), background greyscale value (default 127)
%       seed     - numeric (1x1), random seed for this run (default NaN)

arguments
    v.stim (1, 1) string {mustBeMember(v.stim, ["Polar", "Eccentric"])}
    v.dir (1, 1) string {mustBeMember(v.dir, ["+", "-"])}
    v.d (1, 1) struct
    v.k (1, 1) struct
    v.fixStim (1, 1) struct
    v.ret (1, 1) struct
    v.filepath (1, 1) string
    v.bgColor (1, 1) = 127
    v.seed (1, 1) double = NaN
    v.runN (1, 1) double {mustBeInteger} = -1
end
% Set random seed if provided
if ~isnan(v.seed); rng(v.seed); end
    
% Unpack inputs
[d, k, fixStim, ret, filepath, bgColor] = deal(v.d, v.k, v.fixStim, v.ret, v.filepath, v.bgColor);

% Add separate variables into ret structure
ret.stim = v.stim; ret.isPos = (v.dir == "+");
fprintf(['\nNumber of TRs: ', num2str(ret.nCycles*ret.cycleTime), '\n']);
if ret.stim ~= "Polar" && ret.stim ~= "Eccentric"; error('Invalid stimulus type. Choose either "Polar" or "Eccentric".'); end

% Shorten names of frequently used variables
windowID = d.windowID;
winH = d.screenDimPx(2);  % window height
TR = ret.scanTR;

% Get refresh rate
frameDur = 1/d.framerate;
frameSlack = frameDur/2;  % By which point we should have called the next frame

% Fixation and cutout settings
fixDiamPix = fixStim.BB(3) - fixStim.BB(1);  % just read the diameter from the bounding box
fixBufferPix = floor(fixDiamPix/3);          % buffer around fixation where no stimulus is shown
cutoutDiam = fixDiamPix + fixBufferPix; %Diameter in pixels;

% stimRect of checkerboard
stimRect = [0 0 winH winH];

% Initialise keyhandler to record responses
keyhandler = KeyHandler(k.quit);  % initialise keyhandler


%% Define hard coded parameters
% Handle stimulus-specific parameters
if ret.stim == "Polar"
    ret.wedgeWidth = 72;          % width of wedge in degrees
    ret.rotationPerFrame = 0;     % rotation of the background (?) on each frame
elseif ret.stim == "Eccentric"
    ret.ringRadius = winH/8; % radius of ring in pixels
    ret.rotationPerFrame = 2;
end

% Letter task parameters:
L.distractors = ["A", "H", "I", "N", "T", "V", "W", "Y"];
L.targets = ["X","Z"];
L.all = [ L.targets, L.distractors ];

L.color = [255 255 0];  % Color of the letters (yellow)
L.duration = 0.5;       % How much time between letters (s0)     
L.interval = 0.5;       % How long does each letter stay on screen for (s)
L.initialDelay = 0.5;   % How soon into the cycling should the task start (s)


%% We immediately draw the fixation to the screen so participants can already be looking
% Define the phrasing of the targets text depending on how many targets there are
if isscalar(L.targets)
    resp_text = L.targets(1);
elseif length(L.targets) == 2
    resp_text = sprintf("%s or %s", strjoin(L.targets(1:end-1), ", "), L.targets(end));
else
    resp_text = sprintf("%s, or %s", strjoin(L.targets(1:end-1), ", "), L.targets(end));
end
resp_text = sprintf("Respond only if the letter is %s.", resp_text);  % keep the start always the same

textY = winH/2 + (0.1*winH);
DrawFormattedText(windowID, 'Waiting for scanner...', 'center', textY, 0);
DrawFormattedText(windowID, char(resp_text), 'center', winH/2-(0.1*winH), 0);

% Draw texture and flip screen
Screen('DrawTexture', windowID, fixStim.texture, [], fixStim.BB);
Screen('Flip', windowID);


%% Initialise stimulus textures
% Fix texture is already created

% Create winH x winH checkerboard textures (normal and inverse)
% cbTextures = zeros(winH, winH, 2);
cb = createCheckerboard(winH/2, ret.checkEccen, ret.checkAngle);
cbTextures(1) = Screen('MakeTexture', windowID, cb);

cbInv = createCheckerboard(winH/2, ret.checkEccen, ret.checkAngle, true);  % create inverse checkerboard
cbTextures(2) = Screen('MakeTexture', windowID, cbInv);
      
% Initialise background texture of all grey
apertureTexture = Screen('MakeTexture', windowID, 127 * ones(size(cb)));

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


%% Wait for initial trigger
[~, sessStart] = keyhandler.waitForKeypress(k.trigger);

% Flip initial fixation
Screen('DrawTexture', windowID, fixStim.texture, [], fixStim.BB);
Screen('Flip', windowID);


%% Calculate onset times relative to SessStart
sessDuration = ret.cycleTime * ret.nCycles * TR; %Session Duration in Seconds
sessEnd = sessStart + sessDuration;

% Stimulus script (we have ON and OFF periods)
cycleOnsetTimes = sessStart + (0:ret.cycleTime*TR:sessDuration);

% RSVP script & timing stuff:
letterOnsetTimes = sessStart + (L.initialDelay:L.duration+L.interval:sessDuration - L.duration - L.interval);
letterOffsetTimes = letterOnsetTimes + L.duration;

% Initialise current state as table with rows containing information about each frame
totalNFrames = sessDuration * d.framerate;

frameInfo = table();
frameInfo.runNumber = repmat(v.runN, totalNFrames, 1);
frameInfo.flipTime = nan(totalNFrames, 1);
frameInfo.stimType = repmat(ret.stim, totalNFrames, 1);
frameInfo.isPositiveDirection = repmat(ret.isPos, totalNFrames, 1);
frameInfo.currAngle = nan(totalNFrames, 1);
frameInfo.currRadius = nan(totalNFrames, 1);
frameInfo.isInverse = nan(totalNFrames, 1);


%% Initialise letter order
% First we figure out how many targets and distractors we need
% We repeat the array until we have enough sets, shuffle, and then crop. 
% This ensures that the proportions stay the same but uneven values are handled nicely

% A set contains all distractors and all targets
totalNLetters = length(letterOnsetTimes);
nSets = ceil(length(letterOnsetTimes) / length(L.all));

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
% Initialise indexing variables
nextFlipT = cycleOnsetTimes(1);
currAngle = 0;

flipIdx = 1;
cycleIdx = 1;
letterIdx = 1;
hasResponded = false;
fillColor = [0 0 0 0]; 

while nextFlipT < sessEnd
    cf = frameInfo(flipIdx, :);  % get reference to current frame of frameInfo table

    % Calculate time of next flip relative to start of the first cycle onset, and the current inversion state
    nextFlipTime = nextFlipT - sessStart; %Time of next flip relative to the start of the first cycle
    checkerInversionState = square(ret.checkUpdateFrequency * 2 * pi * nextFlipTime)/2 + TR;

    % Calculate the current cycle fraction and which part of the screen should be visible
    cycleFraction = nextFlipTime/(ret.cycleTime*TR); %Keeps accumulating during mean luminance periods

    % Reset background (needed between cycles or you get weird artefacts)
    Screen('Fillrect', apertureTexture, bgColor);

    % Update the current mask for each stimulus type
    if ret.stim == "Polar"
        % Calculate the current angle
        if ret.isPos; currAngle = 90 - ret.wedgeWidth/2 + cycleFraction * 360;
        else; currAngle = 90 - ret.wedgeWidth/2 - cycleFraction * 360; end
        cf.currAngle = mod(currAngle, 360);

        % Draw the wedge cutout INTO the background stimulus, so we can see the checkerboard stimulus
        Screen('FillArc', apertureTexture, fillColor, [], currAngle, ret.wedgeWidth); %Wedge

        % Finally, we draw a grey cutout immediately around the fixation
        cutoutRect = CenterRect([0 0 cutoutDiam cutoutDiam], stimRect);
        Screen('FillOval', apertureTexture, bgColor, cutoutRect);

    elseif ret.stim == "Eccentric"
        % Calculate the current distance from inside or outside of the screen (depends on ret.isPos) and use to calc bounding boxes
        currDist = (mod(nextFlipTime, ret.cycleTime*TR)/(ret.cycleTime*TR) * stimRect(4));
        if ret.isPos; currInnerSize = currDist; else; currInnerSize = stimRect(4) - currDist; end
        currOuterSize = currInnerSize + ret.ringRadius;
        
        % Store information about the current radius of the ring
        cf.currRadius = (currInnerSize / d.pixPerDeg) / 2; %The current (inner) radius of the ring

        % Draw transparent cutout circle which grows over time
        outerRect = CenterRect([0 0 currOuterSize, currOuterSize], stimRect);
        Screen('FillOval', apertureTexture, fillColor, outerRect);

        % Draw smaller bgColor circle (the outer border of this circle forms the inner border of the ring)
        innerRect = CenterRect([0 0 currInnerSize, currInnerSize], stimRect);
        Screen('FillOval', apertureTexture, bgColor, innerRect);

        % Finally, draw the 'wraparound' for the next ring once the first ring reaches the edge
        wrapAround = max(0, currOuterSize - stimRect(4));
        wrapRect = CenterRect([0 0 wrapAround, wrapAround], stimRect);
        Screen('FillOval', apertureTexture, fillColor, wrapRect);
    end
    
    % Now we draw all of our textures to the screen
    % Our 'lowest' layer is the (full) checkerboard, rotated by angle
    sinRotate = cos(nextFlipTime) * ret.rotationPerFrame;  % rotationPerFrame determined per shape (0 for Eccen)
    Screen('DrawTexture', windowID, cbTextures(checkerInversionState), [], [], currAngle+sinRotate); %Draw checkerboard            

    % Next up is our modified aperture, giving us a 'window' into the checkerboard
    Screen('DrawTexture', windowID, apertureTexture);

    % Finally we draw the fixation
    Screen('DrawTexture', windowID, fixStim.texture, [], fixStim.BB);

    % Draw the current letter if during a presentation period
    if (letterIdx > 0) && (nextFlipT > letterOnsetTimes(letterIdx)) && (nextFlipT < letterOffsetTimes(letterIdx))
        Screen('DrawTexture', windowID, letterTextures(letterIdxs(letterIdx)));           
    end
    
    % Send call that we've finished drawing...
    Screen('DrawingFinished', windowID);
    
    % Handle responses
    while GetSecs < (nextFlipT - frameSlack)
        if hasResponded; break; end  % skip if we've already responded for this letter

        keyhandler.update();
        if (keyhandler.downThisFrame(k.right) || keyhandler.downThisFrame(k.left)); hasResponded = true; end
    end
    
    % Schedule the flip and update parameters
    currFlip = Screen('Flip', windowID, nextFlipT-frameSlack/2);
    nextFlipT = currFlip + frameDur;

    % Update cycleIdx when we change cycle
    if nextFlipT >= cycleOnsetTimes(cycleIdx+1); cycleIdx = cycleIdx + 1; end

    % Handle responses to letter 
    if (letterIdx < totalNLetters) && (nextFlipT > letterOnsetTimes(letterIdx+1))
        keyhandler.update(true);  % reset so we need a new keypress for next letter
        
        if hasResponded; Behaviour.Response(letterIdx) = 1; end
        hasResponded = false;  % reset response flag for each letter
        letterIdx = letterIdx + 1;  % move to next letter
    end

    % Update frameInfo table
    cf.isInverse = checkerInversionState - 1;
    cf.flipTime = currFlip - sessStart;
    frameInfo(flipIdx, :) = cf;  % assign back to CurrState
    flipIdx = flipIdx + 1;
end

%% Display behavioral feedback
nTargets = sum(Behaviour.isTarget);
hits = sum((Behaviour.Response==1) & (Behaviour.isTarget==1));
nDistractors = sum(~Behaviour.isTarget);
falseAlarms = sum((Behaviour.Response==1) & (Behaviour.isTarget==0));

fprintf("\nResponded to %.0f%% of targets (%d/%d), and %.0f%% of distractors (%d/%d) \n", hits/nTargets*100, hits, nTargets, falseAlarms/nDistractors*100, falseAlarms, nDistractors);

%% Save the data
% First we crop any unused frames from frameInfo
frameInfo = frameInfo(1:flipIdx-1, :);

% Create the folder if it doesn't exist
folderpath = fileparts(filepath);
if ~exist(fullfile(pwd, folderpath), 'dir'); mkdir(folderpath); end

% Now we save each data structure into its own file
filepath = char(filepath);
baseFilepath = filepath(1:find(filepath=='_', 1, 'last'));
respFilepath = [baseFilepath 'responses.csv'];

save(filepath, 'ret', 'L', 'frameInfo', 'Behaviour', 'd');  % save everything to .mat
writetable(frameInfo, [baseFilepath 'frameInfo.csv']);      % save frameInfo to .csv
writetable(Behaviour, respFilepath);      % save Behaviour to .csv
writelines(jsonencode(struct('ret',ret, 'letters',L), 'PrettyPrint',true), [baseFilepath 'params.json']);  % save structs to .json


end

