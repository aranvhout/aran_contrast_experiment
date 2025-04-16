function runTask(windowID, p, configs, eyetracker, fileHandler)
% This function runs the confidence task (method-of-adjustment design with
% circular confidence scale) as implemented for testing 2017/08/04 - LG

%% Set up parameters
[g, d, t, s, k] = configs{:}; % Unpack parameters

% Convert everything that we need to pixels explicitly
% Makes sure all pixel values are EVEN (so they can be perfectly symmetrical on the screen)
[fixRad, stimOuterRad, stimInnerRad, stimFadeRange, confRad, confMinWidth, confMaxWidth, confDotRad] = matsplit(deg2pix([s.fixRad, s.stimOuterRad, s.stimInnerRad, s.stimFadeRange, s.confRad, s.confMinWidth, s.confMaxWidth, s.confDotRad], d.pixPerDeg));
stimSpatialFrequency = s.stimSpatialFrequency / d.pixPerDeg;  % Have to divide to convert to cycles / pixel

% Initialise variables
% Initialise the number of missed screen flips
errors.flipMissCount = 0;
p.sx = 'center'; p.sy = d.windowRect(4)/1.85;

% Initialise ResponseHandler object which will store information about responses
% Also initialise the tables that will be used to store response data
% TODO add nRows (first input) to settings
rHandler = ResponseHandler(100, k); % Preallocate the response handler object
responseTable = table(); % Preallocate the response table

if g.reportConfidence
    cHandler = ResponseHandler(100, k, true);
    confResponseTable = table(); % Preallocate the confidence response table
end % Preallocate the confidence handler object


%% Generate stimulus images to use
% Fixation cross stimulus
[fixBb, fixTexture] = createFixation(windowID, fixRad, 3, d.bgColor, s.fixTexScaling);

% Gabor stimulus
opacityMask = createGaborOpacityMask(stimOuterRad, stimInnerRad, stimFadeRange);

% Also generate the relative times of each frame of the stimulus display (used when generating textures)
% Note that stimFrametimes includes the predicted offset time (which should not be rendered)
[relStimFrametimes, nStimFrames] = getRelativeFrames(t.durStim, d.framerate);
absStimFrametimes = nan(1, nStimFrames); 

% Response line stimulus
lineContrast = calcContrastValue(s.respContrast, d.bgColor);
[respBB, respTexture] = createResponseLine(windowID, s.respLineRadius, s.respLineWidth*2, s.respInnerRadius, d.pixPerDeg, lineContrast);

if g.reportConfidence
    % Confidence wedge stimulus, including normal and flipped textures
    confRect = CenterRect([0 0 2*confRad 2*confRad], d.windowRect);
    confWedgeImage = makeCircWedge(confRad, confMinWidth, confMaxWidth, s.confLum, d.bgColor, s.confSymmetry);
    confWedgeTextures = {Screen('MakeTexture', windowID, confWedgeImage), Screen('MakeTexture', windowID, flipud(confWedgeImage))};

    % Confidence dot stimulus
    % (Make everything that's background colour transparent)
    confDotImg = makeDecDot(2*confRad, 2*confRad - confMaxWidth, 2*confDotRad, s.confDotLum, d.bgColor);
    confDotImg(:, :, 2) = (confDotImg(:, :, 1) ~= d.bgColor) * 255;
    confDotTexture = Screen('MakeTexture', windowID, confDotImg);
end


%% Define trialInfo table which will be used to store data
tInfo = table();

% Stimulus variables
tInfo.stimOrientation = calcStimAngles(g.nTrials);      % Gabor orientations (0-2pi radians)
tInfo.stimPhase = 2*pi * rand(g.nTrials, 1);            % Gabor phases

% Response variables
tInfo.initialResponseVal = 180 * rand(g.nTrials,1);     % initial orientation of the response line

% Assigned later
tInfo.stimImage = repmat({[]}, g.nTrials, 1);           % stimulus images, (cells; indexed with {})
tInfo.respOrientation = NaN(g.nTrials, 1);              % final orientation of response line
tInfo.respTimeout = false(g.nTrials, 1);                % timeout if key held at end of response time
tInfo.stimOnsetErrors = NaN(g.nTrials,1);
tInfo.stimOffsetErrors = NaN(g.nTrials,1);
tInfo.truePresentationT = NaN(g.nTrials,1);             % actual stimulus presentation time
tInfo.behavioralError = NaN(g.nTrials,1);               % diff between stimulus and response (degrees)

% Confidence variables (including assigned later)
if g.reportConfidence
    tInfo.confOrientation = 360*rand(g.nTrials, 1);     % starting orientation of the confidence wedge
    tInfo.confDirection = round(rand(g.nTrials, 1));    % 0 = clockwise, 1 = counterclockwise
    tInfo.initialConfVal = 360*rand(g.nTrials, 1);      % starting confidence value
    tInfo.confResponseVal = NaN(g.nTrials, 1);          % final confidence value
    tInfo.confRespTimeout = false(g.nTrials, 1);        % timeout if key held at end of response time
end


%% Send eyetracker overlay image
if g.eyetracking
    DrawFormattedText(windowID, 'Generating video overlay image...', p.sx, p.sy, 255);
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID);
    % TODO find out why we pass brightness as the mean, and brightness*0.5 as the amp
    gabor = createGaborImage(stimSpatialFrequency, 0, 0, 0, opacityMask, s.stimMeanBrightness, s.stimMeanBrightness*0.5);

    eyetracker.sendOverlay(windowID, gabor, fixTexture)
