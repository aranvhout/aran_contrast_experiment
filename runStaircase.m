function runStaircase(windowID, configs, eyetracker)

[g, d, t, s, k] = configs{:};


%% Convert to pixels and create the Gabor stimuli
[fixRad, stimOuterRad, stimInnerRad, stimFadeRange, respLineRadius, respLineWidth, respInnerRadius, confRad, confMinWidth, confMaxWidth, confDotRad] = matsplit(deg2pix([s.fixRad, s.stimOuterRad, s.stimInnerRad, s.stimFadeRange, s.respLineRadius, s.respLineWidth, s.respInnerRadius, s.confRad, s.confMinWidth, s.confMaxWidth, s.confDotRad], d.pixPerDeg));
stimSpatialFrequency = s.stimSpatialFrequency / d.pixPerDeg;  % Have to divide to convert to cycles / pixel

% Create stimuli
opacityMask = createGaborOpacityMask(stimOuterRad, stimInnerRad, stimFadeRange);
[fixBb, fixTexture] = createFixation(windowID, fixRad, 3, s.fixTexScaling);
[~, flashTexture] = createFixation(windowID, fixRad, 1, s.fixTexScaling);


%% Prepare to display the Gabor stimulus
% Manual variables
contrastLims = [0.01, 0.02];    % Lowest and highest contrast levels for the Gabor stimulus
nConLvls = 5;                   % Number of contrast levels for the Gabor stimulus
nTrialsPerLvl = 10;             % Number of trials per contrast level
refOri = -90;                   % Reference orientation for the Gabor stimulus (deg)
deltaOri = 2;                   % Orientation difference for the Gabor stimulus (deg)
showIntroScreen = true;         % Show the intro screen (true) or skip it (false)
tDurPreFix = 1;                 % separate from timing table because it's only once per run

% Timing variables
tt = table();
tt.flash = 0.1;
tt.intro = 0.4;
tt.ref = 0.5;
tt.delay = 0.5;
tt.probe = 0.5;
tt.resp = 1;
tt.ITI = 0.5;

% Preallocate variables
nT = nConLvls * nTrialsPerLvl;  % Total number of trials
conLvls = linspace(contrastLims(1), contrastLims(2), nConLvls);


%% Initialise trial information table
tInfo = table();
tInfo.stimContrast = repeatAndShuffle(conLvls, nTrialsPerLvl);
tInfo.refImage = repmat({[]}, nT, 1);                       % stimulus images, (cells; indexed with {})
tInfo.refPhase = 2*pi * rand(nT, 1);                        % Reference (starting?) phases

tInfo.probeImage = repmat({[]}, nT, 1);                     % stimulus images, (cells; indexed with {})
tInfo.probePhase = 2*pi * rand(nT, 1);                      % Probe Gabor (starting?) phases
[tInfo.refOrientation, tInfo.probeOrientation] = calcProbeOri(refOri, deltaOri, nT);


%% Display initial experiment screen
% First, if skipping the screen entirely, just record experiment start time
if ~showIntroScreen; sessionStart = GetSecs;
else
    sy = d.windowRect(4) * 0.55;
    DrawFormattedText(windowID, 'Press any key to begin', 'center', sy, 255);
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID);

    % Wait for keypress
    while true
        [keyIsDown, secs, key] = getKey();
        handleQuit(k.quitKeyCode, key);
        if keyIsDown; break; end
    end
    sessionStart = secs;
end

% Flip the initial fixation screen (displays once per run)
eyetracker.startSession();
Screen('DrawTexture', windowID, fixTexture, [], fixBb);
Screen('Flip', windowID);


%% Assign trialOnset variables
ev = createTimingTable(tt);
tInfo.trialOnset = (sessionStart + tDurPreFix + (0:nT-1)*ev{'onset', 'end'})';
[relStimFrametimes, nStimFrames] = getRelativeFrames(ev{'dur', 'ref'}, d.framerate);


