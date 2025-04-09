function runTask(windowID, p, configs)
% This function runs the confidence task (method-of-adjustment design with
% circular confidence scale) as implemented for testing 2017/08/04 - LG

%% Set up parameters
[g, d, t, s, k] = configs{:}; % Unpack parameters

% Convert everything that we need to pixels explicitly
degValues = num2cell(deg2pix([s.fixRad, s.stimOuterRad, s.stimInnerRad, s.t.stimContrastDecreaseRange, s.respLength, s.respWidth, s.confRad, s.confMinWidth, s.confMaxWidth, s.confDotRad], d.pixPerDeg));

[fixRad, stimOuterRad, stimInnerRad, stimContrastDecreaseRange, respLength, respWidth, confRad, confMinWidth, confMaxWidth, confDotRad] = deal(degValues{:});
% sinSpatialFrequency = 1 / (d.pixPerDeg / s.stimSpatialFrequency);  % Ignore because not used?

windowRect = Screen('Rect', windowID);


%% Generate fixation bull's eye + stimulus cue
% Figure out what's going on here??
fixRadMagnitude = 2*fixRad; % Increase radius by factor 2 to magnify stimulus by 4 for anti-aliasing purposes

fixRect = CenterRect([0 0 2*fixRad 2*fixRad], windowRect);
fixImg = MakeFixation(0,255,d.bgColor, (1/3)*fixRadMagnitude, (2/3)*fixRadMagnitude,fixRadMagnitude);
fixImg(:,:,2) = (fixImg(:,:,1)~=127) * 255; % Make everything that is background color transparent

fixTexture = Screen('MakeTexture', windowID, fixImg);

% Make stimulus cue (white dot)
cueImg = MakeFixation(0, 0, d.bgColor, (1/3)*fixRadMagnitude, (2/3)*fixRadMagnitude, fixRadMagnitude);
cueImg(:,:,2) = (cueImg(:,:,1)~=127) * 255; % Make everything that is background color transparent

cueTexture = Screen('MakeTexture', windowID, cueImg);

%% Prepare stimulus + mask

% Define (variable) properties of stimuli
trial_info = struct;
trial_info(t.nTrialsPerRun).StimOri = [];
trial_info(t.nTrialsPerRun).StimPhase = [];
trial_info(t.nTrialsPerRun).StimImg = [];

list_SinePhases = rand(t.nTrialsPerRun,1) * 2 * pi; % Random phase

% Pick orientations: The full range of orientations (1:180) is split
% into [Ntrials] equal-width bins. From each bin, we randomly pick one
% orientation, so that we end up with a list of 20 orientations. The
% order of the items in this list is then randomized.
% If the 180/Ntrials does not give an integer result, some bins will
% be one element larger than others. Which bins will be larger and
% which will be smaller, is decided randomly and independently in each
% run. [LG, 16/05/2017]

binwidth = floor(180/t.nTrialsPerRun); % Calculate minimum bin size
binwidth = repmat(binwidth, t.nTrialsPerRun, 1); % Create binwidth vector
n_large_bins = mod(180, t.nTrialsPerRun); % Calculate how many "big" bins we need (with one extra element)
if n_large_bins > 0 % If there will be some bins larger than others
    binwidth(1:n_large_bins) = binwidth(1:n_large_bins) + 1; % Update binwidth vector
    binwidth = Shuffle(binwidth); % Randomize the order of small and large bins
end
binlim_upper = cumsum(binwidth); % Get upper bin limits
binlim_lower = binlim_upper - binwidth + 1; % Get lower bin limits
ori_bins = arrayfun(@(u,l) u:l, binlim_lower, binlim_upper, 'UniformOutput', 0); % Organize elements (orientations) into a cell array where each cell represents a bin
ori_bins = cellfun(@Shuffle, ori_bins, 'UniformOutput', 0); % Shuffle elements within each bin

list_SineOris = cellfun(@(x) x(1), ori_bins); % Take the first element from each bin (after shuffling). This gives you the final list of orientations to be used in this run
list_SineOris = Shuffle(list_SineOris); % Shuffle list of sine oris (randomize order)

nCueFrames = t.durCue * d.framerate / 2; % Number of frames per stimulus cue presentation (update every frame)
tCueFramesRelative = linspace(0, t.durCue, nCueFrames+1);
tCueFramesRelative = tCueFramesRelative(1:end-1);

nStimFrames = t.durStim * d.framerate/2; % Number of frames per stimulus presentation (update every other frame)
stimTextures = nan(nStimFrames,1);
frametimes = linspace(0, t.durStim, nStimFrames+1);
frametimes = frametimes(1:end-1);

% Create the linear mask
annMask = makeLinearMaskCircleAnn(2*stimOuterRad, 2*stimOuterRad, stimInnerRad, stimContrastDecreaseRange, stimOuterRad);

