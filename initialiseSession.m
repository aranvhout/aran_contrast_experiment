function initialiseSession(subN, sesN)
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
configs = config();
[g, d, t, s, pix, k] = deal(configs.g, configs.d, configs.t, configs.s, configs.pix, configs.k);


%% Generate BIDS-compatible filename for subject and session number
% Initialise the filename templates according to the BIDS standard.
fileHandler = BIDSFHRevised( ...
    rootFolder = g.rootSavepath, ...
    projectName = g.projectName, ...
    taskName = g.taskNameMatch, ...
    defaultSuffix = g.behSuffix, ...
    subN = subN, ...
    sesN = sesN ...
);


%% Assign screen settings and load the screen
KbName('UnifyKeyNames'); % Provide a consistent mapping of keyCodes to key names on all operating systems
Screen('Preference', 'DefaultFontName', g.displayFont);
Screen('Preference', 'DefaultFontStyle', 1);  % Bold font
Screen('Preference', 'DefaultFontSize', pix.textSize);
Screen('Preference', 'Verbosity', 2);  % 0 = no info, 1 = errors only, 2 = warnings, 3 = info

% Open screen
[d.windowID, d.windowRect] = Screen('OpenWindow', d.screenNumber, g.bgColor);

% Specify alpha blending 'functions' allowing for transparent objects to be superimposed
Screen('BlendFunction', d.windowID, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');

% Set text properties for the screen
Screen('TextFont', d.windowID, g.displayFont);
Screen('TextSize', d.windowID, pix.textSize);

% Get gamma-corrected colour lookup table (CLUT) if exists, and load it
d.hardwareCLUT = loadScreenCalibration(d.CLUT, d.windowID);

% Hide cursor and turn off keyboard input to the MATLAB console (not anything else)
% ListenChar doesn't seem to work, not sure
HideCursor;
ListenChar(2);


%% Initialise eyetracker (if enabled)
eyetracker = Eyetracker(g.isEyetracking, g.bgColor, d.windowID, d.screenDimPx, pix.ETCalibTargetOffset);


%% Read in the participant data struct or set up if it does not exist
% Read pp data into memory, or else define as struct
participantPath = fileHandler.genPath(depth=2, suffix="participant.json");
ppStruct = jsonStruct(participantPath);  % initialise participant data struct

% Initialise protocol and set up defualt struct if file does not exist
protocol = {
    [1, 2, 1, 2, 2, 2, 1, 1], ...
    [1, 3, 2, 2, 2, 2, 2, 2, 2, 2, 3, 2, 2, 2, 2], ...
    [1, 3, 2, 2, 2, 2, 2, 2, 2, 2, 3, 2, 2, 2, 2], ...
    [1, 3, 2, 2, 2, 2, 2, 2, 2, 2, 3, 2, 2, 2, 2] ...
};
if ~isfile(participantPath); ppStruct = ppStruct.setupDefault(protocol); end


%% Initialise stimuli that only need to be generated once
stimuli = struct();
[stimuli.fix.BB, stimuli.fix.texture] = createFixation(d.windowID, pix.fixRad, 3, s.fixTexScaling);
stimuli.gabor = GaborHandler(pix.stimOuterRad, pix.stimInnerRad, pix.stimFadeRange);
[~, stimuli.flash.texture] = createFixation(d.windowID, pix.fixRad, 1, s.fixTexScaling);

% Response bar
lineContrast = calcContrastValue(s.respContrast, g.bgColor);
[stimuli.resp.BB, stimuli.resp.texture] = createResponseLine(d.windowID, pix.respLineRadius, pix.respLineWidth,pix.respInnerRadius, lineContrast);


%% Display the initial instructions image
if g.showInstructions
    img = imread('instruction-images\task-instructions.png');
    tex = Screen('MakeTexture', d.windowID, img);
    Screen('DrawTexture', d.windowID, tex, [], Screen('Rect', d.windowID));
    Screen('Flip', d.windowID);

    while true
        [~, ~, key] = getKey();
        try handleQuit(k.quit, key); catch expError; gracefulQuit(d, eyetracker, expError); end
        if (isscalar(key) && key == k.continue); break; end
    end
end


%% Iterate through remaining runs in the session and begin
while ppStruct.data.runCounts(sesN) <= length(ppStruct.data.protocol{sesN})
    runN = ppStruct.data.runCounts(sesN); fileHandler.runN = runN; % update the run number in the file handler
    runType = ppStruct.data.protocol{sesN}(runN);  % get the type of run to be performed

    % Print type of run before it begins
    runTypes = ["Practice run", "Threshold run", "Functional localiser"];
    fprintf("\nStarting run %d: %s\n", fileHandler.runN, runTypes(runType));

    % Update the filehandler suffix based on the type of run
    % This allows the files to save correctly and the feedback to only use the same type of run (practice or main)
    fileHandler.defaultSuffix = g.suffixes(runType);

    try
        % First handle functional localiser runs as they're the most different
        if runType == 3
            runFunctionalLocaliser( ...
                stimuli = stimuli, ...
                windowID = d.windowID, ...
                pixelsPerDegree = d.pixPerDeg, ...
                responseKey = k.clockwise, ...
                quit = k.quit, ...
                trigger = k.trigger, ...
                savePath = fileHandler.genPath(suffix="funcLoc.mat") ...
            );

            % Increment run counts to file each time a run is completed
            ppStruct.nextRun(sesN);

        % Both practice and main runs require very similar scripting so we handle them in the same case
        else
            % Initialise performance struct but only populate if in main task
            PTStruct = struct();
            if runType == 2  % for main runs
                if ~isfield(ppStruct.data, "sigmaResponse")
                    warning('No sigmaResponse value found in participant data. Setting to default value of 5.');
                    sigmaResponse = 5; % default value
                else; sigmaResponse = ppStruct.data.sigmaResponse;
                end

                PTCond = ppStruct.data.PTConds{sesN}(runN);
                PTStruct.name = g.PTNames(PTCond);
                PTStruct.value = sigmaResponse * g.PTMultipliers(PTCond);
            end

            % Call main script
            runMatch(configs, stimuli, eyetracker, fileHandler, PTStruct);

            % Immediately increment the run count to file
            ppStruct.data.runCounts(sesN) = ppStruct.data.runCounts(sesN) + 1;
            ppStruct.write();

            % Render feedback to the screen
            if g.showFeedbackScreen
                offscreenWin = generateFeedbackPTB(d.screenDimPx, fileHandler, d.windowID, g.bgColor);
                Screen('DrawTexture', d.windowID, offscreenWin);
                DrawFormattedText(d.windowID, char("Press any key to continue"), 'center', 0.85*d.windowRect(4), 0);
                Screen('Flip', d.windowID);

                % Add minimum time to be looking at the feedback, for now we'll use minimum intro stim time
                WaitSecs(t.introStimWaitTime);

                % Try drawing the texture again but with a press button to continue text
                Screen('DrawTexture', d.windowID, offscreenWin);
                DrawFormattedText(d.windowID, char("Press any key to continue"), 'center', 0.85*d.windowRect(4), 0);
                Screen('Flip', d.windowID);
            end

            % Regardless of if feedback is drawn, wait for a button press to continue
            while true
                [isDown, ~, keys] = getKey();
                handleQuit(k.quit, keys);
                if isDown; break; end

                WaitSecs(0.1);
            end
        end

        % Now get response screen if in scanner
        if g.inScanner; showResponseWindow(d.windowID, d.pixPerDeg, k.continue, k.anticlockwise, k.clockwise, k.quit); end

    % Catch errors and gracefully quit
    catch expError
        gracefulQuit(d, eyetracker, expError);
        return;
    end

end

end

function PTConds = genPTConds(nRuns, subN)
    if (nRuns/4) ~= round(nRuns/4); error('Number of main runs in protocol must be divisible by four!'); end

    % Create a matrix where each column contains two of each performance threshold, to shuffle
    % Note nRuns must be divisible by 4
    PTConds = repmat([1; 2], 2, nRuns/4);
    
    % First block of 4 runs always alternates, with starting difficulty counterbalanced by subject number
    startingRTIdx = mod(subN-1, 2) + 1;
    if startingRTIdx == 2; PTConds(:, 1) = flip(PTConds(:, 1)); end

    % Randomise every other column by shuffling (block of 4 runs)
    for i = 2:size(PTConds, 2); PTConds(:, i) = PTConds(randperm(size(PTConds, 1)), i); end  % shuffle each column

    % Append to participant data struct and write back to file
    PTConds = PTConds(:);  % concat columns into longform and add to struct
end