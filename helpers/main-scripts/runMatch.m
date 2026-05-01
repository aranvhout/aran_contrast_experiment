function [behVariance, bias, guessRate] = runMatch(configs, stim, eyetracker, fileHandler, runInfo)
arguments
    configs cell;                                           % Cell array of configurations
    stim struct;                                            % Struct of preinitialised stimuli
    eyetracker;                                             % Eyetracker object
    fileHandler BIDSFilehandler;                            % File handler object
    runInfo table;                                          % Struct of run information
end

%% Set up parameters
if ~isnan(runInfo.seed); rng(runInfo.seed); end  % set the random seed for this run
[g, d, t, s, pix, k, thresh] = configs{:}; % Unpack parameters

% Generate the filenames for each structure that will be saved and ensure none exist
if g.saveData
    filenames.mat = fileHandler.genPath();  % use default filename for .mat file
    filenames.parameters = fileHandler.genPath(suffix="parameters.json");
    filenames.trialInfo = fileHandler.genPath(suffix="trialInfo.csv");  % Generate filename for tInfo table
    filenames.responseTable = fileHandler.genPath(suffix="responseTable.csv");  % Generate filename for response table
    filenames.errors = fileHandler.genPath(suffix="errors.csv");  % Generate filename for errors table

    % Check all paths are free
    for f = fieldnames(filenames)'  % Loop through each field in the filenames struct
        if exist(filenames.(f{:}), 'file'); error('File %s already exists. Please choose a different filename.', filenames.(f{:})); end
    end
end

% Get the performance threshold
% Take beh variance from ppJson
performanceThreshold = runInfo.threshDeg;
isPractice = isnan(performanceThreshold);

% Get other variables
windowID = d.windowID;  % Get the window ID from the parameters
runID = fileHandler.genID(); % Get unique ID for this run (includes participant, session and run)
% Initialise keyhandler
% Note, this is different to ResponseHandler... TODO make this clearer / integrate both somehow?
keyhandler = KeyHandler(k.quit);

% Generate the relative times of each frame of the stimulus display (used when generating textures)
% Note that stimFrametimes includes the predicted offset time (which should not be rendered)
[relStimFrametimes, nStimFrames] = getRelativeFrames(t.durStim, d.framerate);

% Initialise ResponseHandlers and tables to store response information efficiently across trials
nResponseRows = ceil(t.durResp * d.framerate * g.nTrialsInRunMatch * 1.1);  % calculate number of rows to preallocate for response table, with 10% extra just in case
rHandler = ResponseHandler(runID, nResponseRows, k, k.left, k.right);
% responseTable = table();
    
% Initialise errors struct (ms for all values except flipMissCount)
errors = table();
errors.runID = runID;
errors.nMissedFlips = 0;
errors.stimOnsetMisses = nan;
errors.stimOffsetMisses = nan;
errors.avgStimLengthError = nan;


%% Define trialInfo table which will be used to store data
% Variables with empty values (NaN, {}) will be assigned during the experiment
tInfo = table(); nT = g.nTrialsInRunMatch;

tInfo.trialN = (1:nT)';                             % Trial number
tInfo.runN = repmat(fileHandler.runN, nT, 1);       % Run number
tInfo.sesID = repmat(fileHandler.sesID, nT, 1);     % Session id
tInfo.subID = repmat(fileHandler.subID, nT, 1);       % Subject number

tInfo.performanceThreshold = repmat(performanceThreshold, nT, 1);   % Performance threshold (degrees)
tInfo.runType = repmat(runInfo.runType, nT, 1);                             % Run type (narrowThreshold / wideThreshold)
tInfo.targetPerformance = repmat(runInfo.targetPerformance, nT, 1);  % target performance for the run
tInfo.trialFeedback = repmat(runInfo.giveTrialFeedback, nT, 1);  %  whether trial-by-trial feedback was given for the run

% Stimulus variables
tInfo.stimOrientation = calcStimAngles(nT);         % Gabor orientations (0-2pi radians)
tInfo.stimPhase = 2*pi * rand(nT, 1);               % Gabor phases
tInfo.stimContrast = repmat(s.stimContrast, nT, 1);

% Timing error variables
tInfo.stimOnsetError = NaN(nT, 1);
tInfo.stimOffsetError = NaN(nT, 1);
tInfo.truePresentationT = NaN(nT, 1);               % actual stimulus presentation time

% Response variables
tInfo.initialResponseVal = 180 * rand(nT, 1);       % initial orientation of the response line
tInfo.respOrientation = NaN(nT, 1);                 % final orientation of response line
tInfo.respTimeout = false(nT, 1);                   % timeout if key held at end of response time
tInfo.behavioralError = NaN(nT, 1);                 % diff between stimulus and response (degrees)
tInfo.pointAwarded = zeros(nT, 1);                  % whether a point was awarded for each trial
tInfo.nPoints = zeros(nT, 1);                       % points awarded based on performance