%% Prepare confidence marker

trial_info(t.nTrialsPerRun).ConfInitVal = [];

list_ConfInitVals = 360 * rand(t.nTrialsPerRun); % what purpose does this serve? 

list_ConfDirs = round(rand(t.nTrialsPerRun,1));

list_ConfOris = 360 * rand(t.nTrialsPerRun);


confRect = CenterRect([0 0 confRad confRad], windowRect);

confWdgImg = makeCircWedge(confRad, confMinWidth, confMaxWidth, s.confLum, d.bgColor, s.confSymmetry);
confWdgTexture_0 = Screen('MakeTexture', windowID, confWdgImg);
confWdgTexture_1 = Screen('MakeTexture', windowID, flipud(confWdgImg));

confDotImg = makeDecDot(2*confRad, 2*confRad - confMaxWidth, 2*confDotRad, s.confDotLum, d.bgColor);
confDotImg(:, :, 2) = (confDotImg(:, :, 1) ~= 127) * 255; % Make everything that is background color transparent
confDotTexture = Screen('MakeTexture', windowID, confDotImg);

trial_info(t.nTrialsPerRun).ConfInitVal = [];
trial_info(t.nTrialsPerRun).ConfOri = [];
trial_info(t.nTrialsPerRun).ConfDir = [];
trial_info(t.nTrialsPerRun).ConfStart = [];
trial_info(t.nTrialsPerRun).ConfEnd = [];
trial_info(t.nTrialsPerRun).ConfRespVal = [];

%% Prepare match stimulus

% ???
lineImg = makeLine(2*respLength, 2*respLength, 2 *respWidth, 2 * round(sqrt((fixRad*2)^2+(fixRad*2)^2) / 2)); %At this point the LineImg is still an inverse, i.e. member pixels are 1
lineImg = cat(3, ones(size(lineImg))*d.bgColor*(1-s.respContrast), lineImg*255); %Alpha layer with member pixels opaque, revealing a uniform luminance layer with brightness defined by MatchContrast

matchRect = CenterRect([0 0 respLength respLength], windowRect);
matchTexture = Screen('MakeTexture', windowID, lineImg);

trial_info(t.nTrialsPerRun).MatchInitOri = [];
list_MatchOris = rand(t.nTrialsPerRun,1) * 180; % Draw nTrials random initial orientations for the match stimulus (bar)

trial_info(t.nTrialsPerRun).MatchStart = [];
trial_info(t.nTrialsPerRun).MatchEnd = [];
trial_info(t.nTrialsPerRun).MatchRespOri = [];

%% Prepare for eyetracking

if false
    sx = 50;
    sy = 50;
    
    if g.eyetracking;
        %Check that Eyetracker is connected and we're recording
        if ~Eyelink('IsConnected')
            error('Eyetracker disconnected.');
        else
            p.eyetrackerfile = ['CN', p.SubjectID, sprintf('%03d', p.runNumber)]; %This file has a different name from the beh data files because Eyelink does not allow more than 9 characters
            el = EyelinkInitDefaults(windowID);
            el.callback = [];
            
            %         msg = 'Eyetracker detected. Press ''D'' to perform Drift Correction, or any other key to skip this step.';
            %         DrawFormattedText(wptr, msg, sx, sy, 255, wa);
            %         if Parameters.Situation==1, Screen('DrawTexture', wptr, fixTexture, [], fixRect); end
            %         Screen('Flip', wptr);
            %         [s, keyCode] = KbWait(-1, 2); %-1 ensures only keyboard responses are listened to
            %         if any(strcmp(KbName(keyCode), 'd'))
            %             Screen('DrawTexture', wptr, fixTexture, [], fixRect);
            %             Screen('Flip', wptr);
            %             [fixX, fixY] = RectCenter(fixRect);
            %             EyelinkDoDriftCorrection(el, fixX, fixY, 0); %draw = 0 i.e. we're drawing our own target
            %         end
            
            msg = 'Generating video overlay image...';
            DrawFormattedText(windowID, msg, sx, sy, 255);
            Screen('DrawTexture', windowID, fixTexture, [], fixRect);
            Screen('Flip', windowID);
            
            %Generate a target image to send to the Eyelink host pc for
            %fixation overlay. This has to be done before we start recording
            %because image transfer during recording is not supported
            SineImg = makeSineGrating(stimOuterRad*2, stimOuterRad*2, 1, -pi/180 * list_SineOris(1),...
                list_SinePhases(1), 0, 1, d.pixPerDeg);
            stim = SineImg .* annMask;
            et_stim = stim*s.stimMeanBrightness*0.5 + s.stimMeanBrightness;
            oswptr = Screen('OpenOffscreenWindow', p.ScrNum, d.bgColor, windowRect);
            et_stim_tex = Screen('MakeTexture', windowID, et_stim);
            Screen('DrawTexture', oswptr, et_stim_tex)
            Screen('DrawTexture', oswptr, fixTexture, [], fixRect);
            etimg = Screen('GetImage', oswptr);
            Screen('Close', [et_stim_tex, oswptr]);
            imwrite(etimg, 'etimg.bmp', 'bmp');
            status = Eyelink('ImageTransfer', './etimg.bmp', [], [], [], [], [], [], 16); %For some reason this only works if we put the ./
            if status ~= 0, fprintf('\nWARNING: Failed to transfer target image to Eyelink display Pg.\n'); end %This is not serious enough to crash the programme
            
            %Start recording
            Eyelink('command', 'sample_rate = 1000');
            status = Eyelink('OpenFile', p.eyetrackerfile);
            if status~=0, error(['Failed to open Eyelink EDF file ', p.eyetrackerfile, '.edf']); end
            Eyelink('Message', ['SUBJECT: ', p.SubjectID]);
            Eyelink('Message', ['RUN: ', sprintf('%03d', p.runNumber)]);
            Eyelink('Message', ['SYSTEM DATE & TIME: ', datestr(now, 'dd-mm-yyyy HH:MM:SS')]);
            status = Eyelink('StartRecording', 1, 1, 1, 1);
            if status~=0, error('Failed to start recording'); end
        end
    else
        g.eyetracking = false;
        msg = 'No eyetracker detected. Continue anyway? (y/n)';
        DrawFormattedText(windowID, msg, sx, sy, 255);
        Screen('Flip', windowID);
        [s, keyCode] = KbWait(-1, 2); %#ok<*ASGLU>
        if any(strcmp(KbName(keyCode), 'n'))
            error('Execution terminated by user.');
        end
    end
