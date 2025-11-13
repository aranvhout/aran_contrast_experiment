function runMatch(configs, stim, eyetracker, fileHandler, PT)
arguments
    configs cell;                                           % Cell array of configurations
    stim struct;                                            % Struct of preinitialised stimuli
    eyetracker;                                             % Eyetracker object
    fileHandler BIDSFHRevised;                              % File handler object
    PT struct = struct();                                   % Contains name and PT value
end

%% Set up parameters
[g, d, t, s, pix, k] = configs{:}; % Unpack parameters

windowID = d.windowID;  % Get the window ID from the parameters
filename = fileHandler.genPath();  % Generate default filename
if exist(filename, 'file'); error('File %s already exists. Please choose a different filename.', filename); end
runID = fileHandler.genID(); % Get unique ID for this run (includes participant, session and run)
includePT = ~isempty(fieldnames(PT));
if ~includePT; PT.value = NaN; PT.name = ""; end  % initialise

% Initialise keyhandler
% Note, this is different to ResponseHandler... TODO make this clearer / integrate both somehow?
keyhandler = KeyHandler(k.quit);

% Generate the relative times of each frame of the stimulus display (used when generating textures)
% Note that stimFrametimes includes the predicted offset time (which should not be rendered)
[relStimFrametimes, nStimFrames] = getRelativeFrames(t.durStim, d.framerate);

% Initialise ResponseHandlers and tables to store response information efficiently across trials
rHandler = ResponseHandler(runID, g.nResponseRows, k, k.anticlockwise, k.clockwise); responseTable = table();
% if conf.reportConfidence; cHandler = ResponseHandler(g.nResponseRows, k, true); confResponseTable = table(); end
    
% Initialise errors struct (ms for all values except flipMissCount)
% TODO improve the errors struct
errors = table();
errors.runID = runID;
errors.flipMissCount = 0;
errors.stimOnsetMisses = nan;
errors.stimOffsetMisses = nan;
errors.avgStimLength = nan;
errors.avgStimLengthError = nan;


%% Generate stimulus images to use
% if conf.reportConfidence
%     % Confidence wedge stimulus, including normal and flipped textures
%     confRect = CenterRect([0 0 2*pix.confRad 2*pix.confRad], d.windowRect);
%     confWedgeImage = makeCircWedge(pix.confRad, pix.confMinWidth, pix.confMaxWidth, conf.Lum, g.bgColor, conf.Symmetry);
%     confWedgeTextures = {Screen('MakeTexture', windowID, confWedgeImage), Screen('MakeTexture', windowID, flipud(confWedgeImage))};

%     % Confidence dot stimulus
%     confDotTexture = createConfidenceDot(windowID, 2*pix.confRad, 2*pix.confRad - pix.confMaxWidth, 2*pix.confDotRad, conf.DotLum);
% end


%% Define trialInfo table which will be used to store data
% Variables with empty values (NaN, {}) will be assigned during the experiment
tInfo = table(); nT = g.nTrialsInRunMatch;

tInfo.trialN = (1:nT)';                             % Trial number
tInfo.runN = repmat(fileHandler.runN, nT, 1);       % Run number
tInfo.sesN = repmat(fileHandler.sesN, nT, 1);       % Session number
tInfo.subN = repmat(fileHandler.subN, nT, 1);       % Subject number

tInfo.performanceThreshold = repmat(PT.value, nT, 1);              % Performance threshold (degrees)
tInfo.performanceThresholdCond = repmat(PT.name, nT, 1); % Performance threshold condition (Narrow/Wide)

% Stimulus variables
tInfo.stimOrientation = calcStimAngles(nT);         % Gabor orientations (0-2pi radians)
tInfo.stimPhase = 2*pi * rand(nT, 1);               % Gabor phases
tInfo.stimContrast = repmat(s.stimContrast, nT, 1);
tInfo.stimOnsetErrors = NaN(nT, 1);
tInfo.stimOffsetErrors = NaN(nT, 1);
tInfo.truePresentationT = NaN(nT, 1);               % actual stimulus presentation time

% Response variables
tInfo.initialResponseVal = 180 * rand(nT, 1);       % initial orientation of the response line
tInfo.respOrientation = NaN(nT, 1);                 % final orientation of response line
tInfo.respTimeout = false(nT, 1);                   % timeout if key held at end of response time
tInfo.behavioralError = NaN(nT, 1);                 % diff between stimulus and response (degrees)
tInfo.pointAwarded = zeros(nT, 1);                  % points awarded based on performance, initialise as false