%% Initialise trial loop
for tIdx = 1 : nT
    tr = tInfo(tIdx, :);
    ev = createTimingTable(tt, tr.trialOnset);

    % Response handler can be binary so maybe leave for now.

    % Prepare the stimulus textures that will be needed during the current trial in the inter-trial interval
    % Note we exclude offset frame when calling createGaborTextures
    tInfo.refImage{tIdx} = createGaborImage(stimSpatialFrequency, refOri, tr.refPhase, 0, opacityMask);
    refTextures = createGaborTextures(windowID, tInfo.refImage{tIdx}, relStimFrametimes(1:end-1), tr.stimContrast, s.stimMeanBrightness, s.stimContrastModulation);

    tInfo.probeImage{tIdx} = createGaborImage(stimSpatialFrequency, tr.probeOrientation, tr.probePhase, 0, opacityMask);
    probeTextures = createGaborTextures(windowID, tInfo.probeImage{tIdx}, relStimFrametimes(1:end-1), tr.stimContrast, s.stimMeanBrightness, s.stimContrastModulation);


    %% Present pre-stimulus flash cue
    % t.onsetFlash is negative, so we're still within the inter-trial-interval (I think?)
    Screen('DrawTexture', windowID, flashTexture, [], fixBb);
    Screen('Flip', windowID, ev{'onset', 'flash'});
    
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID, ev{'onset', 'intro'});


    %% Present first stimulus
    % Handle first flip
    Screen('DrawTexture', windowID, refTextures(1));
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    stimOnsetTime = Screen('Flip', windowID, ev{'onset', 'ref'});
    absStimFrametimes = stimOnsetTime + relStimFrametimes;
    eyetracker.message(tIdx, 'STIM_ON'); % Send message to eyetracker

    for frameIdx = 2: nStimFrames
        handleQuit(k.quitKeyCode);
        Screen('DrawTexture', windowID, refTextures(frameIdx));
        Screen('DrawTexture', windowID, fixTexture, [], fixBb);
        Screen('Flip', windowID, absStimFrametimes(frameIdx));
    end
    Screen('Close', refTextures); % Close stimulus texture to clear up RAM


    %% Present delay
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);


    %% Present second stimulus
    Screen('DrawTexture', windowID, probeTextures(1));
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    stimOnsetTime = Screen('Flip', windowID, ev{'onset', 'probe'});
    absStimFrametimes = stimOnsetTime + relStimFrametimes;

    for frameIdx = 2: nStimFrames
        handleQuit(k.quitKeyCode);
        Screen('DrawTexture', windowID, probeTextures(frameIdx));
        Screen('DrawTexture', windowID, fixTexture, [], fixBb);
        Screen('Flip', windowID, absStimFrametimes(frameIdx));
    end
    Screen('Close', probeTextures); % Close stimulus texture to clear up RAM


    %% Fixation
    % Prepare fixation dot
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    eyetracker.message(tIdx, 'STIM_OFF');


    %% Get response
    while ev{'onset', 'ITI'} > GetSecs
        [keyIsDown, pressTime, keys] = getKey();
        handleQuit(k.quitKeyCode, key);
        if ~keyIsDown || ~isscalar(keys) || ~(keys == k.leftKeyCode || keys == k.rightKeyCode); continue; end
        if keys == k.leftKeyCode; tInfo.resp(tIdx) = -1; else; tInfo.resp(tIdx) = 1; end
        tInfo.respTime(tIdx) = pressTime;
        break;
    end

end

end

function shuffledLvls = repeatAndShuffle(lvls, nTrialsPerLvl)
    % Shuffle the repeated array
    shuffledLvls = repelem(lvls, nTrialsPerLvl)';
    shuffledLvls = shuffledLvls(randperm(length(shuffledLvls)));
end

function [refOri, probeOri] = calcProbeOri(defaultOri, deltaOri, nT)
    % Calculates reference and probe orientations
    % Default will be either ref or probe with 50% likelihood
    % Other will be default +- deltaOri
    ori = repmat(defaultOri, nT, 1);
    ori(:, 2) = ori(:, 1) + deltaOri*sign(rand(nT, 1)-0.5);
    shouldFlip = rand(nT, 1) > 0.5;
    ori(shouldFlip, :) = [ori(shouldFlip, 2), ori(shouldFlip, 1)];
    refOri = ori(:, 1); probeOri = ori(:, 2); 
end

function timingTable = createTimingTable(timingTable, trialOnset)
    arguments
        timingTable table
        trialOnset double = 0
    end
    timingTable.end = 0;
    durations = table2array(timingTable);
    onsets = [0, cumsum(durations(1:end-1))] + trialOnset;
    timingTable = [timingTable; num2cell(onsets)];
    timingTable.Properties.RowNames = {'dur', 'onset'};
end