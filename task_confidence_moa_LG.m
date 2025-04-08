function task_confidence_moa_LG(p,windowPtr,windowRect)

% This function runs the confidence task (method-of-adjustment design with
% circular confidence scale) as implemented for testing 2017/08/04 - LG

%% Generate fixation bull's eye + stimulus cue
fixRadPixMagn = 2 * p.FixRadPix; % Increase radius by factor 2 to magnify stimulus by 4 for anti-aliasing purposes

fixRect = CenterRect([0 0 2*p.FixRadPix 2*p.FixRadPix], windowRect);
fixImg = MakeFixation(0,255,p.BackGrColor, (1/3) * fixRadPixMagn, (2/3) * fixRadPixMagn,fixRadPixMagn);
fixImg(:,:,2) = (fixImg(:,:,1)~=127) * 255; % Make everything that is background color transparent

fixTexture = Screen('MakeTexture', windowPtr, fixImg);

% Make stimulus cue (white dot)
cueImg = MakeFixation(0, 0, p.BackGrColor, (1/3) * fixRadPixMagn, (2/3) * fixRadPixMagn, fixRadPixMagn);
cueImg(:,:,2) = (cueImg(:,:,1)~=127) * 255; % Make everything that is background color transparent

cueTexture = Screen('MakeTexture', windowPtr, cueImg);

%% Prepare stimulus + mask

% Define (variable) properties of stimuli
trial_info = struct;
trial_info(p.nTrials).StimOri = [];
trial_info(p.nTrials).StimPhase = [];
trial_info(p.nTrials).StimImg = [];

list_SinePhases = rand(p.nTrials,1) * 2 * pi; % Random phase

% Pick orientations: The full range of orientations (1:180) is split
% into [Ntrials] equal-width bins. From each bin, we randomly pick one
% orientation, so that we end up with a list of 20 orientations. The
% order of the items in this list is then randomized.
% If the 180/Ntrials does not give an integer result, some bins will
% be one element larger than others. Which bins will be larger and
% which will be smaller, is decided randomly and independently in each
% run. [LG, 16/05/2017]

binwidth = floor(180/p.nTrials); % Calculate minimum bin size
binwidth = repmat(binwidth, p.nTrials, 1); % Create binwidth vector
n_large_bins = mod(180, p.nTrials); % Calculate how many "big" bins we need (with one extra element)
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

nStimFrames = p.StimDur * p.FrameRate/2; % Number of frames per stimulus presentation (update every other frame)
stimTextures = nan(nStimFrames,1);
frametimes = linspace(0, p.StimDur, nStimFrames+1);
frametimes = frametimes(1:end-1);

% Create the linear mask
annMask = makeLinearMaskCircleAnn(p.SineOuterRadPix * 2,p.SineOuterRadPix * 2, p.SineInnerRadPix, p.SineConDecRangePix, p.SineOuterRadPix);

%% Prepare confidence marker

trial_info(p.nTrials).ConfInitVal = [];

list_ConfInitVals = 360 * rand(p.nTrials); % what purpose does this serve? 

list_ConfDirs = round(rand(p.nTrials,1));

list_ConfOris = 360 * rand(p.nTrials);

confRect = CenterRect([0 0 p.ConfRadPix*2 p.ConfRadPix*2], windowRect);

confWdgImg = makeCircWedge(2 * p.ConfRadPix, 2 * p.ConfWminPix, 2 * p.ConfWmaxPix, p.ConfWdgLum, p.BackGrColor, p.ConfSym);
confWdgTexture_0 = Screen('MakeTexture', windowPtr, confWdgImg);
confWdgTexture_1 = Screen('MakeTexture', windowPtr, flipud(confWdgImg));

confDotImg = makeDecDot(2 * p.ConfRadPix, 2 * p.ConfRadPix - 2 * p.ConfWmaxPix/2, 2 * p.ConfDotRadPix, p.ConfDotLum, p.BackGrColor);
confDotImg(:,:,2) = (confDotImg(:,:,1)~=127) * 255; % Make everything that is background color transparent
confDotTexture = Screen('MakeTexture', windowPtr, confDotImg);