% Confidence variables
% if conf.reportConfidence
%     tInfo.confOrientation = 360*rand(nT, 1);        % starting orientation of the confidence wedge
%     tInfo.confDirection = round(rand(nT, 1));       % 0 = clockwise, 1 = counterclockwise
%     tInfo.initialConfVal = 360*rand(nT, 1);         % starting confidence value
%     tInfo.confResponseVal = NaN(nT, 1);             % final confidence value
%     tInfo.confRespTimeout = false(nT, 1);           % timeout if key held at end of response time
% end


%% Display initial experiment screen
% First, if skipping the screen entirely, just record experiment start time
if g.showIntroScreen
    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB, s.introStimOrientation);
    Screen('Flip', windowID);

    % If we are going to show the intro stimulus, then we need to create all the extra textures for it
    if includePT
        % Define hourglass textures
        [hgBb, hgTexture] = createHourglass(windowID, pix.stimOuterRad, tInfo.performanceThreshold(1)*2, s.introHourglassBrightness, pix.respInnerRadius, 1, pix.stimFadeRange*2);
        % textY = hgBb(4) + (0.05 * d.windowRect(4));

        % Draw textures to the screen
        Screen('DrawTexture', windowID, hgTexture, [], hgBb, s.introStimOrientation);
        Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB, s.introStimOrientation);
        Screen('DrawTexture', windowID, stim.resp.texture, [], stim.resp.BB, s.introStimOrientation);
        DrawFormattedText(windowID, 'Press "R" to calibrate eyetracker', 50, 50, 0);

        % Flip initial screenso participants can see and redraw
        Screen('Flip', windowID);
        tIntroScreen = GetSecs();

        % Now redraw the stimuli for the next flip
        Screen('DrawTexture', windowID, hgTexture, [], hgBb, s.introStimOrientation);
        Screen('DrawTexture', windowID, stim.resp.texture, [], stim.resp.BB, s.introStimOrientation);
    else
        tIntroScreen = GetSecs();
    end
    DrawFormattedText(windowID, 'Press "R" to calibrate eyetracker', 50, 50, 0);

    % Handle initial wait to show thresholds, but allow quits and eyetracker calibration
    keyhandler = keyhandler.update(true);
    if includePT
        while GetSecs < (tIntroScreen + t.introStimWaitTime)
            keyhandler = keyhandler.update();  % handles quit automatically
            if keyhandler.downThisFrame(k.calibrate); eyetracker.runCalibration(); end
            WaitSecs(0.05);
        end
    end

    % Now we draw the rest of the intro screen
    % Set text y-coordinate to just below bottom of hourglass
    textY = d.windowRect(4)/2 + (0.1*d.windowRect(4));
    msg = ["Press any key to begin", "Waiting for scanner..."];
    DrawFormattedText(windowID, char(msg(g.inScanner + 1)), 'center', textY, 0);
    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
    Screen('Flip', windowID);

    % Handle second wait until trigger
    keyhandler = keyhandler.update(true);  % update before new waits to reset any held down keys
    while true
        keyhandler = keyhandler.update(); % Reset so we need a new keypress
        if keyhandler.downThisFrame(k.calibrate); eyetracker.runCalibration();
        elseif (g.inScanner && keyhandler.downThisFrame(k.trigger)) || (~g.inScanner && keyhandler.downThisFrame()); break;
        end
    end
end
sessionStart = GetSecs;

% Flip the initial fixation screen (displays once per run)
eyetracker = eyetracker.startRun(fileHandler.runN);
Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
Screen('Flip', windowID);


%% Assign trialOnset variables
% Now that we have sessionStart time, calculate the exact trial onset times
% t.durPreFix is the (one-time) duration of the fixation screen before the first trial
% We also transpose trialOnset it so it fits into the table as a column vector
tInfo.trialOnset = (sessionStart + t.durPreFix + ((1:nT) - 1)*t.durTrial)';

tInfo.responseOnset = tInfo.trialOnset + t.durStim + t.durDelay;
tInfo.responseOffset = tInfo.responseOnset + t.durResp;
tInfo.responseDimOnset = tInfo.responseOffset + t.onsetRespDim;

% if conf.reportConfidence
%     tInfo.confOnset = tInfo.responseOffset;
%     tInfo.confOffset = tInfo.confOnset + conf.durConf;
%     tInfo.confDimOnset = tInfo.confOffset + conf.onsetConfDim;
% end


