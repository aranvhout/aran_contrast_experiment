function run2AFCTask(filename, configs, eyetracker, fileHandler, runTable)

%% Set up parameters
[g, d, t, s, k] = configs{:}; % unpack parameters
windowID = d.windowID;  % get window ID for easy access

% Convert everything that we need to pixels explicitly (also ensures pixel values are even)
[fixRad, stimOuterRad, stimInnerRad, stimFadeRange] = matsplit(deg2pix([s.fixRad, s.stimOuterRad, s.stimInnerRad, s.stimFadeRange], d.pixPerDeg));
stimSpatialFrequency = s.stimSpatialFrequency / d.pixPerDeg;  % Have to divide to convert to cycles / pixel

% Generate the relative times of each frame of the stimulus display (used when generating textures)
% Note that stimFrametimes includes the predicted offset time (which should not be rendered)
[relStimFrametimes, nStimFrames] = getRelativeFrames(t.durStim, d.framerate);

% Initialise errors struct
errors = struct();
errors.refOnsetMisses = NaN; 
errors.refOffsetMisses = NaN; 
errors.avgRefLength = NaN;  % in ms
errors.avgRefLengthError = NaN;
errors.probeOnsetMisses = NaN; 
errors.probeOffsetMisses = NaN; 
errors.avgProbeLength = NaN;  % in ms
errors.avgProbeLengthError = NaN;


%% Generate stimulus images to use
% Fixation bullseye stimulus
[fixBb, fixTexture] = createFixation(windowID, fixRad, 3, s.fixTexScaling);

% Cue flash fixation stimulus
[~, flashTexture] = createFixation(windowID, fixRad, 1, s.fixTexScaling);

% Cue repsonse fixation stimulus
[~, respFixTexture] = createFixation(windowID, fixRad, 3, s.fixTexScaling, [0, 127]);

% Gabor opacity mask (textures made on a trial by trial basis)
opacityMask = createGaborOpacityMask(stimOuterRad, stimInnerRad, stimFadeRange);


%% Define trialInfo table which will be used to store data
% Variables with empty values (NaN, {}) will be assigned during the experiment
tInfo = table(); nT = g.nTrials; % Number of trials

% Stimulus variables
tInfo.stimContrast = repmat(s.stimContrast, nT, 1); % Single stimulus contrast for ref and probe on all trials

tInfo.refImage = repmat({[]}, nT, 1);              % stimulus images, (cells; indexed with {})
tInfo.refOrientation   = calcStimAngles(nT);          % Gabor orientations (0-2pi radians)
tInfo.refPhase   = 2*pi * rand(nT, 1);                % Gabor phases
tInfo.refOnsetErrors = NaN(nT, 1);
tInfo.refOffsetErrors = NaN(nT, 1);
tInfo.refTruePresentationT = NaN(nT, 1);               % actual stimulus presentation time

tInfo.probeImage = repmat({[]}, nT, 1);              % stimulus images, (cells; indexed with {})
tInfo.probeOrientation = calcStimAngles(nT);         % Gabor orientations (0-2pi radians)
tInfo.probePhase = 2*pi * rand(nT, 1);               % Gabor phases
tInfo.probeOnsetErrors = NaN(nT, 1);
tInfo.probeOffsetErrors = NaN(nT, 1);
tInfo.probeTruePresentationT = NaN(nT, 1);             

% Response variables
tInfo.isClockwise = NaN(nT, 1);                     % WHETHER STIMULUS IS CLOCKWISE - INTEGRATE INTO STIMULUS ANGLE GENERATION.
tInfo.resp = NaN(nT, 1);                            % whether participants responded clockwise (1) or counterclockwise (0)
tInfo.respTime = NaN(nT, 1);                        % time of response
tInfo.respCorrect = NaN(nT, 1);                     % whether response was correct

% Trial timing variables (assigned after initial screen)
tInfo.trialOnset = NaN(nT, 1);
tInfo.probeOnset = NaN(nT, 1);
tInfo.responseOnset = NaN(nT, 1);
tInfo.responseOffset = NaN(nT, 1);



%% Display initial experiment screen
% First, if skipping the screen entirely, just record experiment start time
if ~g.showIntroScreen; sessionStart = GetSecs;
else
    % Now we draw the rest of the intro screen
    % Set text y-coordinate to just below bottom of hourglass
    msg = ["Press any key to continue", "Waiting for scanner..."];
    textY = 0.55 * d.windowRect(4);
    DrawFormattedText(windowID, char(msg(g.inScanner + 1)), 'center', textY, 255);
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID);

    % Wait for keypress
    while true
        [keyIsDown, secs, keys] = getKey();
        handleQuit(k.quitKeyCode, keys);
        if (g.inScanner && any(strcmpi(keys, '5%'))) || (~g.inScanner && keyIsDown); break; end
    end
    sessionStart = secs;
