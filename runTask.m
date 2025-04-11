function runTask(windowID, p, configs)
% This function runs the confidence task (method-of-adjustment design with
% circular confidence scale) as implemented for testing 2017/08/04 - LG

%% Set up parameters
[g, d, t, s, k] = configs{:}; % Unpack parameters

% Convert everything that we need to pixels explicitly
% Makes sure all pixel values are EVEN (so they can be perfectly symmetrical on the screen)
degValues = num2cell(deg2pix([s.fixRad, s.stimOuterRad, s.stimInnerRad, s.t.stimContrastDecreaseRange, s.respLineRadius, s.respLineWidth, s.confRad, s.confMinWidth, s.confMaxWidth, s.confDotRad], d.pixPerDeg));

[fixRad, stimOuterRad, stimInnerRad, stimContrastDecreaseRange, respLineRadius, respLineWidth, confRad, confMinWidth, confMaxWidth, confDotRad] = deal(degValues{:});
% sinSpatialFrequency = 1 / (d.pixPerDeg / s.stimSpatialFrequency);  % Ignore because not used?

% Get the window rectangle dimensions
windowRect = Screen('Rect', windowID);

% Initialise the number of missed screen flips
flipmisscount = 0;


%% Generate stimulus images to use
% Fixation cross stimulus
% (Make everything that's background colour transparent)
m = 2;  % Scale image resolution for anti-aliasing purposes
fixCoords = CenterRect([0 0 2*fixRad 2*fixRad], windowRect);
fixImage = MakeFixation(0, 255, d.bgColor, m*(1/3)*fixRad, m*(2/3)*fixRad, m*fixRad);
fixImage(:,:,2) = (fixImage(:,:,1) ~= d.bgColor) * 255;
fixTexture = Screen('MakeTexture', windowID, fixImage);

% Gabor stimulus
% Also generate the relative times of each frame of the stimulus display (used when generating textures)
% Note that stimFrametimes includes the predicted offset time (which should not be rendered)
annMask = makeLinearMaskCircleAnn(2*stimOuterRad, 2*stimOuterRad, stimInnerRad, stimContrastDecreaseRange, stimOuterRad);
[relStimFrametimes, nStimFrames] = getRelativeFrames(t.durStim, d.framerate);
absStimFrametimes = nan(1, nStimFrames); 

% Confidence wedge stimulus
confRect = CenterRect([0 0 2*confRad 2*confRad], windowRect);
confWedgeImage = makeCircWedge(confRad, confMinWidth, confMaxWidth, s.confLum, d.bgColor, s.confSymmetry);
confWedgeTexture0 = Screen('MakeTexture', windowID, confWedgeImage);
confWedgeTexture1 = Screen('MakeTexture', windowID, flipud(confWedgeImage));

% Confidence dot stimulus
% (Make everything that's background colour transparent)
confDotImg = makeDecDot(2*confRad, 2*confRad - confMaxWidth, 2*confDotRad, s.confDotLum, d.bgColor);
confDotImg(:, :, 2) = (confDotImg(:, :, 1) ~= d.bgColor) * 255;
confDotTexture = Screen('MakeTexture', windowID, confDotImg);

% Response line stimulus
% Why is this 2* length???
% At this point the LineImg is still an inverse, i.e. member pixels are 1
respRect = CenterRect([0 0 respLineRadius respLineWidth], windowRect);
respImg = makeResponseLine(2*respLineRadius, 2*respLineRadius, 2*respLineWidth, 2*round(sqrt((fixRad*2)^2+(fixRad*2)^2) / 2)); 
%Alpha layer with member pixels opaque, revealing a uniform luminance layer with brightness defined by response contrast parameter
respImg = cat(3, ones(size(respImg))*d.bgColor*(1-s.respContrast), respImg*255);
respTexture = Screen('MakeTexture', windowID, respImg);


% Test the line
% Generate line stimulus
Screen('DrawTexture', windowID, respTexture, [], respRect, 0);
Screen('Flip', windowID);  % Flip the screen to show the texture
return


%% Define trialInfo table which will be used to store data
tInfo = table();

% Stimulus variables
tInfo.stimOrientation = calcStimAngles(t.nTrials);  % Gabor orientations (0-180 degrees)
tInfo.stimPhase = 2*pi * rand(t.nTrials, 1);  % Gabor phases

% Response variables
tInfo.initialResponseVal = 180 * rand(t.nTrials,1);  % initial orientation of the response line

% Confidence variables
tInfo.confOrientation = 360 * rand(t.nTrials, 1);  % starting orientation of the confidence wedge
tInfo.confDirection = round(rand(t.nTrials, 1));  % 0 = clockwise, 1 = counterclockwise
tInfo.initialConfVal = 360 * rand(t.nTrials, 1);  % starting confidence value

% Assigned later
tInfo.stimImage = repmat({[]}, t.nTrials, 1);  % stimulus images, (must be indexed with {})
tInfo.tLastResponse = NaN(t.nTrials, 1);  % last keypress time (wrt trial onset)
tInfo.tFirstResponse = NaN(t.nTrials, 1);  % first keypress time (wrt trial onset)
tInfo.respOrientation = NaN(t.nTrials, 1);  % final orientation of the response line (wrt trial onset)
tInfo.tStartConfResponse = NaN(t.nTrials, 1);  % first keypress time (wrt trial onset)
tInfo.tLastConfResponse = NaN(t.nTrials, 1);  % last keypress time (wrt trial onset)
tInfo.confResponseVal = NaN(t.nTrials, 1);  % final confidence value (wrt trial onset)
tInfo.stimOnsetErrors = NaN(t.nTrials,1);
tInfo.stimOffsetErrors = NaN(t.nTrials,1);
tInfo.trueStimPresentationTime = NaN(t.nTrials,1);


%% Prepare eyetracker
if false
    sx = 50;
    sy = 50;
    
    if g.eyetracking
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
            Screen('DrawTexture', windowID, fixTexture, [], fixCoords);
            Screen('Flip', windowID);
            
            %Generate a target image to send to the Eyelink host pc for
            %fixation overlay. This has to be done before we start recording
            %because image transfer during recording is not supported
            stimImage = makeSineGrating(stimOuterRad*2, stimOuterRad*2, 1, -pi/180 * tInfo.stimOrientation(1),...
                tInfo.stimPhase(1), 0, 1, d.pixPerDeg);
            stim = stimImage .* annMask;
            et_stim = stim*s.stimMeanBrightness*0.5 + s.stimMeanBrightness;
            oswptr = Screen('OpenOffscreenWindow', p.ScrNum, d.bgColor, windowRect);
            et_stim_tex = Screen('MakeTexture', windowID, et_stim);
            Screen('DrawTexture', oswptr, et_stim_tex)
            Screen('DrawTexture', oswptr, fixTexture, [], fixCoords);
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


%% Display initial experiment screen
% Handle the intiial keypress
% TODO clean up
if ~g.skipInitialPress
    if g.inScanner
        msg = 'Waiting for scanner...';
        sx = 50;
        sy = 50;
        Screen('DrawTexture', windowID, fixTexture, [], fixCoords);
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

% Flip the initial fixation screen (displays once per run)
if g.eyetracking, Eyelink('Message', ['RUN_', sprintf('%03d', p.runNumber), '.SESSION_STARTED']); end
Screen('DrawTexture', windowID, fixTexture, [], fixCoords);
Screen('Flip', windowID); % Display fixation screen


%% Assign trialOnset variables
% Now that we have sessionStart time, calculate the exact trial onset times
% t.durPreFix is the (one-time) duration of the fixation screen before the first trial
% Have to transpose it so it fits into the table as a column vector
% Can also assign the response and confidence onset times
tInfo.trialOnset = (sessionStart + t.durPreFix + ((1:t.nTrials) - 1)*t.durTrial)';
tInfo.responseOnset = tInfo.trialOnset + t.onsetResp;
tInfo.responseOffset = tInfo.responseOnset + t.durResp;
tInfo.responseDimOnset = tInfo.responseOffset + t.onsetDim;
tInfo.confOnset = tInfo.trialOnset + t.onsetConf;
tInfo.confOffset = tInfo.confOnset + t.durConf;
tInfo.confDimOnset = tInfo.confOffset + t.onsetConfDim;


%% Start trial
for tIdx = 1 : t.nTrials
    % Initialise variables for this trial for easier access
    [stimOrientation, stimPhase, initialResponseVal, confOrientation, confDirection, initialConfVal, trialOnset, responseOnset, responseOffset, responseDimOnset, confOnset, confOffset, confDimOnset] = deal(tInfo.stimOrientation(tIdx), tInfo.stimPhase(tIdx), tInfo.initialResponseVal(tIdx), tInfo.confOrientation(tIdx), tInfo.confDirection(tIdx), tInfo.initialConfVal(tIdx), tInfo.trialOnset(tIdx), tInfo.responseOnset(tIdx), tInfo.responseOffset(tIdx), tInfo.responseDimOnset(tIdx), tInfo.confOnset(tIdx), tInfo.confOffset(tIdx), tInfo.confDimOnset(tIdx));

    % During the inter-trial interval, we should use the time to prepare the stimuli that will be needed in the current trial
    % First we generate the stimulus images
    tInfo.stimImage{tIdx} = makeSineGrating(stimOuterRad*2, stimOuterRad*2, 1, -pi/180 * stimOrientation, stimPhase, 0, 1, d.pixPerDeg);
    stimTextures = generateStimTextures(windowID, tInfo.stimImage{tIdx}, annMask, s, relStimFrametimes);

    % Ensure eyetracker is connected at start of each trial
    if g.eyetracking
        if ~Eyelink('IsConnected'); error('Eyetracker disconnected.');
        elseif Eyelink('CheckRecording') == -1; error('Eyetracker recording interrupted.'); end

        % Doesn't get into the recording afaik, just shows an informative message on the host pc
        Eyelink('command', ['record_status_message "Confidence, RUN: ', num2str(p.runNumber), ', TRIAL: ', num2str(tIdx), '"']); 
    end
    

    %% Present pre-stimulus fixation cue
    % Flip once at the onset of the pre-stimulus cue
    Screen('DrawTexture', windowID, fixTexture, [], fixCoords);
    Screen('Flip', windowID, trialOnset + t.onsetCue);

    
    %% Present stimulus
    firstFlip = true;
    for frameIdx = 1: nStimFrames
        handleQuit(k.escKeyCode);
        Screen('DrawTexture', windowID, stimTextures(frameIdx));
        Screen('DrawTexture', windowID, fixTexture, [], fixCoords);

        if firstFlip
            stimOnsetTime = Screen('Flip', windowID, trialOnset);
            absStimFrametimes = stimOnsetTime + relStimFrametimes;
            if g.eyetracking, Eyelink('Message', ['TRIAL_', num2str(tIdx), '.STIMULUS_ON']); end
            firstFlip = false;
        else
            Screen('Flip', windowID, absStimFrametimes(frameIdx));
        end
    end
    Screen('Close', stimTextures); % Close stimulus texture to clear up RAM

    
    %% Fixation
    % Prepare fixation dot
    Screen('DrawTexture', windowID, fixTexture, [], fixCoords);
    
    % We use our final absolute stim frametime as offset because this includes the predicted OFFSET time        
    stimOffsetTime = Screen('Flip', windowID, absStimFrametimes(end));
    if g.eyetracking, Eyelink('Message', ['TRIAL_', num2str(tIdx), '.STIMULUS_OFF']); end
            
    % Compute actual stimulus length
    % TODO This can probably be done at end!!
    tInfo.stimOnsetErrors(tIdx) = stimOnsetTime - trialOnset;
    tInfo.stimOffsetErrors(tIdx) = stimOffsetTime - absStimFrametimes(end);
    tInfo.trueStimPresentationTime(tIdx) = stimOffsetTime - stimOnsetTime;


    %% Orientation response 
    % Draw initial response bar and flip to make it appear
    Screen('DrawTexture', windowID, respTexture, [], respRect, initialResponseVal);
    Screen('DrawTexture', windowID, fixTexture, [], fixCoords);
    tPreviousFlip = Screen('Flip', windowID, responseOnset);
    if g.eyetracking, Eyelink('Message', ['TRIAL_', num2str(tIdx), '.MATCH_ON']); end

    % Initialise variables for the while loop
    tNextFlip = tPreviousFlip + 1/d.framerate;
    currTime = tPreviousFlip;
    matchOrientation = initialResponseVal;
    keyInfo = struct;
    
    while tNextFlip < responseOffset
        handleQuit(k.escKeyCode); % Check for quit key

        % HANDLE KEYPRESSES
        [keyIsDown, currTime, key] = getKey();
        keyInfo = returnKeyInfo(k, keyInfo);
        % If just pressed, assign to trialInfo if first time
        if keyInfo.state == 1
            if isnan(tInfo.tFirstResponse(tIdx)); tInfo.tFirstResponse(tIdx) = currTime - responseOnset; end
            startingOrientation = matchOrientation;
        % If just released, record end of response time (can be overwritten within a trial)
        elseif keyInfo.state == 3
            tInfo.tLastResponse(tIdx) = currTime - responseOnset;
        % If still pressed, calculate orienation
        elseif keyInfo.state == 2
            % TODO PROBLEM WITH MATCHORIENTATION
            matchOrientation = calcOrientation(currTime - keyInfo.tStart, keyInfo.key, startingOrientation, k);
        end

        % Calculate contrast and draw texture
        contrast = max(0, 1 - max(0,(tNextFlip - responseDimOnset)) / (responseOffset - responseDimOnset));
        Screen('DrawTexture', windowID, respTexture, [], respRect, matchOrientation, [], contrast);
        Screen('DrawTexture', windowID, fixTexture, [], fixCoords);

        % Flip screen and check how far we are from the predicted flip time (tNextFlip)
        tPreviousFlip = Screen('Flip', windowID);
        if (tPreviousFlip - tNextFlip) >= 1/d.framerate; flipmisscount = flipmisscount + 1; end
        tNextFlip = tPreviousFlip + 1/d.framerate;
    end

    if g.eyetracking, Eyelink('Message', ['TRIAL_', num2str(tIdx), '.MATCH_OFF']); end
    % Response orientation is the modulus of the initial match ori + the rotation angle (which are both in degrees) and 180
    % (so 185 deg. becomes 5 deg.)
    tInfo.respOrientation(tIdx) = mod(matchOrientation, 180); 
    
    % If key was still pressed down, the subject wasn't done; so record a response of infinity.
    if ismember(keyInfo.state, [2, 3]), tInfo.tLastResponse(tIdx) = inf; end


    %% Confidence response window
    if tIdx > 0 && g.reportConfidence

        % Set the position of the dot wrt the wedge
        if confDirection; confDotOrientation = initialConfVal;
        else; confDotOrientation = 360 - initialConfVal; end
    
        % Determine which something?? Maybe which side is max confidence
        % This block surely can be neatened
        if strcmp(p.confidenceMap,'a')
            if tInfo.confDirection(tIdx); Screen('DrawTexture', windowID, confWedgeTexture1, [], confRect, confOrientation);
            else; Screen('DrawTexture', windowID, confWedgeTexture0, [], confRect, confOrientation); end
        else
            if tInfo.confDirection(tIdx); Screen('DrawTexture', windowID, confWedgeTexture0, [], confRect, tInfo.confOrientation(tIdx));
            else; Screen('DrawTexture', windowID, confWedgeTexture1, [], confRect, confOrientation); end
        end

        Screen('DrawTexture', windowID, confDotTexture, [], confRect, confDotOrientation + tInfo.confOrientation(tIdx));
        Screen('DrawTexture', windowID, fixTexture, [], fixCoords);
        
        tPreviousFlip = Screen('Flip', windowID, confOnset);
        if g.eyetracking, Eyelink('Message', ['TRIAL_', num2str(tIdx), '.CONF_ON']); end
        
        tNextFlip = tPreviousFlip + 1/d.framerate;
        currTime = tPreviousFlip;
        keyInfo = struct;

        while tNextFlip < confOffset % Continue until end of response/confidence window
            handleQuit(k.escKeyCode);
            [keyIsDown, currTime, keyCode] = KbCheck(-3);
            keyInfo = returnKeyInfo(k, keyInfo);

            % If just pressed
            % Assign to trialInfo if first time
            if keyInfo.state == 1
                if isnan(tInfo.tStartConfResponse(tIdx)); tInfo.tStartConfResponse(tIdx) = currTime - confOnset; end
                startingOrientation = confDotOrientation;
            % If just released, record end of response time (can be overwritten within a trial)
            elseif keyInfo.state == 3
                tInfo.tLastConfResponse(tIdx) = currTime - confOnset;
            % If still pressed, calculate current orientation
            elseif keyInfo.state == 2
                confDotOrientation = calcOrientation(currTime - keyInfo.tStart, keyInfo.key, startingOrientation, k);
            end

            contrast = 1 - min(1, max(0,tNextFlip - confDimOnset)/(confOffset - confDimOnset));
            
            if strcmp(p.confidenceMap,'a')
                if tInfo.confDirection(tIdx)
                    Screen('DrawTexture', windowID, confWedgeTexture1, [], confRect, confOrientation, [], contrast);
                else
                    Screen('DrawTexture', windowID, confWedgeTexture0, [], confRect, confOrientation, [], contrast);
                end
            else
                if tInfo.confDirection(tIdx)
                    Screen('DrawTexture', windowID, confWedgeTexture0, [], confRect, confOrientation, [], contrast);
                else
                    Screen('DrawTexture', windowID, confWedgeTexture1, [], confRect, confOrientation, [], contrast);
                end
            end
            Screen('DrawTexture', windowID, confDotTexture, [], confRect, confDotOrientation + tInfo.confOrientation(tIdx), [], contrast);
            Screen('DrawTexture', windowID, fixTexture, [], fixCoords);
            
            tPreviousFlip = Screen('Flip', windowID);
            if (tPreviousFlip - tNextFlip) >= 1/d.framerate, flipmisscount = flipmisscount + 1; end
            tNextFlip = tPreviousFlip + 1/d.framerate;

        end
        
        if g.eyetracking, Eyelink('Message', ['TRIAL_', num2str(tIdx), '.CONF_OFF']); end
        
        Screen('DrawTexture', windowID, fixTexture, [], fixCoords);
        Screen('Flip', windowID);
        
        % Take final response values
        if confDirection; tInfo.confResponseVal(tIdx) = mod(confDotOrientation, 360);
        else; tInfo.confResponseVal(tIdx) = 360 - mod(confDotOrientation, 360); end
        if ismember(keyInfo.state, [1, 2]), tInfo.RespEnd(tIdx) = inf; end

    end

end


%% Generate feedback at end of run
%Compute the difference between the stimulus and response as the acute
%angle between the two. This is done most simply by using exponential
%notation.

% Do something differently if we are in the behavioural lab
if g.computerName == "blab2"
    h = figure('Position',[273 90 773 599]); set(h,'Visible','off') % Open the figure
else
    h = figure('Position', windowRect); set(h,'Visible','off') %Open the figure (full-screen)
end



%%%%% THIS RUN: %%%%%
% Behavioral errors
% TODO FIX BUG WHEN HOLDING IT DOWN FOR EVERY TRIAL IN RUN -
% BECAUSE REPSONSE IS NOT FINISHED, CAN'T CALCULATE BEHAVIOURAL ERROR.
beherr = degangle([tInfo.stimOrientation; tInfo.respOrientation]');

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
    conf = [tInfo.confResponseVal]';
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
tmpfilename = ['tmp', datestr(now, 'ddmmyy'), p.subjectID];
% filesep doesn't exist?
if exist(['tmp', filesep, tmpfilename, '.mat'], 'file')
    load(['tmp', filesep, tmpfilename], 'BEs','Confs');
end

BEs = [BEs, beherr];
if g.reportConfidence
    Confs = [Confs, conf];
else; Confs = [Confs, nan(size(beherr))];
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
StimOnsetMisses = sum(stimOnsetErrors(:) > 1/d.framerate); %It's only a miss when Flip picked the wrong frame, not when the next frame happened to be far away.
StimOffsetMisses = sum(stimOffsetErrors(:) > 1/d.framerate);
AvgStimLength = mean(trueStimPresentationTime(:))*1000; %Converted to ms
StimLengthErr = mean(abs(trueStimPresentationTime(:)-t.durStim))*1000; %Wrsp to requested stimulus length

fprintf(['\nBy my own estimate, Screen(''Flip'') missed the requested screen retrace ', num2str(flipmisscount), ' times during the ' , ...
    '\nresponse windows. Stimulus on- and offsets were missed a total of ', num2str(StimOnsetMisses), ' and ', num2str(StimOffsetMisses), ' times, respectively.', ...
    '\nOn average, the time actually spent on screen by the stimulus was ', num2str(AvgStimLength, '%2.2f'), ' ms. The average error was ', num2str(StimLengthErr, '%3.2f'), ' ms.\n\n']);

save(fullfile(p.savepath, p.filename)); %save *everything*


LastTrialEnd = trialOnsets(end) + (t.durTrial + t.durITI);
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


function [orientation] = calcOrientation(t, key, startingOrientation, k)
    if (t < 0); t = 0; end  % prevent clock inaccuracies from affecting

    % Comprised of constant scaling of exponential speed increase... really weird...
    dtAngle = 218 * t^(2.13);

    % Adjust orientation based on time of held down key
    if key == k.leftKeyCode; orientation = startingOrientation - dtAngle;
    else; orientation = startingOrientation + dtAngle; end
end