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
[d.windowID, d.windowRect, d.hardwareCLUT] = loadScreen(d.screenNumber, d.CLUT, g.bgColor, g.displayFont, pix.textSize, g.consoleVerbosity);

% Initialise eyetracker if enabled (needs screen to be made)
eyetracker = Eyetracker(g.isEyetracking, g.bgColor, d.windowID, d.screenDimPx, pix.ETCalibTargetOffset);

% Initialise keyhandler for responses
keyhandler = KeyHandler(k.quit);


% Once the screen has been made, keep everything within a try loop and graceful quit on error
try
%% Setup the session filepath and the participant data struct
fileHandler = BIDSFilehandler( ...
    projectName = g.projectName, ...
    subID = subID, ...
    sesID = sesID ...
);

% Read pp data into memory, or else define as struct
participantPath = fileHandler.genPath(depth=2, suffix="participant.json");
if ~isfile(participantPath); error('Participant file does not exist. Create with ppJson.createBeh(subID) or ppJson.createMRI(subID) before initialising session.'); end
pp = ppJson.read(participantPath);  % ensure it can be read

% Initialise the threshold QUEST classes
% First we check if the class already exists in the filepath
% For now, just calculate the number of trials for each participant... which is just 
questFilepath = fileHandler.genPath(depth=2, suffix="quest.m");
if isfile(questFilepath);
    questInfo = loadmat(questFilepath);
end
x = linspace(0, 30, 1000);
thresh.narrow.quest = RunQuest(threshold, x, prior);


% If mri session, ensure that performanceThreshold exists
% if ismember(sesID, ["mri01", "mri02", "mri03", "beh02", "beh03"]) && ~isfield(pp, "thresholds")
%     fprintf('\n');
%     error('No performance threshold values found in participant data file. If PT is known, use `ppJson.genThresholds(subID, sesID)` to add it. If not, run behavioural session first to calculate it.');
% end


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
while pp.sessions.(sesID).runN <= length(pp.sessions.(sesID).protocol)

% Extract info for this run
runN = pp.sessions.(sesID).runN; 
seed = pp.sessions.(sesID).seeds(runN);  % get the seed for this run
runType = string(pp.sessions.(sesID).protocol(runN));  % get the type of run to be performed

% Update filehandler with current run info
fileHandler = BIDSFilehandler(projectName=g.projectName, subID=subID, sesID=sesID, runN=runN, acq=runType);
behPath = fileHandler.genPath();  % get the behavioural data filepath for this run

% Print type of run before it begins and eyetracking message if needed
fprintf("\nStarting run %d (%s)\n", runN, runType);
if g.isEyetracking; fprintf("Press 'R' to calibrate eyetracker.\n"); end

%% Handle each type of run
% First we handle the main runs, because these need feedback screens and so the logic is more complex
if ismember(runType, ["practice", "narrowThreshold", "wideThreshold"])
    % Ensure sigma response exists if running narrow or Wide_threshold runs and calculate the threshold level
    if ismember(runType, ["narrowThreshold", "wideThreshold"]); performanceThreshold = pp.thresholds.(runType);
    else; performanceThreshold = NaN; end
    
    % Run match task, passing in runType
    runMatch(configs, stimuli, eyetracker, fileHandler, runType, performanceThreshold, seed);

    % Immediately increment the run count to file
    if ~g.skipRunIncrement; pp.sessions.(sesID).runN = runN + 1; ppJson.write(participantPath, pp); end

    % Show feedback and allow next input
    if g.showFeedbackScreen
        % Call the feedback function with appropriate paths for this session
        if runType == "practice"; keyword = "practice"; else; keyword = "threshold"; end
        paths = fileHandler.findPathsInFolder(fileHandler.genFolderpath(depth=4), [keyword, "trialInfo.csv"]);  % only use the trialInfo CSV files as keywords
        offscreenWin = generateFeedbackPTB(d.screenDimPx, paths, runN, d.windowID, g.bgColor);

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
if runType == "functionalLocaliser"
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
        seed = seed ...
    );

% Handle retinotopy runs
elseif ismember(runType, ["retPolar+", "retPolar-", "retEccentric+", "retEccentric-"])
    % Extract stimulus and direction from runType string
    t = regexp(runType,'ret(Polar|Eccentric)([+-])','tokens','once'); retStim = t{1}; retDir  = t{2};

    runRetinotopy( ...
        stim = retStim, ...
        dir = retDir, ...
        d = d, ...
        k = k, ...
        fixStim = stimuli.fix, ...
        ret = ret, ...
        filepath = behPath, ...
        bgColor = g.bgColor, ...
        seed = seed ...
    );
end

% Increment run counts to file each time a run is completed
if ~g.skipRunIncrement; pp.sessions.(sesID).runN = runN + 1; ppJson.write(participantPath, pp); end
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


end