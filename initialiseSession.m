function initialiseSession(subID, sesID, showPractice)
arguments
    subID (1,1) string  % Can provide anything as subID, but will be prefixed with "sub-" in BIDS filenames
    sesID (1,1) string {mustBeMember(sesID, ["beh01", "beh02", "beh03", "ret01", "mri01", "mri02", "mri03"])}  % current options for session IDs
    showPractice (1,1) logical = false
end

%% Initialise the parameters and settings
% Load in helper packages from folders
addpath(genpath('helpers'))
beep off  % turn off annoying MATLAB error noise
close all

% First we unload the settings variables from the config file
% g = general settings
% d = display settings
% t = trial timing settings
% s = stimulus settings
% pix = pixel values (derived from degree settings)
% k = keycode settings
% conf = confidence settings
c = config(false, sesID);
[g, d, t, s, pix, k, ret, thresh] = deal(c.g, c.d, c.t, c.s, c.pix, c.k, c.ret, c.thresh);


%% Assign screen settings and load the screen
[d.windowID, d.windowRect, d.hardwareCLUT] = loadScreen(d.screenNumber, d.CLUT, g.bgColor, g.displayFont, pix.textSize, g.consoleVerbosity, d.windowRect);

% Initialise eyetracker if enabled (needs screen to be made)
eyetracker = Eyetracker(g.isEyetracking, g.bgColor, d.windowID, d.screenDimPx, pix.ETCalibTargetOffset);

% Initialise keyhandler for responses
keyhandler = KeyHandler(k.quit);


% Once the screen has been made, keep everything within a try loop and graceful quit on error
try
%% Setup the session filepath and the participant data struct
% Read run table
runTable = participants.read(subID);
runTable = runTable(runTable.sesID == sesID, :);  % get only the current session
if height(runTable) == 0; error("No runs found for session " + sesID); end

% The current run number is given by the first row without a bvEstimate (since this is populated at the end of each run)
runN = find(~runTable.runCompleted, 1);

find(~isnan(runTable(ismember(runTable.runType, ["practice", "narrowThreshold"]), :).bvEstimate), 1, 'last')


%% Initialise stimuli that only need to be generated once
stimuli = struct();
[stimuli.fix.BB, stimuli.fix.texture] = createFixation(d.windowID, pix.fixRad, 3, s.fixTexScaling);
stimuli.gabor = GaborHandler(pix.stimOuterRad, pix.stimInnerRad, pix.stimFadeRange);
[~, stimuli.flash.texture] = createFixation(d.windowID, pix.fixRad, 1, s.fixTexScaling);

% Response bar
lineContrast = calcContrastValue(s.respContrast, g.bgColor);
[stimuli.resp.BB, stimuli.resp.texture] = createResponseLine(d.windowID, pix.respLineRadius, pix.respLineWidth, pix.respInnerRadius, lineContrast);
[~, stimuli.resp.feedbackTexture] = createResponseLine(d.windowID, pix.respLineRadius, pix.respLineWidth, pix.respInnerRadius, 200, [0, 1, 0]);


%% Iterate through remaining runs in the session and begin
% TODO check this works for everything that isn't run match!
configs = {g, d, t, s, pix, k, thresh};  % repack for passing to other functions (needs to be done AFTER creating window)


%% Handle practice trials
% TODO update the format of these to match the main task better
% Should be easier once you have a main task variant with trial-by-trial feedback
if showPractice
    showIntro = true;
    while true
        if ~runPracticeTrial(configs, stimuli, showIntro); break; end
        if showIntro; showIntro = false; end
    end
end


%% Main while loop
while runN <= height(runTable)
runInfo = runTable(runN, :);

% Update filehandler with current run info
fileHandler = BIDSFilehandler(projectName=g.projectName, subID=subID, sesID=sesID, runN=runN, acq=runInfo.runType);
behPath = fileHandler.genPath();  % get the behavioural data filepath for this run

% Print type of run before it begins and eyetracking message if needed
fprintf("\nStarting run %d (%s)\n", runN, runInfo.runType);
if g.isEyetracking; fprintf("Press 'R' to calibrate eyetracker.\n"); end


