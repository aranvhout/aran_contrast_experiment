function initialiseSession(subN, sesN)
%% SET TASK PARAMETERS AND CALL FUNCTION TO START THE TASK ITSELF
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
[g, d, t, s, pix, k, conf] = deal(c.g, c.d, c.t, c.s, c.pix, c.k, c.conf);

% If in scanner, check if trial duration is valid according to the T.R. If not, return
if g.inScanner && mod(t.durTrial, g.scanFrequency)
    errordlg(sprintf('Trial duration (%3.2f s) MUST be an integer multiple of TR length (%3.2f s)', t.durTrial, g.scanFrequency), 'Timing Error')
    return;
end 


%% Generate BIDS-compatible filename and show dialogue (automatically, with manual override)
% Initialise the filename templates according to the BIDS standard.
fileHandler = BIDSFHRevised( ...
    rootFolder = g.rootSavepath, ...
    projectName = g.projectName, ...
    taskName = g.taskNameMatch, ...
    defaultSuffix = g.behSuffix, ...
    subN = subN, ...
    sesN = sesN ...
);
% if g.showDialogue && ~g.onlyFeedback; fileHandler = fileHandler.initialiseSession(); end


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
targetOffsetPx = round(s.ETCalibTargetOffset * d.pixPerDeg);  % Offset for calibration targets in pixels
eyetracker = Eyetracker(g.eyetracking, g.bgColor, d.windowID, d.screenDimPx, targetOffsetPx);


%% Read in the participant data .json file if it exists
% Read pp data into memory, or else define as struct
participantPath = fileHandler.genPath(depth=2, suffix="participant.json");
ppDataStruct = jsonStruct(participantPath);  % initialise participant data struct


%% Populate the participant .json file
% The current protocol has one behavioral session, then 3 fMRI sessions withn 12 runs and 2 localisers each, along with a practice at the start
% Add the protocol to the participant data struct if it does not exist
% PROTOCOL FORMAT: 0 = practice run, 1 = main run, 2 = functional localiser run
% TODO move this all into config
if ~isfield(ppDataStruct.data, 'protocol')
    ppDataStruct.data.protocol = {
        [0, 0, 0, 0, 0, 0, 0, 0], ...
        [0, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1], ...
        [0, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1], ...
        [0, 2, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1] ...
    };

    ppDataStruct.data.runCounts = ones(1, 4);  % number of runs completed in each session
    ppDataStruct.data.easeConds = [2, 0.5];  % multipliers for the response threshold relative to sigma, for the easy and difficult conditions

    ppDataStruct.write();  % write back to file
end

% TODO put logic into a helder function to generate the randomised trials
% Add randomised run table if it does not exist
if ~isfield(ppDataStruct.data, 'PTConds')
    % Create a matrix where each column contains two of each performance threshold, to shuffle
    % Note nRuns must be divisible by 4
    PTConds = repmat([1; 2], 2, g.nRuns/4);
    
    % First block of 4 runs always alternates, with starting difficulty counterbalanced by subject number
    startingRTIdx = mod(fileHandler.subN-1, 2) + 1;
    if startingRTIdx == 2; PTConds(:, 1) = flip(PTConds(:, 1)); end

    % Randomise every other column by shuffling (block of 4 runs)
    for i = 2:size(PTConds, 2); PTConds(:, i) = PTConds(randperm(size(PTConds, 1)), i); end  % shuffle each column

    % Append to participant data struct and write back to file
    ppDataStruct.data.PTConds = PTConds(:);  % concat columns into longform and add to struct
    ppDataStruct.write();  % write back to file
end

% If sigmaResponse does not exist, warn and set a default value here for now
% TODO implement proper logic to extract this
if ~isfield(ppDataStruct.data, 'sigmaResponse')
    warning('No sigmaResponse value found in participant data. Setting to default value of 5.');
    ppDataStruct.data.sigmaResponse = 5;  % default value
    ppDataStruct.write();
end


%% Initialise stimuli that only need to be generated once
stimuli = struct();
[stimuli.fix.BB, stimuli.fix.texture] = createFixation(d.windowID, pix.fixRad, 3, s.fixTexScaling);
stimuli.gabor = GaborHandler(pix.stimOuterRad, pix.stimInnerRad, pix.stimFadeRange);
% TODO add response bar?


%% Initialise each match run in the seession
% Change this to use variables in ppData struct?
while ppDataStruct.data.runCounts(sesN) <= length(ppDataStruct.data.protocol{sesN})  
    fileHandler.runN = ppDataStruct.data.runCounts(sesN);  % update the run number in the file handler
    runType = ppDataStruct.data.protocol{sesN}(ppDataStruct.data.runCounts(sesN));  % get the type of run to be performed

    configs = {g, d, t, s, pix, k, conf};  % pack configs into cell for easy passing

    try
        % Handle practice match run
        if runType == 0
            runMatchTask(configs, eyetracker, fileHandler);  % don't pass performance thresholds

        % Handle performance threshold run
        elseif runType == 1
            % TODO figure out how to set the reward conditions - for now just use 0.5 and 2
            % Generate the two reward conditions for this run
            PTCond = ppDataStruct.data.PTConds(fileHandler.trueRunN);  % Get the RT condition for this run, easy or difficult
            PTRun = ppDataStruct.data.easeConds(PTCond);  % Get the multiplier for this run
            if PTCond == 1; PTName = "Easy"; else; PTName = "Difficult"; end

            runMatchTask(configs, eyetracker, fileHandler, PTRun, PTName);

        % Handle functional localiser run
        elseif runType == 2
            runFunctionalLocaliser( ...
                stimuli = stimuli, ...
                windowID = d.windowID, ...
                pixelsPerDegree = d.pixPerDeg, ...
                responseKey = d.clockwiseKey, ...
                quitKeyCode = k.quitKeyCode, ...
                savePath = funcLocFilepath ...
            );
        end

    % Catch errors and gracefully quit
    catch expError
        gracefulQuit(d, eyetracker, expError);
        return;
    end

    % Increment run counts to file each time a run is completed
    ppDataStruct.runCounts(sesN) = ppDataStruct.runCounts(sesN) + 1;  % increment the run count for this session
    ppDataStruct.write();  % write back to file in case of crash
end

end