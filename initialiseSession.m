function initialiseSession(subN, sesN, showPractice)
arguments
    subN (1,1) {mustBePositive, mustBeInteger}
    sesN (1,1) {mustBePositive, mustBeInteger}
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
c = config();
[g, d, t, s, pix, k] = deal(c.g, c.d, c.t, c.s, c.pix, c.k);


%% Generate BIDS-compatible filename for subject and session number
% Initialise the filename templates according to the BIDS standard.
fileHandler = BIDSFilehandler( ...
    rootFolder = g.rootSavepath, ...
    projectName = g.projectName, ...
    taskName = g.taskNameMatch, ...
    subN = subN, ...
    sesN = sesN ...
);


%% Assign screen settings and load the screen
[d.windowID, d.windowRect, d.hardwareCLUT] = loadScreen(d.screenNumber, d.CLUT, g.bgColor, g.displayFont, pix.textSize, g.consoleVerbosity);

% Initialise eyetracker if enabled (needs screen to be made)
eyetracker = Eyetracker(g.isEyetracking, g.bgColor, d.windowID, d.screenDimPx, pix.ETCalibTargetOffset);

% Initialise keyhandler for responses
keyhandler = KeyHandler(k.quit);

% Once the screen has been made, keep everything within a try loop and graceful quit on error
try


%% Read in the participant data struct or set up if it does not exist
% Read pp data into memory, or else define as struct
participantPath = fileHandler.genPath(depth=2, suffix="participant.json");
ppStruct = jsonStruct(participantPath);  % initialise participant data struct

% Initialise protocol and set up default struct if file does not exist
protocol = {
    [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], ...
    [1, 3, 2, 2, 2, 2, 2, 2, 2, 2, 3, 2, 2, 2, 2], ...
    [1, 3, 2, 2, 2, 2, 2, 2, 2, 2, 3, 2, 2, 2, 2], ...
    [1, 3, 2, 2, 2, 2, 2, 2, 2, 2, 3, 2, 2, 2, 2] ...
};
if ~isfile(participantPath); ppStruct = ppStruct.setupDefault(protocol, subN); end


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
configs = {g, d, t, s, pix, k};  % repack for passing to other functions (needs to be done AFTER creating window)


%% Handle practice trials
if showPractice
    showIntro = true;
    while true
        if ~runPracticeTrial(configs, stimuli, showIntro); break; end
        if showIntro; showIntro = false; end
    end
end


%% Main while loop
while ppStruct.data.runCounts(sesN) <= length(ppStruct.data.protocol{sesN})
runN = ppStruct.data.runCounts(sesN); fileHandler.runN = runN; % update the run number in the file handler
runType = ppStruct.data.protocol{sesN}(runN);  % get the type of run to be performed

% Print type of run before it begins
runTypes = ["Practice run", "Threshold run", "Functional localiser"];
fprintf("\nStarting run %d: %s.\n", fileHandler.runN, runTypes(runType));
if g.isEyetracking; fprintf("Press 'R' to calibrate eyetracker.\n"); end

% Update the filehandler suffix based on the type of run
% This allows the files to save correctly and the feedback to only use the same type of run (practice or main)
fileHandler.defaultSuffix = g.suffixes(runType);

%% Handle functional localiser runs separately
if runType == 3
    runFunctionalLocaliser( ...
        stimuli = stimuli, ...
        windowID = d.windowID, ...
        pixelsPerDegree = d.pixPerDeg, ...
        responseKey = k.clockwise, ...
        quit = k.quit, ...
        trigger = k.trigger, ...
        blockLength = g.funcLocBlockLength, ...
        nOnBlocks = g.funcLocNOnBlocks, ...
        savePath = fileHandler.genPath() ...
    );

    % Increment run counts to file each time a run is completed
    ppStruct.nextRun(sesN);

%% Handle practice and main threshold runs
else
    % Initialise performance struct but only populate if in main task
    PTStruct = struct();
    if runType == 2  % for main runs
        if ~isfield(ppStruct.data, "sigmaResponse")
            warning('No sigmaResponse value found in participant data. Stopping experiment.');
            return
        else; sigmaResponse = ppStruct.data.sigmaResponse;
        end

        PTCond = ppStruct.data.PTConds{sesN}(runN);
        PTStruct.name = g.PTNames(PTCond);
        PTStruct.value = sigmaResponse * g.PTMultipliers(PTCond);
    end

    % Call main script
    runMatch(configs, stimuli, eyetracker, fileHandler, PTStruct);

    % Immediately increment the run count to file
    if ~g.skipRunIncrement
        ppStruct.data.runCounts(sesN) = ppStruct.data.runCounts(sesN) + 1;
        ppStruct.write();
    end

    % Render feedback to the screen
    if g.showFeedbackScreen
        offscreenWin = generateFeedbackPTB(d.screenDimPx, fileHandler, d.windowID, g.bgColor);
        Screen('DrawTexture', d.windowID, offscreenWin);
        Screen('Flip', d.windowID);

        % Add minimum time to be looking at the feedback, for now we'll use minimum intro stim time
        WaitSecs(t.feedbackScreenWaitTime);

        % Try drawing the texture again but with a press button to continue text
        Screen('DrawTexture', d.windowID, offscreenWin);
        DrawFormattedText(d.windowID, char("Press a response button to continue"), 'center', 0.8*d.windowRect(4), 0);
        Screen('Flip', d.windowID);
    end

    % Regardless of if feedback is drawn, wait for a button press to continue
    keyhandler = keyhandler.update(true);  % reset keyhandler to prevent holding down button before feedback
    while true
        keyhandler = keyhandler.update();
        if (keyhandler.downThisFrame(k.anticlockwise) || keyhandler.downThisFrame(k.clockwise)); break; end  % if response keys pressed, continue
        WaitSecs(0.01);
    end
end


%% Get YES/NO response screen if in scanner
if g.inScanner; showResponseScreen(d.windowID, d.pixPerDeg, k.continue, k.anticlockwise, k.clockwise, k.quit); end


end


%% Catch errors and gracefully quit
catch expError
    gracefulQuit(d, eyetracker, expError);
    return;
end


end