end


%% Start experiment
if ~g.skipInitialPress
    if g.inScanner
        msg = 'Waiting for scanner...';
        sx = 50;
        sy = 50;
        Screen('DrawTexture', windowID, fixTexture, [], fixRect);
    else
        msg = 'Press any key to begin';
        sx = 'center';
        sy = 'center';
    end
    DrawFormattedText(windowID, msg, sx, sy, 255);
    Screen('Flip', windowID); % Display text
    sessionStart = waitTrigger(g.inScanner); % Wait for keypress or scanner trigger signal
else
    sessionStart = GetSecs; % Start time of the session
end

if g.eyetracking, Eyelink('Message', ['RUN_', sprintf('%03d', p.runNumber), '.SESSION_STARTED']); end
Screen('DrawTexture', windowID, fixTexture, [], fixRect);
Screen('Flip', windowID); % Display fixation screen
 
TrialOnsets = sessionStart + t.durPreFix + ((1:t.nTrialsPerRun) - 1) * t.durTrial; % Exact timing

flipmisscount = 0;
StimOnsetErrs = nan(t.nTrialsPerRun,1);
StimOffsetErrs = nan(t.nTrialsPerRun,1);
ActStimLength = nan(t.nTrialsPerRun,1);

%% Start trial

for trial_idx = 0:t.nTrialsPerRun
    if trial_idx > 0
        if g.eyetracking
            %Check that Eyetracker is connected and we're recording
            if ~Eyelink('IsConnected')
                error('Eyetracker disconnected.');
            elseif Eyelink('CheckRecording') == -1
                error('Eyetracker recording interrupted.');
            end
            
            Eyelink('command', ['record_status_message "Confidence, RUN: ', num2str(p.runNumber), ', TRIAL: ', num2str(trial_idx), '"']); %Doesn't get into the recording afaik, just shows an informative message on the host pc
        end
        
        %% Present stimulus cue
        % Present the first frame
        onsetCue = TrialOnsets(trial_idx) + t.onsetCue;
        Screen('DrawTexture', windowID, cueTexture, [], fixRect);
        Screen('DrawTexture', windowID, fixTexture, [], fixRect);
        tFirstFrame = Screen('Flip', windowID, onsetCue); % First frame

        % Get timings of other cue frames
        tCueFrames = tFirstFrame + tCueFramesRelative;

        for frame_idx = 2:nCueFrames % Loop over rest of frames
            handleQuit(k.escKeyCode);
            Screen('DrawTexture', windowID, cueTexture, [], fixRect);
            Screen('DrawTexture', windowID, fixTexture, [], fixRect);
            Screen('Flip', windowID, tCueFrames(frame_idx));
        end

        % Draw fixation cross in preparation of stimulus
        % Screen('Flip', windowID, offsetCue);

        %% Present stimulus
        Screen('DrawTexture', windowID, stimTextures(1)); % stimTextures(1) = Nan???
        Screen('DrawTexture', windowID, fixTexture, [], fixRect);
        FirstFrameTime = Screen('Flip', windowID, TrialOnsets(trial_idx)); % First frame
         
        if g.eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.STIMULUS_ON']); end

        TrialFrameTimes = FirstFrameTime + frametimes; % Get timings of other frames

        for frame_idx = 2:nStimFrames % Loop over rest of frames
            handleQuit(k.escKeyCode);
            Screen('DrawTexture', windowID, stimTextures(frame_idx))
            Screen('DrawTexture', windowID, fixTexture, [], fixRect);
            Screen('Flip', windowID, TrialFrameTimes(frame_idx));
        end

        %% Fixation
        % We will use this fixation window to prepare the match stimulus
        % (bar) for the response window, as well as the grating stimulus
        % for the next trial

        % Display fixation dot
        Screen('DrawTexture', windowID, fixTexture, [], fixRect);
        OffsetFrameTime = Screen('Flip', windowID, TrialFrameTimes(end) + 2 * 1 / d.framerate);
        if g.eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.STIMULUS_OFF']); end
        
        % Compute actual stimulus length
        StimOnsetErrs(trial_idx) = FirstFrameTime - TrialOnsets(trial_idx);
        StimOffsetErrs(trial_idx) = OffsetFrameTime - (TrialFrameTimes(end) + 2 * 1 / d.framerate);
        ActStimLength(trial_idx) = OffsetFrameTime - FirstFrameTime;

        Screen('Close', stimTextures); % Close stimulus texture to clear up RAM

        % Prepare confidence
        InitConfVal = list_ConfInitVals(trial_idx);
        trial_info(trial_idx).ConfInitVal = InitConfVal;
        
        ConfOri = list_ConfOris(trial_idx);
        trial_info(trial_idx).ConfOri = ConfOri;
        
        ConfDir = list_ConfDirs(trial_idx);
        trial_info(trial_idx).ConfDir = ConfDir;
        
        ConfOnset = TrialOnsets(trial_idx) + t.onsetConf;
        ConfOffset = ConfOnset + t.durConf;
        ConfDimOnset = ConfOffset + t.onsetConfDim;
        
        % Prepare match stimulus
        InitOri = list_MatchOris(trial_idx);
        trial_info(trial_idx).MatchInitOri = InitOri;

        MatchOnset = TrialOnsets(trial_idx) + t.onsetResp;
        MatchOffset = MatchOnset + t.durResp;
        MatchDimOnset = MatchOffset + t.onsetDim;

    end

    % Create stimulus for the next trial
    if trial_idx ~= t.nTrialsPerRun

        SineImg = makeSineGrating(stimOuterRad*2, stimOuterRad*2, 1, -pi/180 * list_SineOris(trial_idx+1), list_SinePhases(trial_idx+1), 0, 1, d.pixPerDeg);
        trial_info(trial_idx+1).StimImg = SineImg;
        trial_info(trial_idx+1).StimOri = list_SineOris(trial_idx + 1);
        trial_info(trial_idx+1).StimPhase = list_SinePhases(trial_idx + 1);
        stim = SineImg .* annMask;

        for frame_idx = 1 : nStimFrames
            handleQuit(k.escKeyCode); % Check for quit key
            ftime = frametimes(frame_idx);

            % Range [-1, 1] rather than [0, 1] is good because we want counterphasing. % contrast changing by frame? drifting?
            % Note that sine contrast is determined by Parameters.SineContrast.
            contrast = sin(2*pi*ftime*s.stimContrastModulation); 
            this_stim = stim * s.stimAmplitude * contrast + s.stimMeanBrightness;
            stimTextures(frame_idx) = Screen('MakeTexture', windowID, this_stim);
        end

    end

    %% Orientation response window (Match)
    if trial_idx >0

        Screen('DrawTexture', windowID, matchTexture, [], matchRect, InitOri);
        Screen('DrawTexture', windowID, fixTexture, [], fixRect);

        LastFlip = Screen('Flip', windowID, MatchOnset);
        if g.eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.MATCH_ON']); end
        NextFlip = LastFlip + 1/d.framerate; % Update every frame
        currTime = LastFlip;
        matchOri = InitOri;

        keyPress = false;
        keyPressKey = [];
        keyPressStart = [];
        FirstKeyPress = true;

        trial_info(trial_idx).MatchStart = nan;
        trial_info(trial_idx).MatchEnd = nan;

        while NextFlip < MatchOffset
            handleQuit(k.escKeyCode); % Check for quit key
            % Continue until end of response/match window

            while currTime < NextFlip - 0.5 * 1/d.framerate   
                % Listen for response throughout first half of the period between two flips % why just the first half?

                [keyIsDown, currTime, keyCode] = KbCheck(-3); % Check for button presses
                key = find(keyCode); % Identify pressed key
                if keyPress
                    if keyIsDown
                        if ismember(keyPressKey, key) % If the same key as right before (this key press) is still pressed
                            t = currTime - keyPressStart;
                            if t > 0  %Prevent weird things happening if t becomes negative through clock inaccuracies
                                dtAngle = 218 * t^(2.13);
                                switch keyPressKey
                                    case k.leftKeyCode
                                        matchOri = prevOri - dtAngle;
                                    case k.rightKeyCode
                                        matchOri = prevOri + dtAngle;
                                end
                            end
                        else % If the key that is down is different from before, end this key press
                            keyPress = false;
                            trial_info(trial_idx).MatchEnd = currTime - MatchOnset; % Record time (end of response), this can be overwritten several times when a new key press is initiated within the same trial/response window
                        end % if ismember(keyPressKey, key)
                    else
                        keyPress = false;
                        trial_info(trial_idx).MatchEnd = currTime - MatchOnset; % Record time (end of response), this can be overwritten several times when a new key press is initiated within the same trial/response window
                    end % if keyIsDown

                else % if not keyPress
                    if keyIsDown
                        if length(key)==1 % Only start keypress when there is only one key down
                            if ismember(key, [k.leftKeyCode, k.rightKeyCode])
                                keyPress = true;
                                keyPressKey = key;
                                keyPressStart = currTime;
                                prevOri = matchOri; % Save current orientation (before any rotation due to the key press that starts now) to later compute new orientation
                                if FirstKeyPress % If this is the first key press in this trial, record the time (start of response)
                                    FirstKeyPress = false;
                                    trial_info(trial_idx).MatchStart = currTime - MatchOnset;
                                end
                            end
                        end % if length(key)==1
                    end % if keyIsDown
                end % if keyPress

            end % while currTime < NextFlip - 0.5 * 1/d.framerate

            contrast = max(0, 1 - max(0,(NextFlip - MatchDimOnset))/(MatchOffset - MatchDimOnset));
            Screen('DrawTexture', windowID, matchTexture, [], matchRect, matchOri, [], contrast);
            Screen('DrawTexture', windowID, fixTexture, [], fixRect);
            LastFlip = Screen('Flip', windowID);
            if (LastFlip - NextFlip) >= 1/d.framerate, flipmisscount = flipmisscount + 1; end
            NextFlip = LastFlip + 1/d.framerate;

        end

        if g.eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.MATCH_OFF']); end
        trial_info(trial_idx).MatchRespOri = mod(matchOri,180); %Rsp ori is the modulus of the initial match ori + the rotation angle (which are both in degrees) and 180 (so 185 deg. becomes 5 deg.)

        if keyPress, trial_info(trial_idx).MatchEnd = inf; end %If the keyPress was still going on when the match interval ended, that means the sbj wasn't done, which we'll label using the number infinity (Inf)

    end % if trial_idx > 0

    %% Confidence response window
    if trial_idx > 0 && g.reportConfidence

        if ConfDir
            confAng = InitConfVal; % The position of the dot wrt the circle (as opposed to ConfOri which corresponds to the rotation of the scale/circle as a whole)
        else
            confAng = 360 - InitConfVal;
        end
        
        if strcmp(p.confidenceMap,'a')
            if ConfDir
                Screen('DrawTexture', windowID, confWdgTexture_1, [], confRect, ConfOri);
            else
                Screen('DrawTexture', windowID, confWdgTexture_0, [], confRect, ConfOri);
            end
        else
            if ConfDir
                Screen('DrawTexture', windowID, confWdgTexture_0, [], confRect, ConfOri);
            else
                Screen('DrawTexture', windowID, confWdgTexture_1, [], confRect, ConfOri);
            end
        end
        Screen('DrawTexture', windowID, confDotTexture, [], confRect, confAng + ConfOri);
        Screen('DrawTexture', windowID, fixTexture, [], fixRect);
        
        LastFlip = Screen('Flip', windowID, ConfOnset);
        if g.eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.CONF_ON']); end
        
        NextFlip = LastFlip + 1/d.framerate;
        currTime = LastFlip;

        keyPress = false;
        keyPressKey = [];
        keyPressStart = [];
        FirstKeyPress = true;

        trial_info(trial_idx).ConfStart = nan;
        trial_info(trial_idx).ConfEnd = nan;

        while NextFlip < ConfOffset % Continue until end of response/confidence window
            handleQuit(k.escKeyCode); % Check for quit key
            
            while currTime < NextFlip - 0.5 * 1/d.framerate % Listen for response throughout first half of the period between two flips

                [keyIsDown, currTime, keyCode] = KbCheck(-3); % Check for button presses
                key = find(keyCode); % Identify pressed key
                if keyPress
                    if keyIsDown
                        if ismember(keyPressKey, key) % If the same key as right before (this key press) is still pressed
                            t = currTime - keyPressStart;
                            if t > 0  %Prevent weird things happening if t becomes negative through clock inaccuracies
                                dtAngle = 218 * t^(2.13);
                                switch keyPressKey
                                    case k.leftKeyCode
                                        confAng = prevConfAng - dtAngle;
                                    case k.rightKeyCode
                                        confAng = prevConfAng + dtAngle;
                                end
                            end
                        else % If the key that is down is different from before, end this key press
                            keyPress = false;
                            trial_info(trial_idx).ConfEnd = currTime - ConfOnset; % Record time (end of response), this can be overwritten several times when a new key press is initiated within the same trial/response window
                        end % if ismember(keyPressKey, key)
                    else
                        keyPress = false;
                        trial_info(trial_idx).ConfEnd = currTime - ConfOnset; % Record time (end of response), this can be overwritten several times when a new key press is initiated within the same trial/response window
                    end % if keyIsDown

                else % if keyPress
                    if keyIsDown
                        if length(key)==1 % Only start keypress when there is only one key down
                            if ismember(key, [k.leftKeyCode, k.rightKeyCode])
                                keyPress = true;
                                keyPressKey = key;
                                keyPressStart = currTime;
                                prevConfAng = confAng; % Save current orientation (before any rotation due to the key press that starts now) to later compute new orientation
                                if FirstKeyPress % If this is the first key press in this trial, record the time (start of response)
                                    FirstKeyPress = false;
                                    trial_info(trial_idx).ConfStart = currTime - ConfOnset;
                                end
                            end
                        end % if length(key)==1
                    end % if keyIsDown
                end % if keyPress

            end % while currTime < NextFlip - 0.5 * 1/d.framerate

            contrast = 1 - min(1, max(0,NextFlip - ConfDimOnset)/(ConfOffset - ConfDimOnset));
            
            if strcmp(p.confidenceMap,'a')
                if ConfDir
                    Screen('DrawTexture', windowID, confWdgTexture_1, [], confRect, ConfOri, [], contrast);
                else
                    Screen('DrawTexture', windowID, confWdgTexture_0, [], confRect, ConfOri, [], contrast);
                end
            else
                if ConfDir
                    Screen('DrawTexture', windowID, confWdgTexture_0, [], confRect, ConfOri, [], contrast);
                else
                    Screen('DrawTexture', windowID, confWdgTexture_1, [], confRect, ConfOri, [], contrast);
                end
            end
            Screen('DrawTexture', windowID, confDotTexture, [], confRect, confAng + ConfOri, [], contrast);
            Screen('DrawTexture', windowID, fixTexture, [], fixRect);
            
            LastFlip = Screen('Flip', windowID);
            if (LastFlip - NextFlip) >= 1/d.framerate, flipmisscount = flipmisscount + 1; end
            NextFlip = LastFlip + 1/d.framerate;

        end
        
        if g.eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.CONF_OFF']); end
        
        Screen('DrawTexture', windowID, fixTexture, [], fixRect);
        Screen('Flip', windowID);

        if ConfDir
            trial_info(trial_idx).ConfRespVal = mod(confAng, 360);
        else
            trial_info(trial_idx).ConfRespVal = 360 - mod(confAng, 360);
        end
        
        if keyPress, trial_info(trial_idx).RespEnd = inf; end %If the keyPress was still going on when the match interval ended, that means the sbj wasn't done, which we'll label using the number infinity (Inf)

    end % if trial_idx > 0