trial_info(p.nTrials).ConfInitVal = [];
trial_info(p.nTrials).ConfOri = [];
trial_info(p.nTrials).ConfDir = [];
trial_info(p.nTrials).ConfStart = [];
trial_info(p.nTrials).ConfEnd = [];
trial_info(p.nTrials).ConfRespVal = [];

%% Prepare match stimulus

lineImg = makeLine(p.LineLengthPix * 2, p.LineLengthPix * 2, 2 * p.LineWidthPix, 2 * round(sqrt((p.FixRadPix * 2)^2+(p.FixRadPix * 2)^2) / 2)); %At this point the LineImg is still an inverse, i.e. member pixels are 1
lineImg = cat(3, ones(size(lineImg))*p.BackGrColor*(1-p.MatchCon), lineImg*255); %Alpha layer with member pixels opaque, revealing a uniform luminance layer with brightness defined by MatchContrast

matchRect = CenterRect([0 0 p.LineLengthPix p.LineLengthPix], windowRect);
matchTexture = Screen('MakeTexture', windowPtr, lineImg);

trial_info(p.nTrials).MatchInitOri = [];
list_MatchOris = rand(p.nTrials,1) * 180; % Draw nTrials random initial orientations for the match stimulus (bar)

trial_info(p.nTrials).MatchStart = [];
trial_info(p.nTrials).MatchEnd = [];
trial_info(p.nTrials).MatchRespOri = [];

%% Prepare for eyetracking

if strcmp(p.Situation,'Prisma')
    sx = 50;
    sy = 50;
    
    if p.Eyetracking;
        %Check that Eyetracker is connected and we're recording
        if ~Eyelink('IsConnected')
            error('Eyetracker disconnected.');
        else
            p.eyetrackerfile = ['CN', p.SubjectID, sprintf('%03d', p.runNr)]; %This file has a different name from the beh data files because Eyelink does not allow more than 9 characters
            el = EyelinkInitDefaults(windowPtr);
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
            DrawFormattedText(windowPtr, msg, sx, sy, 255);
            Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
            Screen('Flip', windowPtr);
            
            %Generate a target image to send to the Eyelink host pc for
            %fixation overlay. This has to be done before we start recording
            %because image transfer during recording is not supported
            SineImg = makeSineGrating(p.SineOuterRadPix * 2, p.SineOuterRadPix * 2, 1, -pi/180 * list_SineOris(1),...
                list_SinePhases(1), 0, 1, p.ScrPixPerDeg);
            stim = SineImg .* annMask;
            et_stim = stim*p.SineMean*0.5 + p.SineMean;
            oswptr = Screen('OpenOffscreenWindow', p.ScrNum, p.BackGrColor, windowRect);
            et_stim_tex = Screen('MakeTexture', windowPtr, et_stim);
            Screen('DrawTexture', oswptr, et_stim_tex)
            Screen('DrawTexture', oswptr, fixTexture, [], fixRect);
            etimg = Screen('GetImage', oswptr);
            Screen('Close', [et_stim_tex, oswptr]);
            imwrite(etimg, 'etimg.bmp', 'bmp');
            status = Eyelink('ImageTransfer', './etimg.bmp', [], [], [], [], [], [], 16); %For some reason this only works if we put the ./
            if status ~= 0, fprintf('\nWARNING: Failed to transfer target image to Eyelink display PC.\n'); end %This is not serious enough to crash the programme
            
            %Start recording
            Eyelink('command', 'sample_rate = 1000');
            status = Eyelink('OpenFile', p.eyetrackerfile);
            if status~=0, error(['Failed to open Eyelink EDF file ', p.eyetrackerfile, '.edf']); end
            Eyelink('Message', ['SUBJECT: ', p.SubjectID]);
            Eyelink('Message', ['RUN: ', sprintf('%03d', p.runNr)]);
            Eyelink('Message', ['SYSTEM DATE & TIME: ', datestr(now, 'dd-mm-yyyy HH:MM:SS')]);
            status = Eyelink('StartRecording', 1, 1, 1, 1);
            if status~=0, error('Failed to start recording'); end
        end
    else
        p.Eyetracking = false;
        msg = 'No eyetracker detected. Continue anyway? (y/n)';
        DrawFormattedText(windowPtr, msg, sx, sy, 255);
        Screen('Flip', windowPtr);
        [s, keyCode] = KbWait(-1, 2); %#ok<*ASGLU>
        if any(strcmp(KbName(keyCode), 'n'))
            error('Execution terminated by user.');
        end
    end