%% Start trial
for tIdx = 1 : nT
    % Get reference to current trial info, for easy accessing during this loop iteration
    tr = tInfo(tIdx, :);
    
    % Ensure eyetracker is connected at start of each trial
    eyetracker.checkConnection();

    % Prepare the stimulus textures that will be needed during the current trial in the inter-trial interval
    % Note we exclude offset frame when calling createTextures
    stimImage = stim.gabor.imageFromMask(pix.stimSpatialFrequency, tr.stimOrientation, tr.stimPhase);
    stimTextures = stim.gabor.createTextures(windowID, stimImage, relStimFrametimes(1:end-1), tr.stimContrast, g.bgColor, s.stimContrastModulation);

    % Initialise response handlers
    rHandler = rHandler.startResponse(tIdx, tr.responseOnset, tr.initialResponseVal);
    % if conf.reportConfidence
    %     confOri = tr.initialConfVal; if tr.confDirection; confOri = 360-confOri; end
    %     cHandler = cHandler.startResponse(tIdx, tr.confOnset, confOri);
    % end


    %% Present pre-stimulus flash cue
    % t.onsetCue is negative, so we're still within the previous inter-trial-interval at this point
    Screen('DrawTexture', windowID, stim.flash.texture, [], stim.fix.BB);
    Screen('Flip', windowID, tr.trialOnset + t.onsetFlash);
    eyetracker.sendMessage('FLASH-START', tIdx, false)
    
    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
    Screen('Flip', windowID, tr.trialOnset + t.onsetFlash + t.durFlash);
    eyetracker.sendMessage('FLASH-END', tIdx, false)
    
    
    %% Present stimulus
    firstFlip = true;
    for frameIdx = 1: nStimFrames
        rHandler.handleQuit();
        Screen('DrawTexture', windowID, stimTextures(frameIdx));
        Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);

        if firstFlip
            stimOnsetTime = Screen('Flip', windowID, tr.trialOnset);
            absStimFrametimes = stimOnsetTime + relStimFrametimes;
            eyetracker.sendMessage('STIMULUS-START', tIdx); % Send message to eyetracker
            firstFlip = false;
        else
            Screen('Flip', windowID, absStimFrametimes(frameIdx));
        end
    end
    Screen('Close', stimTextures); % Close stimulus texture to clear up RAM
    
    
    %% Fixation
    % Prepare fixation dot
    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
    
    % We use our final absolute stim frametime as offset because this includes the predicted OFFSET time        
    stimOffsetTime = Screen('Flip', windowID, absStimFrametimes(end));
    eyetracker.sendMessage('STIMULUS-END', tIdx);

    % Compute actual stimulus length and stimulus errors
    tInfo.stimOnsetErrors(tIdx) = stimOnsetTime - tr.trialOnset;
    tInfo.stimOffsetErrors(tIdx) = stimOffsetTime - absStimFrametimes(end);
    tInfo.truePresentationT(tIdx) = stimOffsetTime - stimOnsetTime;


    %% Orientation response 
    % Initial flip one frame before response onset to record timing
    orientation = tr.initialResponseVal;  % Initialise in case response time set to 0
    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
    tPreviousFlip = Screen('Flip', windowID, tr.responseOnset - 1/d.framerate);
    eyetracker.sendMessage('RESPONSE-START', tIdx); % Send message to eyetracker
    
    % Main while loop (once per frame) to get responses
    while (tPreviousFlip + 1/d.framerate) < tr.responseOffset
        tNextFlip = tPreviousFlip + 1/d.framerate;
        [rHandler, orientation] = rHandler.updateResponse(); % Update the response handler object, and handle quit

        % Calculate contrast and draw texture
        contrast = max(0, 1 - max(0,(tNextFlip - tr.responseDimOnset)) / (tr.responseOffset - tr.responseDimOnset));
        Screen('DrawTexture', windowID, stim.resp.texture, [], stim.resp.BB, orientation, [], contrast);
        Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);

        % Flip screen and check how far we are from the predicted flip time (tNextFlip)
        tPreviousFlip = Screen('Flip', windowID);
        if (tPreviousFlip - tNextFlip) >= 1/d.framerate; errors.flipMissCount = errors.flipMissCount + 1; end
    end
    eyetracker.sendMessage('RESPONSE-END', tIdx); % Send message to eyetracker
        
    % Record the final response
    % If key was still pressed down, record response timeout
    tInfo.respOrientation(tIdx) = orientation;
    if ismember(rHandler.currentState, [States.downThisFrame, States.currentlyPressed]), tInfo.respTimeout(tIdx) = true; end

    % Also calculate the behavioural error to use for feedback
    tInfo.behavioralError(tIdx) = circOriDistance(tInfo.stimOrientation(tIdx), tInfo.respOrientation(tIdx));
    if includePT; tInfo.pointAwarded(tIdx) = (abs(tInfo.behavioralError(tIdx)) < PT.value); end  % point awarded if error is less than performance threshold


    %% Confidence response window
    % TODO figure out how confidence angles are reported - I think that the values might be wrong in the ResponseHandler right now
    % if conf.reportConfidence
    %     % Determine which wedge texture to draw, based on the confidence mapping (?) and random direction
    %     % Selects the first texture if they are different, and the second if they are the same
    %     confWedgeTexture = confWedgeTextures{(conf.useConfMapA == tr.confDirection) + 1};
        
    %     % Set the position of the dot wrt the wedge (dependent on confDirection)
    %     if tr.confDirection; orientation = tr.initialConfVal;
    %     else; orientation = 360 - tr.initialConfVal; end
            
    %     % Flip frame BEFORE confidence response to get timing
    %     % Because confidence is IMMEDIATELY after response window, tPreviousFlip doesn't need to be reinitialised
    %     % This means the eyetracker message will be one frame out, but that's fine
    %     eyetracker.sendMessage('CONFIDENCE-START', tIdx); % Send message to eyetracker

    %     % Main while loop to get confidence response
    %     while (tPreviousFlip + 1/d.framerate) < tr.confOffset
    %         tNextFlip = tPreviousFlip + 1/d.framerate;
    %         [cHandler, orientation] = cHandler.updateResponse();

    %         % Calculate contrast and draw textures
    %         contrast = 1 - min(1, max(0,tNextFlip - tr.confDimOnset) / (tr.confOffset - tr.confDimOnset));
    %         Screen('DrawTexture', windowID, confWedgeTexture, [], confRect, tr.confOrientation, [], contrast);
    %         Screen('DrawTexture', windowID, confDotTexture, [], confRect, tr.confOrientation + orientation, [], contrast);
    %         Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
            
    %         % Flip screen, check for missed flips and update the tNextFlip predicted value
    %         tPreviousFlip = Screen('Flip', windowID);
    %         if (tPreviousFlip - tNextFlip) >= 1/d.framerate, errors.flipMissCount = errors.flipMissCount + 1; end
    %     end
        
    %     eyetracker.sendMessage('CONFIDENCE-END', tIdx);
    %     Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
    %     Screen('Flip', windowID);
        
    %     % Take final response values
    %     % TODO figure out why 360 - x; what does confidence mapping actually do
    %     if tr.confDirection; tInfo.confResponseVal(tIdx) = orientation;
    %     else; tInfo.confResponseVal(tIdx) = 360 - orientation; end
        
    %     % Should work once we implement the new architecture.
    %     if ismember(cHandler.currentState, [States.downThisFrame, States.currentlyPressed]), tInfo.confRespTimeout(tIdx) = inf; end
    % end

    %% Use ITI time to process response data as a table
    [rHandler, currResponseTable] = rHandler.endTrial(); % Get the response data from the handler object
    responseTable = [responseTable; currResponseTable];  % Append the new data to the table

    % if conf.reportConfidence
    %     [cHandler, currResponseTable] = cHandler.endTrial(); % Get the confidence data from the handler object
    %     confResponseTable = [confResponseTable; currResponseTable];  % Append the new data to the table
    % end

