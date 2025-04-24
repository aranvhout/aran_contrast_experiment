function runTask(windowID, p, configs, eyetracker, fileHandler)

%% Set up parameters
[g, d, t, s, k] = configs{:}; % Unpack parameters

% Convert everything that we need to pixels explicitly (also ensures pixel values are even)
[fixRad, stimOuterRad, stimInnerRad, stimFadeRange, respLineRadius, respLineWidth, respInnerRadius, confRad, confMinWidth, confMaxWidth, confDotRad] = matsplit(deg2pix([s.fixRad, s.stimOuterRad, s.stimInnerRad, s.stimFadeRange, s.respLineRadius, s.respLineWidth, s.respInnerRadius, s.confRad, s.confMinWidth, s.confMaxWidth, s.confDotRad], d.pixPerDeg));
stimSpatialFrequency = s.stimSpatialFrequency / d.pixPerDeg;  % Have to divide to convert to cycles / pixel

% Generate the relative times of each frame of the stimulus display (used when generating textures)
% Note that stimFrametimes includes the predicted offset time (which should not be rendered)
[relStimFrametimes, nStimFrames] = getRelativeFrames(t.durStim, d.framerate);
absStimFrametimes = nan(1, nStimFrames); 

% Initialise ResponseHandlers and tables to store response information efficiently across trials
rHandler = ResponseHandler(g.nResponseRows, k); responseTable = table();
if g.reportConfidence; cHandler = ResponseHandler(g.nResponseRows, k, true); confResponseTable = table(); end
    
% Initialise misc variables
errors.flipMissCount = 0;
p.sx = 'center'; p.sy = s.introTextYPos*d.windowRect(4);


%% Generate stimulus images to use
% Fixation bullseye stimulus
[fixBb, fixTexture] = createFixation(windowID, fixRad, 3, s.fixTexScaling);

% Cue flash stimulus
[~, flashTexture] = createFixation(windowID, fixRad, 1, s.fixTexScaling);

% Gabor opacity mask (textures made on a trial by trial basis)
opacityMask = createGaborOpacityMask(stimOuterRad, stimInnerRad, stimFadeRange);

% Response line stimulus
lineContrast = calcContrastValue(s.respContrast, d.bgColor);
[respBb, respTexture] = createResponseLine(windowID, respLineRadius, respLineWidth,respInnerRadius, lineContrast);

if g.reportConfidence
    % Confidence wedge stimulus, including normal and flipped textures
    confRect = CenterRect([0 0 2*confRad 2*confRad], d.windowRect);
    confWedgeImage = makeCircWedge(confRad, confMinWidth, confMaxWidth, s.confLum, d.bgColor, s.confSymmetry);
    confWedgeTextures = {Screen('MakeTexture', windowID, confWedgeImage), Screen('MakeTexture', windowID, flipud(confWedgeImage))};

    % Confidence dot stimulus
    confDotTexture = createConfidenceDot(windowID, 2*confRad, 2*confRad - confMaxWidth, 2*confDotRad, s.confDotLum);
end


%% Define trialInfo table which will be used to store data
% Variables with empty values (NaN, {}) will be assigned during the experiment
tInfo = table(); nT = g.nTrials; % Number of trials

% Stimulus variables
tInfo.stimImage = repmat({[]}, nT, 1);              % stimulus images, (cells; indexed with {})
tInfo.stimOrientation = calcStimAngles(nT);         % Gabor orientations (0-2pi radians)
tInfo.stimPhase = 2*pi * rand(nT, 1);               % Gabor phases
tInfo.stimContrast = distribute(s.stimContrast, nT);          % Gabor amplitudes (0-1)
tInfo.stimOnsetErrors = NaN(nT, 1);
tInfo.stimOffsetErrors = NaN(nT, 1);
tInfo.truePresentationT = NaN(nT, 1);               % actual stimulus presentation time

% For now, reward threshold just picks a random value for the whole run
rndVal = s.rewardThreshold(ceil(rand() * length(s.rewardThreshold)));
tInfo.rewardThreshold = repmat(rndVal, nT, 1); % reward threshold (degrees)

% Response variables
tInfo.initialResponseVal = 180 * rand(nT, 1);       % initial orientation of the response line
tInfo.respOrientation = NaN(nT, 1);                 % final orientation of response line
tInfo.respTimeout = false(nT, 1);                   % timeout if key held at end of response time
tInfo.behavioralError = NaN(nT, 1);                 % diff between stimulus and response (degrees)

