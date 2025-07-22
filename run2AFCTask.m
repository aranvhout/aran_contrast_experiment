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
errors.firstOnsetMisses = NaN; 
errors.firstOffsetMisses = NaN; 
errors.avgFirstLength = NaN;  % in ms
errors.avgFirstLengthError = NaN;
errors.secondOnsetMisses = NaN; 
errors.secondOffsetMisses = NaN; 
errors.avgSecondLength = NaN;  % in ms
errors.avgSecondLengthError = NaN;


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
tInfo = table(); nT = g.nTrialsInRun2AFC;
tInfo.trialN = (1:nT)';                                 % Trial number
tInfo.runN = runTable.runN;                             % Run number

% Stimulus variables
tInfo.stimContrast = repmat(s.stimContrast, nT, 1);     % Single stimulus contrast for ref and probe on all trials

tInfo.refImage = repmat({[]}, nT, 1);                   % stimulus images, (cells; indexed with {})
tInfo.refOri = runTable.refOri;                         % Gabor orientations (0-2pi radians)
tInfo.refPhase = 2*pi * rand(nT, 1);                    % Gabor phases

tInfo.probeImage = repmat({[]}, nT, 1);                 % stimulus images, (cells; indexed with {})
tInfo.probeOri = runTable.probeOri;                     % Gabor orientations (0-2pi radians)
tInfo.probePhase = 2*pi * rand(nT, 1);                  % Gabor phases

% Onset errors
tInfo.firstOnsetErrors = NaN(nT, 1);
tInfo.firstOffsetErrors = NaN(nT, 1);
tInfo.firstTruePresentationT = NaN(nT, 1);                % actual stimulus presentation time
tInfo.secondOnsetErrors = NaN(nT, 1);
tInfo.secondOffsetErrors = NaN(nT, 1);
tInfo.secondTruePresentationT = NaN(nT, 1);             

% Response variables
tInfo.refInterval = runTable.refInterval;               % Interval of the reference stimulus (1 or 2)
tInfo.orientationDiff = abs(runTable.probeDif);         % Absolute orientation difference between ref and probe (in radians)
tInfo.intervalOriDiff = runTable.intervalOriChange;     % Difference in orientation from first to second interval
tInfo.isClockwise = runTable.wasClockwise;              % Whether second interval was clockwise of first interval (true/false)
tInfo.respClockwise = NaN(nT, 1);                       % whether participants responded clockwise (1) or counterclockwise (0)
tInfo.respTime = NaN(nT, 1);                            % time of response
tInfo.respCorrect = NaN(nT, 1);                         % whether response was correct

% Trial timing variables (assigned after initial screen)
tInfo.trialOnset = NaN(nT, 1);
tInfo.secondOnset= NaN(nT, 1);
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
eyetracker = eyetracker.startRun(fileHandler.runN);
Screen('DrawTexture', windowID, fixTexture, [], fixBb);
Screen('Flip', windowID);


%% Assign trialOnset variables
% Now that we have sessionStart time, calculate the exact trial onset times
% t.durPreFix is the (one-time) duration of the fixation screen before the first trial
% We also transpose trialOnset it so it fits into the table as a column vector
tInfo.trialOnset = (sessionStart + t.durPreFix + ((1:nT) - 1)*t.durTrial)';
tInfo.secondOnset = tInfo.trialOnset + t.durStim + t.durISI;

tInfo.responseOnset = tInfo.secondOnset+ t.durStim;
tInfo.responseOffset = tInfo.responseOnset + t.durResp;