end


%% Calculate timing errors
% Calculate errors in the timing of the stimulus onsets and offsets (when gap between frames was longer than frame time)
errors.stimOnsetMisses = sum(tInfo.stimOnsetErrors(:) > 1/d.framerate); 
errors.stimOffsetMisses = sum(tInfo.stimOffsetErrors(:) > 1/d.framerate); 
errors.avgStimLength = mean(tInfo.truePresentationT(:)) * 1000;  % in ms
errors.avgStimLengthError = mean(abs(tInfo.truePresentationT(:)-t.durStim)) * 1000;  % with respect to requested stimulus length

fprintf(['\nBy my own estimate, Screen(''Flip'') missed the requested screen retrace ', num2str(errors.flipMissCount), ' times during the response windows.\nStimulus on- and offsets were missed a total of ', num2str(errors.stimOnsetMisses), ' and ', num2str(errors.stimOffsetMisses), ' times, respectively.\nOn average, the time actually spent on screen by the stimulus was ', num2str(errors.avgStimLength, '%2.2f'), ' ms. The average error was ', num2str(errors.avgStimLengthError, '%3.2f'), ' ms.\n\n']);


%% Save data
if g.saveData; saveInFolder(filename, {'g', 's', 't', 'd', 'k', 'pix', 'responseTable', 'tInfo', 'errors'}); end


%% Finalise
% Now we wait for the final trial to end
LastTrialEnd = tInfo.trialOnset(end) + t.durTrial + t.durPostFix;
while GetSecs < LastTrialEnd; WaitSecs(0.001); end

% We immediately display a blank screen to give a cue to the participant in case feedback isn't ready to load yet
Screen('Flip', windowID);

% Save eyetracker response
eyetracker.endRun(fileHandler.genPath(suffix='eyetracking.edf'));


end


