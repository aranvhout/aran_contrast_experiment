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
c = config(sesID);
[g, d, t, s, pix, k, ret, funcLoc] = deal(c.g, c.d, c.t, c.s, c.pix, c.k, c.ret, c.funcLoc);


%% Assign screen settings and load the screen
[d.windowID, d.hardwareCLUT] = loadScreen(d.screenNumber, d.CLUT, g.bgColor, g.displayFont, pix.textSize, g.consoleVerbosity, d.windowRect);

% Initialise eyetracker if enabled (needs screen to be made)
eyetracker = Eyetracker(g.isEyetracking, g.bgColor, d.windowID, d.screenDimPx, pix.ETCalibTargetOffset);

% Initialise keyhandler for responses
keyhandler = KeyHandler(k.quit);


% Once the screen has been made, keep everything within a try loop and graceful quit on error
try
%% Setup the session filepath and the participant data struct
% Read run table
runTable = participants.read(subID);

sesIdxs = (runTable.sesID == sesID); nRunsInSession = sum(sesIdxs);
if nRunsInSession == 0; error("No runs found for session " + sesID); end


%% Initialise stimuli that only need to be generated once
stimuli = struct();
[stimuli.fix.BB, stimuli.fix.texture] = createFixation(d.windowID, pix.fixRad, 3, s.fixTexScaling);
stimuli.gabor = GaborHandler(pix.stimOuterRad, pix.stimInnerRad, pix.stimFadeRange);
[~, stimuli.flash.texture] = createFixation(d.windowID, pix.fixRad, 1, s.fixTexScaling);

% Response bar
lineContrast = calcContrastValue(s.respContrast, g.bgColor);
[stimuli.resp.BB, stimuli.resp.texture] = createResponseLine(d.windowID, pix.respLineRadius, pix.respLineWidth, pix.respInnerRadius, lineContrast);
% (feedback texture removed: no trial-by-trial feedback any more)


%% Iterate through remaining runs in the session and begin
% TODO check this works for everything that isn't run match!
configs = {g, d, t, s, pix, k};  % repack for passing to other functions (needs to be done AFTER creating window)


%% Handle practice trials
% TODO update the format of these to match the main task better
if showPractice
    showIntro = true;
    while true
        if ~runPracticeTrial(configs, stimuli, showIntro); break; end
        if showIntro; showIntro = false; end
    end
end

% Before we begin, show an initial response screen if in the scanner
if c.g.isScanning; showResponseScreen(d.windowID, k.continue, k.left, k.right, k.quit); end


%% Main while loop
rowIdx = find(sesIdxs & ~runTable.runCompleted, 1);
while (isscalar(rowIdx)) && (rowIdx <= numel(sesIdxs)) && (sesIdxs(rowIdx))
runInfo = runTable(rowIdx, :);

% Update filehandler with current run info
fileHandler = BIDSFilehandler(projectName=g.projectName, subID=subID, sesID=sesID, runN=runInfo.runN, task=runInfo.runType);
behPath = fileHandler.genPath();  % get the behavioural data filepath for this run

% Print type of run before it begins and eyetracking message if needed
fprintf("\nStarting run %d (%s)\n", runInfo.runN, runInfo.runType);
if g.isEyetracking; fprintf("Press 'R' to calibrate eyetracker.\n"); end


%% Handle each type of run
% Main (match) runs: any run type that isn't the functional localiser or retinotopy.
% No threshold run types, no difficulty adjustment and no feedback screens any more.
nonMatchTypes = ["functionalLocaliser", "retinotopyPolar+", "retinotopyPolar-", "retinotopyEccentric+", "retinotopyEccentric-"];
if ~ismember(runInfo.runType, nonMatchTypes)
    % Run the match task. Outputs the participant's bias (mean signed error, degrees) for this run
    runTable.biasEstimate(rowIdx) = runMatch(configs, stimuli, eyetracker, fileHandler, runTable(rowIdx, :));

    % Mark run as completed and update the run table
    runTable.runCompleted(rowIdx) = true;
    participants.write(runTable, subID);

% Now handle all other types of run
else
    % Handle Functional_localiser runs
    if runInfo.runType == "functionalLocaliser"
        runFunctionalLocaliser( ...
            stimuli = stimuli, ...
            windowID = d.windowID, ...
            pixelsPerDegree = d.pixPerDeg, ...
        ...
        ... % Pass in response keys
            responseKey = k.right, ...
            quitKey = k.quit, ...
            triggerKey = k.trigger, ...
        ...
            blockLength = funcLoc.blockLength, ...
            nOnBlocks = funcLoc.nOnBlocks, ...
            savePath = behPath, ...
            seed = runInfo.seed ...
        );

    % Handle retinotopy runs
    elseif ismember(runInfo.runType, ["retinotopyPolar+", "retinotopyPolar-", "retinotopyEccentric+", "retinotopyEccentric-"])
        % Extract stimulus and direction from runType string
        % (named tok, not t, so we don't overwrite the timing struct t)
        tok = regexp(runInfo.runType,'retinotopy(Polar|Eccentric)([+-])','tokens','once');
        retStim = tok{1}; retDir  = tok{2};

        responsePath = runRetinotopy( ...
            stim = retStim, ...
            dir = retDir, ...
            d = d, ...
            k = k, ...
            fixStim = stimuli.fix, ...
            ret = ret, ...
            filepath = behPath, ...
            bgColor = g.bgColor, ...
            seed = runInfo.seed, ...
            runN = runInfo.runN ...
        );

        % Show the retinotopy feedback
        offscreenWin = showRetinotopyFeedback(responsePath, d.windowID);
        Screen('DrawTexture', d.windowID, offscreenWin);
        Screen('Flip', d.windowID);

        % Wait minimum time to be looking at the feedback
        WaitSecs(1);

        % Draw the texture again but with a press button to continue text
        Screen('DrawTexture', d.windowID, offscreenWin);
        DrawFormattedText(d.windowID, char("Press a response key to continue"), 'center', 0.8*d.windowRect(4), 0);
        Screen('Flip', d.windowID);

        % Wait for input
        keyhandler.waitForKeypress([k.left, k.right]);
    end

    % Increment run counts to file each time a run is completed (for NON match runs)
    runTable.runCompleted(rowIdx) = true;
    participants.write(runTable, subID);

end % end of run type handling


%% Get YES/NO response screen if in scanner
if runInfo.useScanner; showResponseScreen(d.windowID, k.continue, k.left, k.right, k.quit); end

rowIdx = rowIdx + 1;
end  % end while

%% Catch errors and gracefully quit
catch expError
    % Handle quit gracefully
    gracefulQuit(d, eyetracker, expError);
    return;
end  % end try


%% End the experiment
fprintf("\nAll runs in this session have been completed. Exiting...\n")
gracefulQuit(d, eyetracker);
return;

end