end


%% Start experiment

switch p.Situation
    case 'Prisma'
        msg = 'Waiting for scanner...';
        sx = 50;
        sy = 50;
        Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
    otherwise
        msg = 'Press any key to begin';
        sx = 'center';
        sy = 'center';
end

DrawFormattedText(windowPtr, msg, sx, sy, 255);
Screen('Flip', windowPtr); % Display text

SessStart = waitTrigger(p.Situation); % Wait for keypress or scanner trigger signal
if p.Eyetracking, Eyelink('Message', ['RUN_', sprintf('%03d', p.runNr), '.SESSION_STARTED']); end

Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
Screen('Flip', windowPtr); % Display fixation screen

TrialOnsets = SessStart + p.PreFixDur + ((1:p.nTrials) - 1) * p.TrialDur; % Exact timing

flipmisscount = 0;
StimOnsetErrs = nan(p.nTrials,1);
StimOffsetErrs = nan(p.nTrials,1);
ActStimLength = nan(p.nTrials,1);

%% Start trial

for trial_idx  = 0:p.nTrials

    if trial_idx > 0

        if p.Eyetracking
            %Check that Eyetracker is connected and we're recording
            if ~Eyelink('IsConnected')
                error('Eyetracker disconnected.');
            elseif Eyelink('CheckRecording') == -1
                error('Eyetracker recording interrupted.');
            end
            
            Eyelink('command', ['record_status_message "Confidence, RUN: ', num2str(p.runNr), ', TRIAL: ', num2str(trial_idx), '"']); %Doesn't get into the recording afaik, just shows an informative message on the host pc
        end
        
        %% Present stimulus cue
        CueOnset = TrialOnsets(trial_idx) + p.StimCueOnset;
        CueOffset = CueOnset + p.StimCueDur;

        Screen('DrawTexture', windowPtr, cueTexture, [], fixRect);
        Screen('Flip', windowPtr, CueOnset);
        Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
        Screen('Flip', windowPtr, CueOffset);

        %% Present stimulus
        Screen('DrawTexture', windowPtr, stimTextures(1)); % stimTextures(1) = Nan???
        Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
        FirstFrameTime = Screen('Flip', windowPtr, TrialOnsets(trial_idx)); % First frame
        
        if p.Eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.STIMULUS_ON']); end

        TrialFrameTimes = FirstFrameTime + frametimes; % Get timings of other frames

        for frame_idx = 2:nStimFrames % Loop over rest of frames
            Screen('DrawTexture', windowPtr, stimTextures(frame_idx))
            Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
            Screen('Flip', windowPtr, TrialFrameTimes(frame_idx));
                
        end

        %% Fixation
        % We will use this fixation window to prepare the match stimulus
        % (bar) for the response window, as well as the grating stimulus
        % for the next trial

        % Display fixation dot
        Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
        OffsetFrameTime = Screen('Flip', windowPtr, TrialFrameTimes(end) + 2 * 1 / p.FrameRate);
        if p.Eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.STIMULUS_OFF']); end
        
        % Compute actual stimulus length
        StimOnsetErrs(trial_idx) = FirstFrameTime - TrialOnsets(trial_idx);
        StimOffsetErrs(trial_idx) = OffsetFrameTime - (TrialFrameTimes(end) + 2 * 1 / p.FrameRate);
        ActStimLength(trial_idx) = OffsetFrameTime - FirstFrameTime;

        Screen('Close', stimTextures); % Close stimulus texture to clear up RAM

        % Prepare confidence
        InitConfVal = list_ConfInitVals(trial_idx);
        trial_info(trial_idx).ConfInitVal = InitConfVal;
        
        ConfOri = list_ConfOris(trial_idx);
        trial_info(trial_idx).ConfOri = ConfOri;
        
        ConfDir = list_ConfDirs(trial_idx);
        trial_info(trial_idx).ConfDir = ConfDir;
        
        ConfOnset = TrialOnsets(trial_idx) + p.ConfOnset;
        ConfOffset = ConfOnset + p.ConfDur;
        ConfDimOnset = ConfOffset + p.ConfDimOnset;
        
        % Prepare match stimulus
        InitOri = list_MatchOris(trial_idx);
        trial_info(trial_idx).MatchInitOri = InitOri;

        MatchOnset = TrialOnsets(trial_idx) + p.MatchOnset;
        MatchOffset = MatchOnset + p.MatchDur;
        MatchDimOnset = MatchOffset + p.MatchDimOnset;

    end

    % Create stimulus for the next trial
    if trial_idx ~= p.nTrials

        SineImg = makeSineGrating(p.SineOuterRadPix * 2, p.SineOuterRadPix * 2, 1, -pi/180 * list_SineOris(trial_idx+1), list_SinePhases(trial_idx+1), 0, 1, p.ScrPixPerDeg);
        trial_info(trial_idx+1).StimImg = SineImg;
        trial_info(trial_idx+1).StimOri = list_SineOris(trial_idx + 1);
        trial_info(trial_idx+1).StimPhase = list_SinePhases(trial_idx + 1);
        stim = SineImg .* annMask;

        for frame_idx = 1:nStimFrames
            ftime = frametimes(frame_idx);
            contrast = sin(2*pi*ftime*p.SineConModTempFreq); %Range [-1, 1] rather than [0, 1] is good because we want counterphasing. % contrast changing by frame? drifting?
            this_stim = stim * p.SineAmp * contrast + p.SineMean; %Note that sine contrast is determined by Parameters.SineContrast.
            stimTextures(frame_idx) = Screen('MakeTexture', windowPtr, this_stim);
        end

    end

    %% Orientation response window (Match)
    if trial_idx >0

        Screen('DrawTexture', windowPtr, matchTexture, [], matchRect, InitOri);
        Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);

        LastFlip = Screen('Flip', windowPtr, MatchOnset);
        if p.Eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.MATCH_ON']); end
        NextFlip = LastFlip + 1/p.FrameRate; % Update every frame
        currTime = LastFlip;
        matchOri = InitOri;

        keyPress = false;
        keyPressKey = [];
        keyPressStart = [];
        FirstKeyPress = true;

        trial_info(trial_idx).MatchStart = nan;
        trial_info(trial_idx).MatchEnd = nan;

        while NextFlip < MatchOffset  
            % Continue until end of response/match window

            while currTime < NextFlip - 0.5 * 1/p.FrameRate   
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
                                    case p.LeftKeyCode
                                        matchOri = prevOri - dtAngle;
                                    case p.RightKeyCode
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
                            if ismember(key, [p.LeftKeyCode, p.RightKeyCode])
                                keyPress = true;
                                keyPressKey = key;
                                keyPressStart = currTime;
                                prevOri = matchOri; % Save current orientation (before any rotation due to the key press that starts now) to later compute new orientation
                                if FirstKeyPress % If this is the first key press in this trial, record the time (start of response)
                                    FirstKeyPress = false;
                                    trial_info(trial_idx).MatchStart = currTime - MatchOnset;
                                end
                            elseif key == p.EscCode, error('Experiment aborted by user.'); %Exit on Esc press
                            end
                        end % if length(key)==1
                    end % if keyIsDown
                end % if keyPress

            end % while currTime < NextFlip - 0.5 * 1/p.FrameRate

            contrast = max(0, 1 - max(0,(NextFlip - MatchDimOnset))/(MatchOffset - MatchDimOnset));
            Screen('DrawTexture', windowPtr, matchTexture, [], matchRect, matchOri, [], contrast);
            Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
            LastFlip = Screen('Flip', windowPtr);
            if (LastFlip - NextFlip) >= 1/p.FrameRate, flipmisscount = flipmisscount + 1; end
            NextFlip = LastFlip + 1/p.FrameRate;

        end

        if p.Eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.MATCH_OFF']); end
        trial_info(trial_idx).MatchRespOri = mod(matchOri,180); %Rsp ori is the modulus of the initial match ori + the rotation angle (which are both in degrees) and 180 (so 185 deg. becomes 5 deg.)

        if keyPress, trial_info(trial_idx).MatchEnd = inf; end %If the keyPress was still going on when the match interval ended, that means the sbj wasn't done, which we'll label using the number infinity (Inf)

    end % if trial_idx > 0

    %% Confidence response window
    if trial_idx >0 && strcmp(p.rate_conf,'y')

        if ConfDir
            confAng = InitConfVal; % The position of the dot wrt the circle (as opposed to ConfOri which corresponds to the rotation of the scale/circle as a whole)
        else
            confAng = 360 - InitConfVal;
        end
        
        if strcmp(p.conf_map,'a')
            if ConfDir
                Screen('DrawTexture', windowPtr, confWdgTexture_1, [], confRect, ConfOri);
            else
                Screen('DrawTexture', windowPtr, confWdgTexture_0, [], confRect, ConfOri);
            end
        else
            if ConfDir
                Screen('DrawTexture', windowPtr, confWdgTexture_0, [], confRect, ConfOri);
            else
                Screen('DrawTexture', windowPtr, confWdgTexture_1, [], confRect, ConfOri);
            end
        end
        Screen('DrawTexture', windowPtr, confDotTexture, [], confRect, confAng + ConfOri);
        Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
        
        LastFlip = Screen('Flip', windowPtr, ConfOnset);
        if p.Eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.CONF_ON']); end
        
        NextFlip = LastFlip + 1/p.FrameRate;
        currTime = LastFlip;

        keyPress = false;
        keyPressKey = [];
        keyPressStart = [];
        FirstKeyPress = true;

        trial_info(trial_idx).ConfStart = nan;
        trial_info(trial_idx).ConfEnd = nan;

        while NextFlip < ConfOffset % Continue until end of response/confidence window
            
            while currTime < NextFlip - 0.5 * 1/p.FrameRate % Listen for response throughout first half of the period between two flips

                [keyIsDown, currTime, keyCode] = KbCheck(-3); % Check for button presses
                key = find(keyCode); % Identify pressed key
                if keyPress
                    if keyIsDown
                        if ismember(keyPressKey, key) % If the same key as right before (this key press) is still pressed
                            t = currTime - keyPressStart;
                            if t > 0  %Prevent weird things happening if t becomes negative through clock inaccuracies
                                dtAngle = 218 * t^(2.13);
                                switch keyPressKey
                                    case p.LeftKeyCode
                                        confAng = prevConfAng - dtAngle;
                                    case p.RightKeyCode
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
                            if ismember(key, [p.LeftKeyCode, p.RightKeyCode])
                                keyPress = true;
                                keyPressKey = key;
                                keyPressStart = currTime;
                                prevConfAng = confAng; % Save current orientation (before any rotation due to the key press that starts now) to later compute new orientation
                                if FirstKeyPress % If this is the first key press in this trial, record the time (start of response)
                                    FirstKeyPress = false;
                                    trial_info(trial_idx).ConfStart = currTime - ConfOnset;
                                end
                            elseif key == p.EscCode, error('Experiment aborted by user.'); %Exit on Esc press
                            end
                        end % if length(key)==1
                    end % if keyIsDown
                end % if keyPress

            end % while currTime < NextFlip - 0.5 * 1/p.FrameRate

            contrast = 1 - min(1, max(0,NextFlip - ConfDimOnset)/(ConfOffset - ConfDimOnset));
            
            if strcmp(p.conf_map,'a')
                if ConfDir
                    Screen('DrawTexture', windowPtr, confWdgTexture_1, [], confRect, ConfOri, [], contrast);
                else
                    Screen('DrawTexture', windowPtr, confWdgTexture_0, [], confRect, ConfOri, [], contrast);
                end
            else
                if ConfDir
                    Screen('DrawTexture', windowPtr, confWdgTexture_0, [], confRect, ConfOri, [], contrast);
                else
                    Screen('DrawTexture', windowPtr, confWdgTexture_1, [], confRect, ConfOri, [], contrast);
                end
            end
            Screen('DrawTexture', windowPtr, confDotTexture, [], confRect, confAng + ConfOri, [], contrast);
            Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
            
            LastFlip = Screen('Flip', windowPtr);
            if (LastFlip - NextFlip) >= 1/p.FrameRate, flipmisscount = flipmisscount + 1; end
            NextFlip = LastFlip + 1/p.FrameRate;

        end
        
        if p.Eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.CONF_OFF']); end
        
        Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
        Screen('Flip', windowPtr);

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

