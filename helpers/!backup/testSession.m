function testSession()

%% Initialise the parameters and settings
% Load in helper packages from folders
addpath(genpath('helpers'))
beep off  % turn off annoying MATLAB error noise
close all


% FOR NOW WE JUST SAY 1, 1
subID = 1;
sesID = 1;

% First we unload the settings variables from the config file
% g = general settings
% d = display settings
% t = trial timing settings
% s = stimulus settings
% pix = pixel values (derived from degree settings)
% k = keycode settings
% conf = confidence settings
c = config(false, sesID);
[g, d, t, s, pix, k] = deal(c.g, c.d, c.t, c.s, c.pix, c.k);


%% Assign screen settings and load the screen
[d.windowID, d.windowRect, d.hardwareCLUT] = loadScreen(d.screenNumber, d.CLUT, g.bgColor, g.displayFont, pix.textSize, g.consoleVerbosity);

% Initialise eyetracker if enabled (needs screen to be made)
eyetracker = Eyetracker(g.isEyetracking, g.bgColor, d.windowID, d.screenDimPx, pix.ETCalibTargetOffset);

% Initialise keyhandler for responses
keyhandler = KeyHandler(k.quit);


% Once the screen has been made, keep everything within a try loop and graceful quit on error
try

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


%% Initialise the QUEST class
% Define threshold performance and x-range for task difficulty (in degrees)
threshold = 0.4;
x = linspace(0, 30, 1000);
nTrials = 1000;  % how many rows the class needs to have

% Define the prior
mu = 10;
sigma = 5;
prior = normpdf(x, mu, sigma);

% Initialise RunQuest class with these variables
rq = RunQuest(threshold, x, prior, nTrials);


%% Main while loop which goes through each run
runN = 1;
seed = 0;
nRuns = 6;

while runN <= nRuns

% Extract info for this run
runType = "wideThreshold";  % For now 

% Update filehandler with current run info
fileHandler = BIDSFilehandler(projectName=g.projectName, subID=subID, sesID=sesID, runN=runN, acq=runType);

% Print type of run before it begins and eyetracking message if needed
fprintf("\nStarting run %d (%s)\n", runN, runType);
if g.isEyetracking; fprintf("Press 'R' to calibrate eyetracker.\n"); end


%% Handle run
% Ensure sigma response exists if running narrow or Wide_threshold runs and calculate the threshold level
% Run match task, passing in runType
% Use the modified script to test
runMatch2(configs, stimuli, eyetracker, fileHandler, runType, rq, seed);

% Immediately increment the run count to file
% if ~g.skipRunIncrement; pp.sessions.(sesID).runN = runN + 1; ppJson.write(participantPath, pp); end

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


%% Get YES/NO response screen if in scanner
if g.inScanner; showResponseScreen(d.windowID, d.pixPerDeg, k.continue, k.left, k.right, k.quit); end

runN = runN + 1;  % TODO remove

end  % end while


%% Catch errors and gracefully quit
catch expError
    % Handle quit gracefully
    gracefulQuit(d, eyetracker, expError);
    return;
end  % end try


end