end % trial_idx

%% Post-task fixation period

% Feedback on Performance
%Compute the difference between the stimulus and response as the acute
%angle between the two. This is done most simply by using exponential
%notation.

if g.computerName == "blab2"
    h = figure('Position',[273 90 773 599]);set(h,'Visible','off') % Open the figure
else
    h = figure('Position', get(p.ScrNum, 'ScreenSize'));set(h,'Visible','off') %Open the figure (full-screen)
end

%%%%% THIS RUN: %%%%%

% Behavioral errors
beherr = degangle([trial_info.StimOri;trial_info.MatchRespOri]');

hist_x_b = -22.5:9:22.5;
tick_x_b = -27:9:27;
beherrHist = hist(beherr, hist_x_b);

subplot(2,2,1);
bar(hist_x_b, beherrHist);
set(gca, 'XTick', tick_x_b, 'Box', 'Off');
axis([min(tick_x_b) max(tick_x_b) 0 max(beherrHist)+2]);
xlabel('Deviation (deg.)', 'FontSize', 14, 'FontWeight', 'b');
ylabel('Count', 'FontSize', 14, 'FontWeight', 'b');
% title(['Your score that round: ', num2str(Score)], 'FontSize', 18, 'FontWeight', 'b', 'Color', [0 0.5 0]);
if g.computerName == "blab2"
    title(['This run, MeanAbsErr = ' num2str(mean(abs(beherr)), '%.2f') ', SD = ' num2str(std(beherr), '%.3g'), ], 'FontSize', 14, 'FontWeight', 'b');
else
    title(['This run, MeanAbsErr = ' num2str(mean(abs(beherr)), '%.2f') ', SD = ' num2str(std(beherr), '%.3g'), ], 'FontSize', 20, 'FontWeight', 'b');
end

% Confidence
if g.reportConfidence
    conf = [trial_info.ConfRespVal]';
    hist_x_c = 30:60:330;
    tick_x_c = 0:60:360;
    confHist = hist(conf,hist_x_c);
    
    conf_bin_edge = quantile(conf,2);
    [~,conf_bins] = histc(conf,[0 conf_bin_edge 360]);
    behvar_conf = [circ_std_deg(beherr(conf_bins==1)) ; circ_std_deg(beherr(conf_bins==2)) ; circ_std_deg(beherr(conf_bins==3))];
    means_conf = [mean(conf(conf_bins==1)) ; mean(conf(conf_bins==2)) ; mean(conf(conf_bins==3))];
    confcorr = corr([means_conf,behvar_conf],'type','Spearman');
    
    subplot(2,2,3);
    bar(hist_x_c,confHist);
    set(gca, 'XTick', tick_x_c, 'Box', 'Off');
    axis([min(tick_x_c) max(tick_x_c) 0 max(confHist)+2]);
    xlabel('Confidence level', 'FontSize', 14, 'FontWeight', 'b');
    ylabel('Count', 'FontSize', 14, 'FontWeight', 'b');
    % title(['Your score that round: ', num2str(Score)], 'FontSize', 18, 'FontWeight', 'b', 'Color', [0 0.5 0]);
    if g.computerName == "blab2"
        title(['This run - Confidence, rho = ' num2str(confcorr(1,2), '%.2f')], 'FontSize', 14, 'FontWeight', 'b');
    else
        title(['This run - Confidence, rho = ' num2str(confcorr(1,2), '%.2f')], 'FontSize', 20, 'FontWeight', 'b');
    end
end

%%%%% RUNNING AVERAGE OF PREVIOUS RUNS: %%%%%

%Load the BEs & Confs from previous runs, if they exist. Append the data
%from the current run, and remove any runs that exceed the N back that we
%want to go with our running average.

BEs = [];
Confs = [];
tmpfilename = ['tmp', datestr(now,'ddmmyy'), p.SubjectID];
if exist(['tmp', filesep, tmpfilename, '.mat'], 'file')
    load(['tmp', filesep, tmpfilename], 'BEs','Confs');
end

BEs = [BEs, beherr];
if g.reportConfidence
    Confs = [Confs, conf];
else Confs = [Confs, nan(size(beherr))];
end
save(['tmp', filesep, tmpfilename], 'BEs','Confs');

while size(BEs,2) > 3
    BEs(:,1) = []; %We'll assume here that the sizes of these variables are locked together
end
while size(Confs,2) > 3
    Confs(:,1) = []; %We'll assume here that the sizes of these variables are locked together
end
nruns_be = size(BEs, 2);
nruns_conf = size(Confs, 2);

% Behavioral errors
BEs = reshape(BEs, numel(BEs), 1);
beherrHist = hist(BEs, hist_x_b);

subplot(2,2,2);
bar(hist_x_b, beherrHist);
set(gca, 'XTick', tick_x_b, 'Box', 'Off');
axis([min(tick_x_b) max(tick_x_b) 0 max(beherrHist)+2]);
xlabel('Deviation (deg.)', 'FontSize', 14, 'FontWeight', 'b');
ylabel('Count', 'FontSize', 14, 'FontWeight', 'b');
if g.computerName == "blab2"
    title(['Last ', num2str(nruns_be), ' runs, MeanAbsErr = ' num2str(mean(abs(BEs)), '%.2f') ', SD = ', num2str(std(BEs), '%.3g')], 'FontSize', 14, 'FontWeight', 'b');
else
    title(['Last ', num2str(nruns_be), ' runs, MeanAbsErr = ' num2str(mean(abs(BEs)), '%.2f') ', SD = ', num2str(std(BEs), '%.3g')], 'FontSize', 20, 'FontWeight', 'b');
end

% Confidence
if g.reportConfidence
    Confs = reshape(Confs, numel(Confs), 1);
    confHist = hist(Confs, hist_x_c);
    
    conf_bin_edge = quantile(Confs,2);
    [~,conf_bins] = histc(Confs,[0 conf_bin_edge 360]);
    behvar_conf = [circ_std_deg(BEs(conf_bins==1)) ; circ_std_deg(BEs(conf_bins==2)) ; circ_std_deg(BEs(conf_bins==3))];
    means_conf = [mean(Confs(conf_bins==1)) ; mean(Confs(conf_bins==2)) ; mean(Confs(conf_bins==3))];
    confcorr = corr([means_conf , real(behvar_conf)],'type','Spearman');
    
    subplot(2,2,4);
    bar(hist_x_c, confHist);
    set(gca, 'XTick', tick_x_c, 'Box', 'Off');
    axis([min(tick_x_c) max(tick_x_c) 0 max(confHist)+2]);
    xlabel('Confidence', 'FontSize', 14, 'FontWeight', 'b');
    ylabel('Count', 'FontSize', 14, 'FontWeight', 'b');
    if g.computerName == "blab2"
        title(['Last ', num2str(nruns_conf), ' runs - Confidence, rho = ' num2str(confcorr(1,2), '%.2f')], 'FontSize', 14, 'FontWeight', 'b');
    else
        title(['Last ', num2str(nruns_conf), ' runs - Confidence, rho = ' num2str(confcorr(1,2), '%.2f')], 'FontSize', 20, 'FontWeight', 'b');
    end
end

% Now it's time to wrap things up and save our data
Screen('Close');    %This closes all textures (should be done before CloseAll to prevent PTB whining)

% Calculate
StimOnsetMisses = sum(StimOnsetErrs(:) > 1/d.framerate); %It's only a miss when Flip picked the wrong frame, not when the next frame happened to be far away.
StimOffsetMisses = sum(StimOffsetErrs(:) > 1/d.framerate);
AvgStimLength = mean(ActStimLength(:))*1000; %Converted to ms
StimLengthErr = mean(abs(ActStimLength(:)-t.durStim))*1000; %Wrsp to requested stimulus length

fprintf(['\nBy my own estimate, Screen(''Flip'') missed the requested screen retrace ', num2str(flipmisscount), ' times during the ' , ...
    '\nresponse windows. Stimulus on- and offsets were missed a total of ', num2str(StimOnsetMisses), ' and ', num2str(StimOffsetMisses), ' times, respectively.', ...
    '\nOn average, the time actually spent on screen by the stimulus was ', num2str(AvgStimLength, '%2.2f'), ' ms. The average error was ', num2str(StimLengthErr, '%3.2f'), ' ms.\n\n']);

save(fullfile(p.savepath, p.filename)); %save *everything*


LastTrialEnd = TrialOnsets(end) + (t.durTrial + t.durITI);
while currTime < LastTrialEnd + t.durPostFix
    WaitSecs(0.001);
    currTime = GetSecs;
end

if g.eyetracking
    Eyelink('Message', ['RUN_', sprintf('%03d', p.runNumber), '.SESSION_ENDED']);
    Eyelink('StopRecording');
    Eyelink('CloseFile');
    Eyelink('Command', 'clear_screen 0');
end

if ~isempty(p.CalibFile)
    Screen('LoadCLUT', p.ScrNum, d.HardwareCLUT);
end

Screen('CloseAll');
ShowCursor;
ListenChar(0);
    
if ~isempty(h)
    set(h,'PaperPosition',[0 0 20 12.5]);
    saveas(h, fullfile(p.savepath, [p.filename, '_feedback.png'])); %Save the feedback figure so that we can easily look back at the participant's performance later
    figure(h); %Put feedback window on screen
end

if g.eyetracking            
    fprintf('\nRetrieving eyetracker data file from host pg...');
    s = Eyelink('ReceiveFile', p.eyetrackerfile, [p.savepath, p.filename, '.edf']);
    if s < 0
        fprintf(['\nWARNING: Transfer of file ', p.eyetrackerfile, ' from host pc to ', p.savepath, p.filename, '.edf failed!', ...
            '\nPlease make sure you have a secure copy of this file before continuing with the experiment.\n\n']);
    else
        fprintf('done.\n\n');
    end
%     fprintf(['\n\nATTENTION: Do not forget to transfer the eyetracker data file from the host pc!!', ...
%         '\nSuggested command: Eyelink(''ReceiveFile'', ''', Parameters.eyetrackerfile, ''', ''', Parameters.savepath, 'd', datestr(now,'ddmmyy'), subj_id, '.edf'')\n\n']);
end

if ~isempty(h)
    uiwait(h); %Wait for operator to close feedback figure before finishing (everything's already saved at this point so no risk involved).
end

end