end

%% Display initial experiment screen
% Handle the intiial keypress
% TODO clean up
if g.skipInitialPress; sessionStart = GetSecs;
else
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
% Have to transpose it so it fits into the table as a column vector
% Can also assign the response and confidence onset times
tInfo.trialOnset = (sessionStart + t.durPreFix + ((1:g.nTrials) - 1)*t.durTrial)';

tInfo.responseOnset = tInfo.trialOnset + t.durStim + t.durFix;
tInfo.responseOffset = tInfo.responseOnset + t.durResp;
tInfo.responseDimOnset = tInfo.responseOffset + t.onsetDim;

if g.reportConfidence
    tInfo.confOnset = tInfo.responseOffset;
    tInfo.confOffset = tInfo.confOnset + t.durConf;
    tInfo.confDimOnset = tInfo.confOffset + t.onsetConfDim;
end


%% Start trial
for tIdx = 1 : g.nTrials
    % Get reference to current trial info, for easy accessing during this loop iteration
    tr = tInfo(tIdx, :);
    
    % Ensure eyetracker is connected at start of each trial
    eyetracker.checkConnection(tIdx);

    % Prepare the stimulus textures that will be needed during the current trial in the inter-trial interval
    tInfo.stimImage{tIdx} = createGaborImage(stimSpatialFrequency, tr.stimOrientation, tr.stimPhase, 0, opacityMask);
    stimTextures = createGaborTextures(windowID, tInfo.stimImage{tIdx}, s, relStimFrametimes);

    % Initialise response handlers
    rHandler = rHandler.startResponse(tIdx, tr.responseOnset, tr.initialResponseVal);
    if g.reportConfidence
        confOri = tr.initialConfVal; if tr.confDirection; confOri = 360-confOri; end
        cHandler = cHandler.startResponse(tIdx, tr.confOnset, confOri);
    end

    %% Present pre-stimulus fixation cue
    % Flip once at the onset of the pre-stimulus cue
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID, tr.trialOnset + t.onsetCue);

    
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
        Screen('DrawTexture', windowID, respTexture, [], respBB, orientation, [], contrast);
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
        
        % TODO this code won't work because we are overriding keyInfo in the code.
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
saveInFolder(p.filename, {'g', 's', 't', 'd', 'k', 'responseTable', 'tInfo', 'errors'})


%% Generate feedback at end of run
% Compute the difference between the stimulus and response as the acute angle between the two. This is done most simply by using exponential notation.

% Wait for the end of the last trial before closing the screen
LastTrialEnd = tInfo.trialOnset(end) + t.durTrial + t.durPostFix;
while GetSecs < LastTrialEnd; WaitSecs(0.001); end
eyetracker.endSession();

% Now it's time to wrap things up and save our data
% This closes all textures (should be done before CloseAll to prevent PTB whining)

% Unload the calibration
if d.calibrationFilepath ~= ""
    Screen('LoadCLUT', p.ScrNum, d.HardwareCLUT);
end

% Close everything
ShowCursor;
Screen('Close');  
Screen('CloseAll');
ListenChar;
ListenChar(0);

%% Generate feedback?
fig = generateFeedback(tInfo, fileHandler, d, g);
if ~isempty(fig)
    % set(h,'PaperPosition',[0 0 20 12.5]);
    % saveas(h, fullfile(p.savepath, [p.filename, '_feedback.png'])); %Save the feedback figure so that we can easily look back at the participant's performance later
    figure(fig); %Put feedback window on screen
end

eyetracker.transfer()

% Wait for the operator to close the feedback figure before finishing
% if ~isempty(fig); uiwait(fig); end

end