% Confidence variables
if g.reportConfidence
    tInfo.confOrientation = 360*rand(nT, 1);        % starting orientation of the confidence wedge
    tInfo.confDirection = round(rand(nT, 1));       % 0 = clockwise, 1 = counterclockwise
    tInfo.initialConfVal = 360*rand(nT, 1);         % starting confidence value
    tInfo.confResponseVal = NaN(nT, 1);             % final confidence value
    tInfo.confRespTimeout = false(nT, 1);           % timeout if key held at end of response time
end


%% Send eyetracker overlay image
if g.eyetracking
    DrawFormattedText(windowID, 'Generating video overlay image...', p.sx, p.sy, 255);
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID);
    % Usually we multiply the amplitude by contrast (0.1 at time of writing), but I guess we send a brighter image to the eyetracker for overlay purposes.
    gabor = createGaborImage(stimSpatialFrequency, 0, 0, 0, opacityMask, s.stimMeanBrightness*0.5, s.stimMeanBrightness);
    eyetracker.sendOverlay(windowID, gabor, fixTexture)
end


%% Display initial experiment screen
% First, if skipping the screen entirely, just record experiment start time
if ~g.showIntroScreen; sessionStart = GetSecs;
else
    % If we are going to show the intro stimulus, then we need to create all the extra textures for it
    if g.showIntroStim
        % Gabor
        tmpMask = createGaborOpacityMask(stimOuterRad, stimInnerRad, stimFadeRange);
        gabor = createGaborImage(stimSpatialFrequency, s.introStimOrientation, 0, 0, tmpMask, s.stimMeanBrightness*s.introStimContrast, s.stimMeanBrightness);
        gaborTexture = Screen('MakeTexture', windowID, gabor);

        % Hourglass
        [hgBb, hgTexture] = createHourglass(windowID, stimOuterRad, tInfo.rewardThreshold(1)*2, s.introHourglassBrightness, respInnerRadius, s.introHourglassAlpha, stimFadeRange*2);

        % Response line (which is bigger than usual)
        [bigRespBb, bigRespTexture] = createResponseLine(windowID, respLineRadius*2, respLineWidth*2, respInnerRadius, lineContrast);

        % Draw textures to the screen
        Screen('DrawTexture', windowID, gaborTexture);
        Screen('DrawTexture', windowID, hgTexture, [], hgBb, s.introStimOrientation);
        Screen('DrawTexture', windowID, bigRespTexture, [], bigRespBb, s.introStimOrientation);
        Screen('DrawTexture', windowID, fixTexture, [], fixBb, s.introStimOrientation);
    end

    % Now we draw the rest of the intro screen
    msg = ["Press any key to begin", "Waiting for scanner..."];
    DrawFormattedText(windowID, char(msg(g.inScanner + 1)), p.sx, p.sy, 255);
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID);

    % Wait for keypress
    while true
        handleQuit(k.escKeyCode);
        [keyIsDown, secs, key] = getKey();
        if (g.inScanner && any(strcmpi(key, '5%'))) || (~g.inScanner && keyIsDown); break; end
    end
    sessionStart = secs;
end

% Flip the initial fixation screen (displays once per run)
eyetracker.startSession();
Screen('DrawTexture', windowID, fixTexture, [], fixBb);
Screen('Flip', windowID);


%% Assign trialOnset variables
% Now that we have sessionStart time, calculate the exact trial onset times
% t.durPreFix is the (one-time) duration of the fixation screen before the first trial
% We also transpose trialOnset it so it fits into the table as a column vector
tInfo.trialOnset = (sessionStart + t.durPreFix + ((1:nT) - 1)*t.durTrial)';

tInfo.responseOnset = tInfo.trialOnset + t.durStim + t.durDelay;
tInfo.responseOffset = tInfo.responseOnset + t.durResp;
tInfo.responseDimOnset = tInfo.responseOffset + t.onsetRespDim;

if g.reportConfidence
    tInfo.confOnset = tInfo.responseOffset;
    tInfo.confOffset = tInfo.confOnset + t.durConf;
    tInfo.confDimOnset = tInfo.confOffset + t.onsetConfDim;
end