end

% Flip the initial fixation screen (displays once per run)
eyetracker = eyetracker.startSession(fileHandler.runN);
Screen('DrawTexture', windowID, fixTexture, [], fixBb);
Screen('Flip', windowID);


%% Assign trialOnset variables
% Now that we have sessionStart time, calculate the exact trial onset times
% t.durPreFix is the (one-time) duration of the fixation screen before the first trial
% We also transpose trialOnset it so it fits into the table as a column vector
tInfo.trialOnset = (sessionStart + t.durPreFix + ((1:nT) - 1)*t.durTrial)';
tInfo.probeOnset = tInfo.trialOnset + t.durStim + t.durISI;

tInfo.responseOnset = tInfo.probeOnset + t.durStim;
tInfo.responseOffset = tInfo.responseOnset + t.durResp;


%% Start trial
for tIdx = 1 : nT
    % Get reference to current trial info, for easy accessing during this loop iteration
    tr = tInfo(tIdx, :);
    
    % Ensure eyetracker is connected at start of each trial
    eyetracker.checkConnection(tIdx);

    % Prepare the stimulus textures that will be needed during the current trial in the inter-trial interval
    % Note we exclude offset frame when calling createGaborTextures
    tInfo.refImage{tIdx} = createGaborImage(stimSpatialFrequency, tr.refOrientation, tr.refPhase, 0, opacityMask);
    refTextures = createGaborTextures(windowID, tInfo.refImage{tIdx}, relStimFrametimes(1:end-1), tr.stimContrast, g.bgColor, s.stimContrastModulation);
    
    tInfo.probeImage{tIdx} = createGaborImage(stimSpatialFrequency, tr.probeOrientation, tr.probePhase, 0, opacityMask);
    probeTextures = createGaborTextures(windowID, tInfo.probeImage{tIdx}, relStimFrametimes(1:end-1), tr.stimContrast, g.bgColor, s.stimContrastModulation);


    %% Present reference flash cue and stimulus
    % Present pre-stimulus flash cue
    % t.onsetCue is negative, so we're still within the inter-trial-interval (I think?)
    Screen('DrawTexture', windowID, flashTexture, [], fixBb);
    Screen('Flip', windowID, tr.trialOnset + t.onsetFlash);
    
    % Present normal fixation dot after flash
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID, tr.trialOnset + t.onsetFlash + t.durFlash);

    % Present reference stimulus
    firstFlip = true;
    for frameIdx = 1: nStimFrames
        handleQuit(k.quitKeyCode);
        Screen('DrawTexture', windowID, refTextures(frameIdx));
        Screen('DrawTexture', windowID, fixTexture, [], fixBb);

        if firstFlip
            refOnsetTime = Screen('Flip', windowID, tr.trialOnset);
            absStimFrametimes = refOnsetTime + relStimFrametimes;
            eyetracker.message(tIdx, 'REF_ON'); % Send message to eyetracker
            firstFlip = false;
        else
            Screen('Flip', windowID, absStimFrametimes(frameIdx));
        end
    end
    Screen('Close', refTextures); % Close stimulus texture to clear up RAM
    
    % Present ISI fixation dot and calculate timing errors
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    
    % We use our final absolute stim frametime as offset because this includes the predicted OFFSET time        
    refOffsetTime = Screen('Flip', windowID, absStimFrametimes(end));
    eyetracker.message(tIdx, 'REF_OFF');

    % Compute actual stimulus length and stimulus errors
    tInfo.refOnsetErrors(tIdx) = refOnsetTime - tr.trialOnset;
    tInfo.refOffsetErrors(tIdx) = refOffsetTime - absStimFrametimes(end);
    tInfo.refTruePresentationT(tIdx) = refOffsetTime - refOnsetTime;


    %% Present probe flash cue and stimulus
    % Present pre stimulus flash cue
    Screen('DrawTexture', windowID, flashTexture, [], fixBb);
    Screen('Flip', windowID, tr.probeOnset + t.onsetFlash);
    
    % Present normal fixation dot after flash
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID, tr.probeOnset + t.onsetFlash + t.durFlash);

    % Present probe stimulus
    firstFlip = true;
    for frameIdx = 1: nStimFrames
        handleQuit(k.quitKeyCode);
        Screen('DrawTexture', windowID, probeTextures(frameIdx));
        Screen('DrawTexture', windowID, fixTexture, [], fixBb);

        if firstFlip
            probeOnsetTime = Screen('Flip', windowID, tr.probeOnset);
            absStimFrametimes = probeOnsetTime + relStimFrametimes;
            eyetracker.message(tIdx, 'PROBE_ON'); % Send message to eyetracker
            firstFlip = false;
        else
            Screen('Flip', windowID, absStimFrametimes(frameIdx));
        end
    end
    Screen('Close', probeTextures); % Close stimulus texture to clear up RAM
    

    % Prepare response fixation dot and calculate timing errors
    Screen('DrawTexture', windowID, respFixTexture, [], fixBb);
    
    % We use our final absolute stim frametime as offset because this includes the predicted OFFSET time        
    probeOffsetTime = Screen('Flip', windowID, absStimFrametimes(end));
    eyetracker.message(tIdx, 'PROBE_OFF');

    % Compute actual stimulus length and stimulus errors
    tInfo.probeOnsetErrors(tIdx) = probeOnsetTime - tr.trialOnset;
    tInfo.probeOffsetErrors(tIdx) = probeOffsetTime - absStimFrametimes(end);
    tInfo.probeTruePresentationT(tIdx) = probeOffsetTime - probeOnsetTime;


    %% Orientation response 
    eyetracker.message(tIdx, 'RESPONSE_ON'); % Send message to eyetracker
    
    % Register left or right key press as response during main loop
    while GetSecs < tr.responseOffset
        [~, currTime, keys] = getKey();
        handleQuit(k.quitKeyCode, keys);
        if length(keys) ~= 1 || ~ismember(keys, [k.leftKeyCode, k.rightKeyCode]); continue; end

        tInfo.respTime(tIdx) = currTime - tr.responseOnset;  % TODO check this makes sense
        if keys == k.leftKeyCode; tInfo.resp(tIdx) = -1;
        elseif keys == k.rightKeyCode; tInfo.resp(tIdx) = 1; end
        eyetracker.message(tIdx, 'RESPONSE_RECORDED'); % Send message to eyetracker
    end
    eyetracker.message(tIdx, 'RESPONSE_OFF'); % Send message to eyetracker

    % Present normal fixation dot after response
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID);