% Define the hourglass and response bar hourglass stimuli
[hgBb, hgTexture] = createHourglass(windowID, pix.stimOuterRad*0.75, performanceThreshold, s.introHourglassBrightness, pix.respInnerRadius, 1, pix.stimFadeRange*2);
[stimHg.BB, stimHg.texture] = createHourglass(windowID, pix.respLineRadius, performanceThreshold, 170, pix.respInnerRadius, 1, pix.stimFadeRange/5);


%% Display initial experiment screen
if g.showIntroScreen
    % Initial flip
    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB, s.introStimOrientation);
    Screen('Flip', windowID);

    if ~isPractice
        % If in main trials, prepare hourglass screen textures and initial wait
        % Prepare hourglass screen textures and flip
        Screen('DrawTexture', windowID, hgTexture, [], hgBb, s.introStimOrientation);
        Screen('DrawTexture', windowID, stim.resp.texture, [], stim.resp.BB, s.introStimOrientation);
    end

    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB, s.introStimOrientation);
    Screen('Flip', windowID);

    % Wait for introStimWaitTime; check if calibration key is pressed 
    if runInfo.useScanner; waitTime = 0; else; waitTime = t.introStimWaitTime; end
    if keyhandler.waitForKeypress(k.calibrate, waitTime); eyetracker.runCalibration(windowID); end   

    % After (optional) initial wait, we redraw prev screen and add text
    prevTexture = Screen('MakeTexture', windowID, Screen('GetImage', windowID));  % Save reference to the hourglass screen to redraw after initial wait period
    Screen('DrawTexture', windowID, prevTexture);

    % Render text to screen
    textY = hgBb(4);
    msg = ["Press a response\nkey to continue", "Waiting for scanner..."];
    DrawFormattedText(windowID, char(msg(runInfo.useScanner + 1)), 'center', textY, 0);

    Screen('Flip', windowID);
    
    % Handle second wait until a response (or the trigger if in scanner) is pressed
    while true
        keypress = keyhandler.waitForKeypress([k.calibrate, k.trigger, k.left, k.right]);
        if keypress == k.calibrate; eyetracker.runCalibration(windowID); end
        if (runInfo.useScanner && keypress == k.trigger) || (~runInfo.useScanner && (keypress == k.left || keypress == k.right)); break; end
    end
end
sessionStart = GetSecs;


%% Flip the start of run fixation (displays once per run)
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
tInfo.responseDimOnset = tInfo.responseOffset + t.onsetRespDim;  % onsetRespDim is negative, we subtract from the end
tInfo.trialFeedbackOffset = tInfo.responseOffset + t.durTrialFeedback;
tInfo.trialFeedbackDimOnset = tInfo.trialFeedbackOffset + t.onsetFeedbackDim;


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

    % Print stim orientation
    fprintf("Stimulus orientation = %s", tr.stimOrientation)

    % Initialise response handlers
    rHandler = rHandler.startResponse(tIdx, tr.responseOnset, tr.initialResponseVal);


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
        handleQuit(k.quit);
        Screen('DrawTexture', windowID, stimTextures(frameIdx));
        Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);

        if firstFlip
            stimOnsetTime = Screen('Flip', windowID, tr.trialOnset);
            absStimFrametimes = stimOnsetTime + relStimFrametimes;  % SUBTRACT HALF THE FRAME TO TRY TO PREVENT ERRORS
            eyetracker.sendMessage('STIMULUS-START', tIdx); % Send message to eyetracker
            firstFlip = false;
        else
            Screen('Flip', windowID, absStimFrametimes(frameIdx) - (0.5/d.framerate)); % Flip half way into the frame to prevent errors
        end
    end
    
    
    %% Fixation
    % Prepare fixation dot
    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
    
    % We use our final absolute stim frametime as offset because this includes the predicted OFFSET time        
    stimOffsetTime = Screen('Flip', windowID, absStimFrametimes(end));
    eyetracker.sendMessage('STIMULUS-END', tIdx);

    % Close stimulus textures to clear up RAM
    Screen('Close', stimTextures);

    % Compute actual stimulus length and stimulus errors
    tInfo.stimOnsetError(tIdx) = stimOnsetTime - tr.trialOnset;
    tInfo.stimOffsetError(tIdx) = stimOffsetTime - absStimFrametimes(end);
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

        % Draw hourglass
        if (g.showResponseWedge) && ~isPractice; Screen('DrawTexture', windowID, stimHg.texture, [], stimHg.BB, orientation, [], contrast*1.5); end

        Screen('DrawTexture', windowID, stim.resp.texture, [], stim.resp.BB, orientation, [], contrast);
        Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);

        % Print response orientation
        fprintf("Response orientation = %s", orientation)

        % Flip screen and check how far we are from the predicted flip time (tNextFlip)
        tPreviousFlip = Screen('Flip', windowID);
        if (tPreviousFlip - tNextFlip) >= 1/d.framerate; errors.nMissedFlips = errors.nMissedFlips + 1; end
    end
    eyetracker.sendMessage('RESPONSE-END', tIdx); % Send message to eyetracker
        
    % Record the final response
    % If key was still pressed down, record response timeout
    tInfo.respOrientation(tIdx) = orientation;
    if rHandler.currentState == States.currentlyPressed; tInfo.respTimeout(tIdx) = true; end

    % Also calculate the behavioural error to use for feedback
    tInfo.behavioralError(tIdx) = circOriDistance(tInfo.stimOrientation(tIdx), tInfo.respOrientation(tIdx));
    tInfo.pointAwarded(tIdx) = (abs(tInfo.behavioralError(tIdx)) < performanceThreshold);  % point awarded if error is less than performance threshold


    %% Handle trial-by-trial feedback
    % We show another response bar at the true angle of the stimulus
    if runInfo.giveTrialFeedback
        % Feedback is red if a point wasn't awarded, otherwise green (always green on practice trials)
        if ~isPractice && ~tInfo.pointAwarded(tIdx); feedbackCol = s.incorrFeedbackColor; else; feedbackCol = s.corrFeedbackColor; end

        
        while tPreviousFlip < tr.trialFeedbackOffset
            % Calculate contrast
            contrast = max(0, 1 - max(0, (GetSecs - tr.trialFeedbackDimOnset)) / (tr.trialFeedbackOffset - tr.trialFeedbackDimOnset));

            Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
            if (g.showResponseWedge) && ~isPractice; Screen('DrawTexture', windowID, stimHg.texture, [], stimHg.BB, orientation, [], contrast); end
            Screen('DrawTexture', windowID, stim.resp.texture, [], stim.resp.BB, orientation, [], contrast*1.5);
            Screen('DrawTexture', windowID, stim.resp.feedbackTexture, [], stim.resp.BB, tInfo.stimOrientation(tIdx), [], [], [feedbackCol contrast*255]);
            tPreviousFlip = Screen('Flip', windowID);
        end


        % Wait for feedback offset, then just show fixation
        while GetSecs < tr.trialFeedbackOffset; end
        Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
        Screen('Flip', windowID);
    end