%% Start trial
for tIdx = 1 : nT
    % Get reference to current trial info, for easy accessing during this loop iteration
    tr = tInfo(tIdx, :);
    
    % Ensure eyetracker is connected at start of each trial
    eyetracker.checkConnection(tIdx);

    % Prepare the stimulus textures that will be needed during the current trial in the inter-trial interval
    % Note we exclude offset frame when calling createGaborTextures
    tInfo.stimImage{tIdx} = createGaborImage(stimSpatialFrequency, tr.stimOrientation, tr.stimPhase, 0, opacityMask);
    stimTextures = createGaborTextures(windowID, tInfo.stimImage{tIdx}, relStimFrametimes(1:end-1), tr.stimContrast, s.stimMeanBrightness, s.stimContrastModulation);

    % Initialise response handlers
    rHandler = rHandler.startResponse(tIdx, tr.responseOnset, tr.initialResponseVal);
    if g.reportConfidence
        confOri = tr.initialConfVal; if tr.confDirection; confOri = 360-confOri; end
        cHandler = cHandler.startResponse(tIdx, tr.confOnset, confOri);
    end


    %% Present pre-stimulus flash cue
    % t.onsetCue is negative, so we're still within the inter-trial-interval (I think?)
    Screen('DrawTexture', windowID, flashTexture, [], fixBb);
    Screen('Flip', windowID, tr.trialOnset + t.onsetFlash);
    
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID, tr.trialOnset + t.onsetFlash + t.durFlash);
    
    %% Present stimulus
    firstFlip = true;
    for frameIdx = 1: nStimFrames
        handleQuit(k.escKeyCode);
        Screen('DrawTexture', windowID, stimTextures(frameIdx));
        Screen('DrawTexture', windowID, fixTexture, [], fixBb);

        if firstFlip
            stimOnsetTime = Screen('Flip', windowID, tr.trialOnset);
            absStimFrametimes = stimOnsetTime + relStimFrametimes;
            eyetracker.message(tIdx, 'STIM_ON'); % Send message to eyetracker
            firstFlip = false;
        else
            Screen('Flip', windowID, absStimFrametimes(frameIdx));
        end
    end
    Screen('Close', stimTextures); % Close stimulus texture to clear up RAM
    
    
    %% Fixation
    % Prepare fixation dot
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    
    % We use our final absolute stim frametime as offset because this includes the predicted OFFSET time        
    stimOffsetTime = Screen('Flip', windowID, absStimFrametimes(end));
    eyetracker.message(tIdx, 'STIM_OFF');

    % Compute actual stimulus length and stimulus errors
    tInfo.stimOnsetErrors(tIdx) = stimOnsetTime - tr.trialOnset;
    tInfo.stimOffsetErrors(tIdx) = stimOffsetTime - absStimFrametimes(end);
    tInfo.truePresentationT(tIdx) = stimOffsetTime - stimOnsetTime;


    %% Orientation response 
    % Initial flip one frame before response onset to record timing
    orientation = tr.initialResponseVal;  % Initialise in case response time set to 0
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    tPreviousFlip = Screen('Flip', windowID, tr.responseOnset - 1/d.framerate);
    eyetracker.message(tIdx, 'RESPONSE_ON'); % Send message to eyetracker
    
    % Main while loop (once per frame) to get responses
    while (tPreviousFlip + 1/d.framerate) < tr.responseOffset
        handleQuit(k.escKeyCode);
        tNextFlip = tPreviousFlip + 1/d.framerate;
        [rHandler, orientation] = rHandler.updateResponse(); % Update the response handler object

        % Calculate contrast and draw texture
        contrast = max(0, 1 - max(0,(tNextFlip - tr.responseDimOnset)) / (tr.responseOffset - tr.responseDimOnset));
        Screen('DrawTexture', windowID, respTexture, [], respBb, orientation, [], contrast);
        Screen('DrawTexture', windowID, fixTexture, [], fixBb);

        % Flip screen and check how far we are from the predicted flip time (tNextFlip)
        tPreviousFlip = Screen('Flip', windowID);
        if (tPreviousFlip - tNextFlip) >= 1/d.framerate; errors.flipMissCount = errors.flipMissCount + 1; end
    end
    eyetracker.message(tIdx, 'RESPONSE_OFF'); % Send message to eyetracker
        
    % Record the final response
    % If key was still pressed down, record response timeout
    tInfo.respOrientation(tIdx) = orientation;
    if ismember(rHandler.currentState, [States.downThisFrame, States.currentlyPressed]), tInfo.respTimeout(tIdx) = true; end


    %% Confidence response window
    % TODO figure out how confidence angles are reported - I think that the values might be wrong in the ResponseHandler right now
    if g.reportConfidence
        % Determine which wedge texture to draw, based on the confidence mapping (?) and random direction
        % Selects the first texture if they are different, and the second if they are the same
        confWedgeTexture = confWedgeTextures{(g.useConfMapA == tr.confDirection) + 1};
        
        % Set the position of the dot wrt the wedge (dependent on confDirection)
        if tr.confDirection; orientation = tr.initialConfVal;
        else; orientation = 360 - tr.initialConfVal; end
            
        % Flip frame BEFORE confidence response to get timing
        % Because confidence is IMMEDIATELY after response window, tPreviousFlip doesn't need to be reinitialised
        % This means the eyetracker message will be one frame out, but that's fine
        eyetracker.message(tIdx, 'CONFIDENCE_ON'); % Send message to eyetracker

        % Main while loop to get confidence response
        while (tPreviousFlip + 1/d.framerate) < tr.confOffset
            handleQuit(k.escKeyCode);
            tNextFlip = tPreviousFlip + 1/d.framerate;
            [cHandler, orientation] = cHandler.updateResponse();

            % Calculate contrast and draw textures
            contrast = 1 - min(1, max(0,tNextFlip - tr.confDimOnset) / (tr.confOffset - tr.confDimOnset));
            Screen('DrawTexture', windowID, confWedgeTexture, [], confRect, tr.confOrientation, [], contrast);
            Screen('DrawTexture', windowID, confDotTexture, [], confRect, tr.confOrientation + orientation, [], contrast);
            Screen('DrawTexture', windowID, fixTexture, [], fixBb);
            
            % Flip screen, check for missed flips and update the tNextFlip predicted value
            tPreviousFlip = Screen('Flip', windowID);
            if (tPreviousFlip - tNextFlip) >= 1/d.framerate, errors.flipMissCount = errors.flipMissCount + 1; end
        end
        
        eyetracker.message(tIdx, 'CONFIDENCE_OFF');
        Screen('DrawTexture', windowID, fixTexture, [], fixBb);
        Screen('Flip', windowID);
        
        % Take final response values
        % TODO figure out why 360 - x; what does confidence mapping actually do
        if tr.confDirection; tInfo.confResponseVal(tIdx) = orientation;
        else; tInfo.confResponseVal(tIdx) = 360 - orientation; end
        
        % Should work once we implement the new architecture.
        if ismember(cHandler.currentState, [States.downThisFrame, States.currentlyPressed]), tInfo.confRespTimeout(tIdx) = inf; end
    end

    %% Use ITI time to process response data as a table
    [rHandler, currResponseTable] = rHandler.endTrial(); % Get the response data from the handler object
    responseTable = [responseTable; currResponseTable];  % Append the new data to the table

    if g.reportConfidence
        [cHandler, currResponseTable] = cHandler.endTrial(); % Get the confidence data from the handler object
        confResponseTable = [confResponseTable; currResponseTable];  % Append the new data to the table
    end