if strcmp(p.Situation,'Blab2')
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
if strcmp(p.Situation,'Blab2')
    title(['This run, MeanAbsErr = ' num2str(mean(abs(beherr)), '%.2f') ', SD = ' num2str(std(beherr), '%.3g'), ], 'FontSize', 14, 'FontWeight', 'b');
else
    title(['This run, MeanAbsErr = ' num2str(mean(abs(beherr)), '%.2f') ', SD = ' num2str(std(beherr), '%.3g'), ], 'FontSize', 20, 'FontWeight', 'b');
end

% Confidence
if strcmp(p.rate_conf,'y')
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
    if strcmp(p.Situation,'Blab2')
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
if strcmp(p.rate_conf,'y')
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
if strcmp(p.Situation,'Blab2')
    title(['Last ', num2str(nruns_be), ' runs, MeanAbsErr = ' num2str(mean(abs(BEs)), '%.2f') ', SD = ', num2str(std(BEs), '%.3g')], 'FontSize', 14, 'FontWeight', 'b');
else
    title(['Last ', num2str(nruns_be), ' runs, MeanAbsErr = ' num2str(mean(abs(BEs)), '%.2f') ', SD = ', num2str(std(BEs), '%.3g')], 'FontSize', 20, 'FontWeight', 'b');