end


%% Update ppJson with the new weighted behavioral variance measure for this threshold
% First we remove outliers greater than 3std from the data
% We should also ignore timeouts for good measure
timeouts = tInfo.respTimeout;
rawBehVariance = std(tInfo.behavioralError(~timeouts), 'omitnan');
rawBias = mean(tInfo.behavioralError(~timeouts), 'omitnan');

% Compute outliers (will be ignored for properties of the Gaussian)
outliers = (abs(tInfo.behavioralError - rawBias) > 3*rawBehVariance) & (~timeouts);

behVariance = std(tInfo.behavioralError(~timeouts & ~outliers), 'omitnan');
bias = mean(tInfo.behavioralError(~timeouts & ~outliers), 'omitnan');
guessRate = sum(outliers) / sum(~timeouts);

pCorrect = sum(tInfo.pointAwarded(~timeouts)) / sum(~timeouts);
disp(table(runInfo.runType, behVariance, bias, guessRate, pCorrect, VariableNames={'runType', 'behVariance', 'bias', 'guessRate', 'pCorrect'}));


%% Calculate timing errors
% Calculate errors in the timing of the stimulus onsets and offsets (when gap between frames was longer than frame time)
errors.stimOnsetMisses = sum(tInfo.stimOnsetError(:) > 1/d.framerate); 
errors.stimOffsetMisses = sum(tInfo.stimOffsetError(:) > 1/d.framerate); 
errors.avgStimLengthError = mean(abs(tInfo.truePresentationT(:)-t.durStim)) * 1000;
disp(errors);


%% Save data
% We save everything relevant in the .mat file but then also directly save to .csv files for human readability and non-MATLAB access
if g.saveData    
    saveInFolder(filenames.mat, {'g', 's', 't', 'd', 'k', 'pix', 'tInfo', 'errors', 'thresh'})  % also checks folder exists, which is good (why we do this first)

    writelines(jsonencode(struct('g',g, 's',s, 't',t, 'd',d, 'k',k, 'pix',pix, 'thresh',thresh), 'PrettyPrint',true), filenames.parameters);
    writetable(tInfo, filenames.trialInfo);
    writetable(rmmissing(rHandler.responseTable), filenames.responseTable);
    writetable(errors, filenames.errors);
end


%% Finalise
% Now we wait for the final trial to end
LastTrialEnd = tInfo.trialOnset(end) + t.durTrial + t.durPostFix;
while GetSecs < LastTrialEnd; WaitSecs(0.001); end

% We immediately display a blank screen to give a cue to the participant in case feedback isn't ready to load yet
Screen('Flip', windowID);

% Save eyetracker response
etFilepath = BIDSFilehandler(projectName=g.projectName, modalityFolder="eyetrack", defaultSuffix="physio.edf", runN=fileHandler.runN, sesID=fileHandler.sesID, subID=fileHandler.subID).genPath();
eyetracker.endRun(etFilepath);


end