end


%% Calculate timing errors
% Calculate errors in the timing of the stimulus onsets and offsets (when gap between frames was longer than frame time)
errors.refOnsetMisses = sum(tInfo.refOnsetErrors(:) > 1/d.framerate); 
errors.refOffsetMisses = sum(tInfo.refOffsetErrors(:) > 1/d.framerate); 
errors.avgRefLength = mean(tInfo.refTruePresentationT(:)) * 1000;  % in ms
errors.avgRefLengthError = mean(abs(tInfo.refTruePresentationT(:)-t.durStim)) * 1000;  % with respect to requested stimulus length

errors.probeOnsetMisses = sum(tInfo.probeOnsetErrors(:) > 1/d.framerate); 
errors.probeOffsetMisses = sum(tInfo.probeOffsetErrors(:) > 1/d.framerate); 
errors.avgProbeLength = mean(tInfo.probeTruePresentationT(:)) * 1000;  % in ms
errors.avgProbeLengthError = mean(abs(tInfo.probeTruePresentationT(:)-t.durStim)) * 1000;  % with respect to requested stimulus length

fprintf(['\nReference on- and offsets were missed a total of ', num2str(errors.refOnsetMisses), ' and ', num2str(errors.refOffsetMisses), ' times, respectively.\nOn average, the time actually spent on screen by the stimulus was ', num2str(errors.avgRefLength, '%2.2f'), ' ms. The average error was ', num2str(errors.avgRefLengthError, '%3.2f'), ' ms.\n\n']);
fprintf(['\nReference on- and offsets were missed a total of ', num2str(errors.probeOnsetMisses), ' and ', num2str(errors.probeOffsetMisses), ' times, respectively.\nOn average, the time actually spent on screen by the stimulus was ', num2str(errors.avgProbeLength, '%2.2f'), ' ms. The average error was ', num2str(errors.avgProbeLengthError, '%3.2f'), ' ms.\n\n']);


%% Save data
if g.saveData; saveInFolder(filename, {'g', 's', 't', 'd', 'k', 'tInfo', 'errors'}); end


%% Finalise and show feedback
% We START to generate the feedback because this is very intensive / takes time
% But we don't show it yet
% if g.showFeedbackScreen; fig = generateFeedback(fileHandler, g.nTrials, d.screenNumber, RT, d.pixTextSize); end

% Now we wait for the final trial to end
LastTrialEnd = tInfo.trialOnset(end) + t.durTrial + t.durPostFix;
while GetSecs < LastTrialEnd; WaitSecs(0.001); end
eyetracker.endSession();

% Now we can show the feedback
% if g.showFeedbackScreen
%     fig.Visible = 'on';
%     drawnow;
% end


end