end


%% Calculate timing errors
% Calculate errors in the timing of the stimulus onsets and offsets (when gap between frames was longer than frame time)
errors.stimOnsetMisses = sum(tInfo.stimOnsetErrors(:) > 1/d.framerate); 
errors.stimOffsetMisses = sum(tInfo.stimOffsetErrors(:) > 1/d.framerate); 
errors.avgStimLength = mean(tInfo.truePresentationT(:)) * 1000;  % in ms
errors.avgStimLengthError = mean(abs(tInfo.truePresentationT(:)-t.durStim)) * 1000;  % with respect to requested stimulus length

fprintf(['\nBy my own estimate, Screen(''Flip'') missed the requested screen retrace ', num2str(errors.flipMissCount), ' times during the response windows.\nStimulus on- and offsets were missed a total of ', num2str(errors.stimOnsetMisses), ' and ', num2str(errors.stimOffsetMisses), ' times, respectively.\nOn average, the time actually spent on screen by the stimulus was ', num2str(errors.avgStimLength, '%2.2f'), ' ms. The average error was ', num2str(errors.avgStimLengthError, '%3.2f'), ' ms.\n\n']);

% Also calculate the behavioural error to use for feedback
tInfo.behavioralError = degCircDist(tInfo.stimOrientation, tInfo.respOrientation);


%% Save data
if g.saveData; saveInFolder(p.filename, {'g', 's', 't', 'd', 'k', 'responseTable', 'tInfo', 'errors'}); end


%% Finalise and show feedback
% We START to generate the feedback because this is very intensive / takes time
% But we don't show it yet
if g.showFeedbackScreen; fig = generateFeedback(fileHandler, g.nTrials, d.screenNumber, d.pixTextSize); end

% Now we wait for the final trial to end
LastTrialEnd = tInfo.trialOnset(end) + t.durTrial + t.durPostFix;
while GetSecs < LastTrialEnd; WaitSecs(0.001); end
eyetracker.endSession();

% Now we can show the feedback
fig.Visible = 'on';
drawnow;


%% Close everything
% Unload the calibration
if d.calibrationFilepath ~= ""; Screen('LoadCLUT', p.ScrNum, d.HardwareCLUT); end

% Get the eyetracker data and save it to the eyetracker filepath
eyetracker.transfer(fileHandler.genPath(fileHandler.eyetrackerPathTemplate));

% Close everything
ShowCursor;
Screen('Close');  % close textures before closing screen
Screen('CloseAll');
ListenChar;
ListenChar(0);


end