%% Start trial
for tIdx = 1 : nT
    % Get reference to current trial info, for easy accessing during this loop iteration
    tr = tInfo(tIdx, :);

    % Put relevant variables in a struct so we can index them
    % Put relevant variables into a struct so we can index them
    st = struct();
    st.image = {tr.refImage, tr.probeImage};
    st.ori = {tr.refOri, tr.probeOri};
    st.phase = {tr.refPhase, tr.probePhase};
    
    % Ensure eyetracker is connected at start of each trial
    eyetracker.checkConnection(tIdx);

    % Prepare the stimulus textures that will be needed during the current trial in the inter-trial interval
    % Note we exclude offset frame when calling createGaborTextures
    tInfo.refImage{tIdx} = createGaborImage(stimSpatialFrequency, tr.refOri, tr.refPhase, 0, opacityMask);
    tInfo.probeImage{tIdx} = createGaborImage(stimSpatialFrequency, tr.probeOri, tr.probePhase, 0, opacityMask);

    st.textures = {
        createGaborTextures(windowID, tInfo.refImage{tIdx}, relStimFrametimes(1:end-1), tr.stimContrast, g.bgColor, s.stimContrastModulation), ...
        createGaborTextures(windowID, tInfo.probeImage{tIdx}, relStimFrametimes(1:end-1), tr.stimContrast, g.bgColor, s.stimContrastModulation)
    };


    %% Present first flash cue and stimulus
    % Present pre-stimulus flash cue
    % t.onsetCue is negative, so we're still within the inter-trial-interval (I think?)
    Screen('DrawTexture', windowID, flashTexture, [], fixBb);
    Screen('Flip', windowID, tr.trialOnset + t.onsetFlash);
    
    % Present normal fixation dot after flash
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID, tr.trialOnset + t.onsetFlash + t.durFlash);

    % Present first stimulus
    firstStim = tr.refInterval;  % 1 to show ref first, 2 to show probe first
    firstFlip = true;
    for frameIdx = 1: nStimFrames
        handleQuit(k.quitKeyCode);
        Screen('DrawTexture', windowID, st.textures{firstStim}(frameIdx));
        Screen('DrawTexture', windowID, fixTexture, [], fixBb);

        if firstFlip
            firstOnsetTime = Screen('Flip', windowID, tr.trialOnset);
            absStimFrametimes = firstOnsetTime + relStimFrametimes;
            eyetracker.sendMessage(tIdx, 'FIRST_ON'); % Send message to eyetracker
            firstFlip = false;
        else
            Screen('Flip', windowID, absStimFrametimes(frameIdx));
        end
    end
    Screen('Close', st.textures{firstStim}); % Close stimulus texture to clear up RAM
    
    % Present ISI fixation dot and calculate timing errors
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    
    % We use our final absolute stim frametime as offset because this includes the predicted OFFSET time        
    firstOffsetTime = Screen('Flip', windowID, absStimFrametimes(end));
    eyetracker.sendMessage(tIdx, 'FIRST_OFF');

    % Compute actual stimulus length and stimulus errors
    tInfo.firstOnsetErrors(tIdx) = firstOnsetTime - tr.trialOnset;
    tInfo.firstOffsetErrors(tIdx) = firstOffsetTime - absStimFrametimes(end);
    tInfo.firstTruePresentationT(tIdx) = firstOffsetTime - firstOnsetTime;


    %% Present probe flash cue and stimulus
    % Present pre stimulus flash cue
    Screen('DrawTexture', windowID, flashTexture, [], fixBb);
    Screen('Flip', windowID, tr.secondOnset + t.onsetFlash);
    
    % Present normal fixation dot after flash
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID, tr.secondOnset + t.onsetFlash + t.durFlash);

    % Present probe stimulus
    secondStim = mod(firstStim, 2) + 1;  
    firstFlip = true;
    for frameIdx = 1: nStimFrames
        handleQuit(k.quitKeyCode);
        Screen('DrawTexture', windowID, st.textures{secondStim}(frameIdx));
        Screen('DrawTexture', windowID, fixTexture, [], fixBb);

        if firstFlip
            secondOnsetTime = Screen('Flip', windowID, tr.secondOnset);
            absStimFrametimes = secondOnsetTime + relStimFrametimes;
            eyetracker.sendMessage(tIdx, 'SECOND_ON'); % Send message to eyetracker
            firstFlip = false;
        else
            Screen('Flip', windowID, absStimFrametimes(frameIdx));
        end
    end
    Screen('Close', st.textures{secondStim}); % Close stimulus texture to clear up RAM
    

    % Prepare response fixation dot and calculate timing errors
    Screen('DrawTexture', windowID, respFixTexture, [], fixBb);
    
    % We use our final absolute stim frametime as offset because this includes the predicted OFFSET time        
    probeOffsetTime = Screen('Flip', windowID, absStimFrametimes(end));
    eyetracker.sendMessage(tIdx, 'SECOND_OFF');

    % Compute actual stimulus length and stimulus errors
    tInfo.secondOnsetErrors(tIdx) = secondOnsetTime - tr.trialOnset;
    tInfo.secondOffsetErrors(tIdx) = probeOffsetTime - absStimFrametimes(end);
    tInfo.secondTruePresentationT(tIdx) = probeOffsetTime - secondOnsetTime;


    %% Orientation response 
    eyetracker.sendMessage(tIdx, 'RESPONSE_ON'); % Send message to eyetracker
    
    % Register left or right key press as response during main loop
    hasResponded = false;
    while GetSecs < tr.responseOffset
        if hasResponded == false
            [~, currTime, keys] = getKey();
            handleQuit(k.quitKeyCode, keys);
            if length(keys) ~= 1 || ~ismember(keys, [k.leftKeyCode, k.rightKeyCode]); continue; end
        
            tInfo.respTime(tIdx) = currTime - tr.responseOnset;  % TODO check this makes sense
            if keys == k.leftKeyCode; tInfo.respClockwise(tIdx) = 0;
            elseif keys == k.rightKeyCode; tInfo.respClockwise(tIdx) = 1; end
            eyetracker.sendMessage(tIdx, 'RESPONSE_RECORDED'); % Send message to eyetracker
            hasResponded = true;
        end
    end
    eyetracker.sendMessage(tIdx, 'RESPONSE_OFF'); % Send message to eyetracker
    disp(tInfo.respClockwise(tIdx))

    % Present normal fixation dot after response
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID);