end

% Confidence
if strcmp(p.rate_conf,'y')
    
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
    if strcmp(p.Situation,'Blab2')
        title(['Last ', num2str(nruns_conf), ' runs - Confidence, rho = ' num2str(confcorr(1,2), '%.2f')], 'FontSize', 14, 'FontWeight', 'b');
    else
        title(['Last ', num2str(nruns_conf), ' runs - Confidence, rho = ' num2str(confcorr(1,2), '%.2f')], 'FontSize', 20, 'FontWeight', 'b');
    end
end

% Now it's time to wrap things up and save our data
Screen('Close');    %This closes all textures (should be done before CloseAll to prevent PTB whining)

% Calculate
StimOnsetMisses = sum(StimOnsetErrs(:) > 1/p.FrameRate); %It's only a miss when Flip picked the wrong frame, not when the next frame happened to be far away.
StimOffsetMisses = sum(StimOffsetErrs(:) > 1/p.FrameRate);
AvgStimLength = mean(ActStimLength(:))*1000; %Converted to ms
StimLengthErr = mean(abs(ActStimLength(:)-p.StimDur))*1000; %Wrsp to requested stimulus length

fprintf(['\nBy my own estimate, Screen(''Flip'') missed the requested screen retrace ', num2str(flipmisscount), ' times during the ' , ...
    '\nresponse windows. Stimulus on- and offsets were missed a total of ', num2str(StimOnsetMisses), ' and ', num2str(StimOffsetMisses), ' times, respectively.', ...
    '\nOn average, the time actually spent on screen by the stimulus was ', num2str(AvgStimLength, '%2.2f'), ' ms. The average error was ', num2str(StimLengthErr, '%3.2f'), ' ms.\n\n']);

save(fullfile(p.savepath, p.filename)); %save *everything*


LastTrialEnd = TrialOnsets(end) + (p.TrialDur + p.ITIDur);
while currTime < LastTrialEnd + p.PostFixDur
    WaitSecs(0.001);
    currTime = GetSecs;
end

if p.Eyetracking
    Eyelink('Message', ['RUN_', sprintf('%03d', p.runNr), '.SESSION_ENDED']);
    Eyelink('StopRecording');
    Eyelink('CloseFile');
    Eyelink('Command', 'clear_screen 0');
end

if ~isempty(p.CalibFile)
    Screen('LoadCLUT', p.ScrNum, p.HardwareCLUT);
end

Screen('CloseAll');
ShowCursor;
ListenChar(0);
    
if ~isempty(h)
    set(h,'PaperPosition',[0 0 20 12.5]);
    saveas(h, fullfile(p.savepath, [p.filename, '_feedback.png'])); %Save the feedback figure so that we can easily look back at the participant's performance later
    figure(h); %Put feedback window on screen
end

if p.Eyetracking            
    fprintf('\nRetrieving eyetracker data file from host pc...');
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
