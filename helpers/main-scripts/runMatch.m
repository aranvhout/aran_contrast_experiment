function bias = runMatch(configs, stim, eyetracker, fileHandler, runInfo)
arguments
    configs cell;                                           % Cell array of configurations
    stim struct;                                            % Struct of preinitialised stimuli
    eyetracker;                                             % Eyetracker object
    fileHandler BIDSFilehandler;                            % File handler object
    runInfo table;                                          % Struct of run information
end

%% Set up parameters
if ~isnan(runInfo.seed); rng(runInfo.seed); end  % set the random seed for this run
[g, d, t, s, pix, k] = configs{:}; % Unpack parameters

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
tInfo.subID = repmat(fileHandler.subID, nT, 1);     % Subject number
tInfo.runType = repmat(runInfo.runType, nT, 1);     % Run type

% Stimulus variables
% Orientation and contrast are predetermined for all runs when the participant table is created
% (genStimulusTable, called from participants.create) and read in here for this run.
% Participants without a stimulus table fall back to the old per-run generation.
if isfile(participants.stimPath(fileHandler.subID))
    allStim = participants.readStim(fileHandler.subID);
    runStim = allStim(allStim.sesID == fileHandler.sesID & allStim.runN == fileHandler.runN, :);
    runStim = sortrows(runStim, "trialN");          % presentation order
    if height(runStim) < nT
        error('Stimulus table has %d trials for run %d of %s, but the run needs %d.', height(runStim), fileHandler.runN, fileHandler.sesID, nT);
    elseif height(runStim) > nT
        % Happens when testing with a shortened run (office laptops): use the first nT trials
        warning('Stimulus table has %d trials for this run but only %d are used.', height(runStim), nT);
        runStim = runStim(1:nT, :);
    end
    tInfo.stimOrientation = runStim.stimOrientation;    % Gabor orientations (degrees, 0 to <180)
    tInfo.stimContrast = runStim.stimContrast;          % Gabor contrasts (0-1)
    tInfo.oriBin = runStim.oriBin;                      % orientation bin of the cell this trial came from
    tInfo.conBin = runStim.conBin;                      % contrast bin of the cell this trial came from
else
    warning('No stimulus table found for this participant: generating orientations for this run only, with fixed contrast.');
  
end
tInfo.stimPhase = 2*pi * rand(nT, 1);               % Gabor phases

% Timing error variables
tInfo.stimOnsetError = NaN(nT, 1);
tInfo.stimOffsetError = NaN(nT, 1);
tInfo.truePresentationT = NaN(nT, 1);               % actual stimulus presentation time

% Response variables
tInfo.initialResponseVal = 180 * rand(nT, 1);       % initial orientation of the response line
tInfo.respOrientation = NaN(nT, 1);                 % final orientation of response line
tInfo.respTimeout = false(nT, 1);                   % timeout if key held at end of response time
tInfo.behavioralError = NaN(nT, 1);                 % diff between stimulus and response (degrees); NOT used for feedback


%% Display initial experiment screen
if g.showIntroScreen
    % Initial flip
    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB, s.introStimOrientation);
    Screen('Flip', windowID);

    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB, s.introStimOrientation);
    Screen('Flip', windowID);

    % Wait for introStimWaitTime; check if calibration key is pressed 
    if runInfo.useScanner; waitTime = 0; else; waitTime = t.introStimWaitTime; end
    if keyhandler.waitForKeypress(k.calibrate, waitTime); eyetracker.runCalibration(windowID); end   

    % After (optional) initial wait, we redraw prev screen and add text
    prevTexture = Screen('MakeTexture', windowID, Screen('GetImage', windowID));  % Save reference to the screen to redraw after initial wait period
    Screen('DrawTexture', windowID, prevTexture);

    % Render text to screen (previously positioned below the hourglass, now below the response bar area)
    textY = stim.resp.BB(4) + 70;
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

        Screen('DrawTexture', windowID, stim.resp.texture, [], stim.resp.BB, orientation, [], contrast);
        Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);

        % Flip screen and check how far we are from the predicted flip time (tNextFlip)
        tPreviousFlip = Screen('Flip', windowID);
        if (tPreviousFlip - tNextFlip) >= 1/d.framerate; errors.nMissedFlips = errors.nMissedFlips + 1; end
    end
    eyetracker.sendMessage('RESPONSE-END', tIdx); % Send message to eyetracker
        
    % Record the final response
    % If key was still pressed down, record response timeout
    tInfo.respOrientation(tIdx) = orientation;
    if rHandler.currentState == States.currentlyPressed; tInfo.respTimeout(tIdx) = true; end

    % Behavioural error (response vs stimulus). Stored for analysis only: no correct/incorrect
    % classification, no feedback shown.
    tInfo.behavioralError(tIdx) = circOriDistance(tInfo.stimOrientation(tIdx), tInfo.respOrientation(tIdx));
end


%% Calculate bias
% Mean signed behavioural error (degrees), ignoring timeouts and outliers (>3 std from the mean), as before
timeouts = tInfo.respTimeout;
rawBias = mean(tInfo.behavioralError(~timeouts), 'omitnan');
rawStd = std(tInfo.behavioralError(~timeouts), 'omitnan');
outliers = (abs(tInfo.behavioralError - rawBias) > 3*rawStd) & ~timeouts;
bias = mean(tInfo.behavioralError(~timeouts & ~outliers), 'omitnan');
disp(table(runInfo.runType, bias, VariableNames={'runType', 'bias'}));


%% Calculate timing errors
% Calculate errors in the timing of the stimulus onsets and offsets (when gap between frames was longer than frame time)
errors.stimOnsetMisses = sum(tInfo.stimOnsetError(:) > 1/d.framerate); 
errors.stimOffsetMisses = sum(tInfo.stimOffsetError(:) > 1/d.framerate); 
errors.avgStimLengthError = mean(abs(tInfo.truePresentationT(:)-t.durStim)) * 1000;
disp(errors);


%% Save data
% We save everything relevant in the .mat file but then also directly save to .csv files for human readability and non-MATLAB access
if g.saveData    
    saveInFolder(filenames.mat, {'g', 's', 't', 'd', 'k', 'pix', 'tInfo', 'errors'})  % also checks folder exists, which is good (why we do this first)

    writelines(jsonencode(struct('g',g, 's',s, 't',t, 'd',d, 'k',k, 'pix',pix), 'PrettyPrint',true), filenames.parameters);
    writetable(tInfo, filenames.trialInfo);
    writetable(rmmissing(rHandler.responseTable), filenames.responseTable);
    writetable(errors, filenames.errors);
end


%% Finalise
% Now we wait for the final trial to end
LastTrialEnd = tInfo.trialOnset(end) + t.durTrial + t.durPostFix;
while GetSecs < LastTrialEnd; WaitSecs(0.001); end

% We immediately display a blank screen to signal the end of the run
Screen('Flip', windowID);

% Save eyetracker response
etFilepath = BIDSFilehandler(projectName=g.projectName, modalityFolder="eyetrack", defaultSuffix="physio.edf", runN=fileHandler.runN, sesID=fileHandler.sesID, subID=fileHandler.subID).genPath();
eyetracker.endRun(etFilepath);


end