end


%% Calculate timing errors
% Calculate errors in the timing of the stimulus onsets and offsets (when gap between frames was longer than frame time)
errors.firstOnsetMisses = sum(tInfo.firstOnsetErrors(:) > 1/d.framerate); 
errors.firstOffsetMisses = sum(tInfo.firstOffsetErrors(:) > 1/d.framerate); 
errors.avgFirstLength = mean(tInfo.firstTruePresentationT(:)) * 1000;  % in ms
errors.avgFirstLengthError = mean(abs(tInfo.firstTruePresentationT(:)-t.durStim)) * 1000;  % with respect to requested stimulus length

errors.secondOnsetMisses = sum(tInfo.secondOnsetErrors(:) > 1/d.framerate); 
errors.secondOffsetMisses = sum(tInfo.secondOffsetErrors(:) > 1/d.framerate); 
errors.avgSecondLength = mean(tInfo.secondTruePresentationT(:)) * 1000;  % in ms
errors.avgSecondLengthError = mean(abs(tInfo.secondTruePresentationT(:)-t.durStim)) * 1000;  % with respect to requested stimulus length

fprintf(['\nReference on- and offsets were missed a total of ', num2str(errors.firstOnsetMisses), ' and ', num2str(errors.firstOffsetMisses), ' times, respectively.\nOn average, the time actually spent on screen by the stimulus was ', num2str(errors.avgFirstLength, '%2.2f'), ' ms. The average error was ', num2str(errors.avgFirstLengthError, '%3.2f'), ' ms.\n\n']);
fprintf(['\nReference on- and offsets were missed a total of ', num2str(errors.secondOnsetMisses), ' and ', num2str(errors.secondOffsetMisses), ' times, respectively.\nOn average, the time actually spent on screen by the stimulus was ', num2str(errors.avgSecondLength, '%2.2f'), ' ms. The average error was ', num2str(errors.avgSecondLengthError, '%3.2f'), ' ms.\n\n']);


%% Save data
if g.saveData; saveInFolder(filename, {'g', 's', 't', 'd', 'k', 'tInfo', 'errors'}); end


%% Finalise and show feedback
% We START to generate the feedback because this is very intensive / takes time
% But we don't show it yet
% if g.showFeedbackScreen; fig = generateFeedback(fileHandler, g.nTrialsInRun, d.screenNumber, RT, d.pixTextSize); end

% Now we wait for the final trial to end
LastTrialEnd = tInfo.trialOnset(end) + t.durTrial + t.durPostFix;
while GetSecs < LastTrialEnd; WaitSecs(0.001); end
eyetracker.endRun();

% Now we can show the feedback
% if g.showFeedbackScreen
%     fig.Visible = 'on';
%     drawnow;
% end


end


