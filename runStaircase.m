function runStaircase(windowID, configs, eyetracker)

[g, d, t, s, k] = configs{:};


%% Convert to pixels and create the Gabor stimuli
[fixRad, stimOuterRad, stimInnerRad, stimFadeRange, respLineRadius, respLineWidth, respInnerRadius, confRad, confMinWidth, confMaxWidth, confDotRad] = matsplit(deg2pix([s.fixRad, s.stimOuterRad, s.stimInnerRad, s.stimFadeRange, s.respLineRadius, s.respLineWidth, s.respInnerRadius, s.confRad, s.confMinWidth, s.confMaxWidth, s.confDotRad], d.pixPerDeg));
stimSpatialFrequency = s.stimSpatialFrequency / d.pixPerDeg;  % Have to divide to convert to cycles / pixel

% Create stimuli
opacityMask = createGaborOpacityMask(stimOuterRad, stimInnerRad, stimFadeRange);
[fixBb, fixTexture] = createFixation(windowID, fixRad, 3, s.fixTexScaling);
[~, flashTexture] = createFixation(windowID, fixRad, 1, s.fixTexScaling);

% Initialise response handler
rHandler = ResponseHandler(g.nResponseRows, k);


%% Prepare to display the Gabor stimulus
% Manual variables
contrastLims = [0, 0.1];    % Lowest and highest contrast levels for the Gabor stimulus
nConLvls = 10;              % Number of contrast levels for the Gabor stimulus
nTrialsPerLvl = 10;         % Number of trials per contrast level
refOri = 0;                 % Reference orientation for the Gabor stimulus (deg)
deltaOri = 5;               % Orientation difference for the Gabor stimulus (deg)
showIntroScreen = true;     % Show the intro screen (true) or skip it (false)

% Preallocate variables
nT = nConLvls * nTrialsPerLvl;  % Total number of trials
conLvls = linspace(contrastLims(1), contrastLims(2), nConLvls);

% Create reference Gabor stimulus
refGabor = createGaborImage(stimSpatialFrequency, refOri, 0, 0, opacityMask);


%% Initialise trial information table
tInfo = table();
tInfo.stimContrast = repeatAndShuffle(conLvls, nTrialsPerLvl);
tInfo.refImage = repmat({[]}, nT, 1);              % stimulus images, (cells; indexed with {})
tInfo.refPhase = 2*pi * rand(nT, 1);                % Reference (starting?) phases

tInfo.probeImage = repmat({[]}, nT, 1);              % stimulus images, (cells; indexed with {})
tInfo.probeOrientation = repmat(refOri + deltaOri * (rand(nT, 1) > 0.5), nT, 1); % Probe Gabor orientations
tInfo.probePhase = 2*pi * rand(nT, 1);               % Probe Gabor (starting?) phases


%% Display initial experiment screen
% First, if skipping the screen entirely, just record experiment start time
if showIntroScreen; sessionStart = GetSecs;
else
    % Set text y-coordinate to just below bottom of hourglass
    textY = hgBb(4) + (0.05 * d.windowRect(4)); % 5% of screen height below bottom of hourglass
    DrawFormattedText(windowID, "Press any key to begin", 'center', textY, 255);
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID);

    % Wait for keypress
    while true
        [keyIsDown, secs, key] = getKey();
        rHandler.handleQuit(key);
        if keyIsDown; break; end
    end
    sessionStart = secs;
end

% Flip the initial fixation screen (displays once per run)
eyetracker.startSession();
Screen('DrawTexture', windowID, fixTexture, [], fixBb);
Screen('Flip', windowID);


%% Initialise trial loop
for tIdx = 1 : nT
    tr = tInfo(tIdx, :);

    % Response handler can be binary so maybe leave for now.

    % Prepare the stimulus textures that will be needed during the current trial in the inter-trial interval
    % Note we exclude offset frame when calling createGaborTextures
    tInfo.refImage{tIdx} = createGaborImage(stimSpatialFrequency, refOri, tr.refPhase, 0, opacityMask);
    refTextures = createGaborTextures(windowID, tInfo.refImage{tIdx}, relStimFrametimes(1:end-1), tr.stimContrast, s.stimMeanBrightness, s.stimContrastModulation);

    tInfo.probeImage{tIdx} = createGaborImage(stimSpatialFrequency, tr.probeOrientation, tr.probePhase, 0, opacityMask);
    probeTextures = createGaborTextures(windowID, tInfo.probeImage{tIdx}, relStimFrametimes(1:end-1), tr.stimContrast, s.stimMeanBrightness, s.stimContrastModulation);
end

end

function shuffledLvls = repeatAndShuffle(lvls, nTrialsPerLvl)
    % Shuffle the repeated array
    shuffledLvls = repelem(lvls, nTrialsPerLvl)';
    shuffledLvls = shuffledLvls(randperm(length(shuffledLvls)));
end