%% Handle each type of run
% First we handle the main runs, because these need feedback screens and so the logic is more complex
if ismember(runInfo.runType, ["narrowThreshold", "wideThreshold", "practice"])
    if ismember(runInfo.runType, ["narrowThreshold", "wideThreshold"])
        % Find the bvEstimate of the previous run of this type OR of practice type (for the first run)
        % Note that this setup means we have to already have a bvEstimate for each run type
        % This is why we include an initial practice run
        prevRunNOfThisType = find( ...
            (ismember(runTable.runType, ["practice", runInfo.runType]) ...
            & ~isnan(runTable.bvEstimate) ...
            ), ...
        1, 'last');
        currBvEstimate = runTable.bvEstimate(prevRunNOfThisType);
        
        % Compute the performance threshold in degrees
        runInfo.threshDeg = calcPerformanceThreshold(runInfo.targetPerformance, currBvEstimate);
    end
    
    % Run the match task. Will output the beh variance of the participants
    newBvEstimate = runMatch(configs, stimuli, eyetracker, fileHandler, runInfo);
     
    % Immediately increment the run count and new behavioral variance to file
    runTable.bvEstimate(runN) = updateBehVariance(currBvEstimate, newBvEstimate, thresh.bvAlpha);
    runTable.runCompleted(runN) = true;
    participants.write(runTable, subID);  % immediately write the table in case of crashes
    runN = runN + 1;  % increment run number manually

    % Show feedback and allow next input
    if g.showFeedbackScreen
        % Call the feedback function with appropriate paths for this session
        paths = fileHandler.findPathsInFolder(fileHandler.genFolderpath(depth=4), ["threshold", "trialInfo.csv"]);  % only use the trialInfo CSV files as keywords
        offscreenWin = generateFeedbackPTB(d.screenDimPx, paths, runN, d.windowID, g.usePointsAsFeedback);

        Screen('DrawTexture', d.windowID, offscreenWin);
        Screen('Flip', d.windowID);

        % Wait minimum time to be looking at the feedback
        WaitSecs(t.feedbackScreenWaitTime);

        % Draw the texture again but with a press button to continue text
        Screen('DrawTexture', d.windowID, offscreenWin);
        DrawFormattedText(d.windowID, char("Press a response key to continue"), 'center', 0.8*d.windowRect(4), 0);
        Screen('Flip', d.windowID);
    end

    % Regardless of if feedback is drawn, wait for a button press to continue
    keyhandler = keyhandler.update(true);  % reset keyhandler to prevent holding down button before feedback
    while true
        keyhandler = keyhandler.update();
        if (keyhandler.downThisFrame(k.left) || keyhandler.downThisFrame(k.right)); break; end  % if response keys pressed, continue
        WaitSecs(0.01);
    end

% Now handle all other types of run, which don't have the feedback
else
    % Handle Functional_localiser runs
    if runInfo.runType == "functionalLocaliser"
        runFunctionalLocaliser( ...
            stimuli = stimuli, ...
            windowID = d.windowID, ...
            pixelsPerDegree = d.pixPerDeg, ...
            responseKey = k.right, ...
            quit = k.quit, ...
            trigger = k.trigger, ...
            blockLength = g.funcLocBlockLength, ...
            nOnBlocks = g.funcLocNOnBlocks, ...
            savePath = behPath, ...
            seed = runInfo.seed ...
        );

    % Handle retinotopy runs
    elseif ismember(runInfo.runType, ["retPolar+", "retPolar-", "retEccentric+", "retEccentric-"])
        % Extract stimulus and direction from runType string
        t = regexp(runInfo.runType,'ret(Polar|Eccentric)([+-])','tokens','once'); retStim = t{1}; retDir  = t{2};

        runRetinotopy( ...
            stim = retStim, ...
            dir = retDir, ...
            d = d, ...
            k = k, ...
            fixStim = stimuli.fix, ...
            ret = ret, ...
            filepath = behPath, ...
            bgColor = g.bgColor, ...
            seed = runInfo.seed ...
        );
    end

    % Increment run counts to file each time a run is completed (for NON match runs)
    runTable.runCompleted(runN) = true; runN = runN + 1;
    participants.write(runTable, subID);

end % end of run type handling


%% Get YES/NO response screen if in scanner
if g.inScanner; showResponseScreen(d.windowID, d.pixPerDeg, k.continue, k.left, k.right, k.quit); end


end  % end while

%% Catch errors and gracefully quit
catch expError
    % Handle quit gracefully
    gracefulQuit(d, eyetracker, expError);
    return;
end  % end try


%% End the experiment 
gracefulQuit(d, eyetracker);
return;

end