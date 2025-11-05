function initialiseMatchTask(isPractice)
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
fileHandler = BIDSFileHandler(g.rootSavepath, g.projectName, g.taskNameMatch, g.behSuffix);
if g.showDialogue && ~g.onlyFeedback; fileHandler = fileHandler.initialiseSession(); end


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


%% OPTIONALLY display feedback directly (for debugging purposes)
if g.onlyFeedback
    % Example subject, sub, run
    fileHandler.subN = 1;
    fileHandler.sesN = 2;
    fileHandler.runN = 6;

    % Generate feedback screen with previous data
    try
        figImage = generateFeedback(d.screenDimPx, fileHandler, pix.textSize);

        figTexture = Screen('MakeTexture', d.windowID, figImage);
        Screen('DrawTexture', d.windowID, figTexture, [], [0 0 d.screenDimPx]);
        Screen('Flip', d.windowID);
    catch feedbackError; gracefulQuit(d, [], feedbackError);
    end

    while true
        [~, ~, keys] = getKey();
        if isscalar(keys) && keys == k.quitKeyCode; break; end
    end
    gracefulQuit(d);
    return
end


%% Read in the participant data .json file if it exists
% Read pp data into memory, or else define as struct
participantPath = fileHandler.genPath(depth=2, suffix="participant.json");
ppDataStruct = jsonStruct(participantPath);  % initialise participant data struct


%% Initialise eyetracker (if enabled)
targetOffsetPx = round(s.ETCalibTargetOffset * d.pixPerDeg);  % Offset for calibration targets in pixels
eyetracker = Eyetracker(g.eyetracking, g.bgColor, d.windowID, d.screenDimPx, targetOffsetPx);


%% Extract response threshold information from the practice task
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

% If sigmaResponse does not exist, warn and set a deafult value here for now
% TODO implement proper logic to extract this
if ~isfield(ppDataStruct.data, 'sigmaResponse')
    warning('No sigmaResponse value found in participant data. Setting to default value of 5.');
    ppDataStruct.data.sigmaResponse = 5;  % default value
    ppDataStruct.write();
end



% Generate a run table handling the reward thresholds for each run
% Have blocks of 4 (with 2 of each reward threshold) but randomise the order of runs within blocks
if isnumeric(g.RToverride)  % skip loop if we have an RT override
elseif isfile(participantPath)
    runTable = readtable(runTablePath);
else
    % If the run table does not exist, we generate it from the 2AFC results
    filepath = fileHandler.genPath(depth=2, taskName=g.taskName2AFC, suffix=g.fit2AFCSuffix);
    disp(filepath)
    if ~exist(filepath, 'file')
        compError = MException('MyComponent:NoRunTable', 'Run table does not exist and no override provided. Please run the 2AFC task first.');
        gracefulQuit(d, eyetracker, compError)
    end
    responseSigma = load(filepath, 'sigma').sigma;

    % Infer internal sigma from the 2AFC results and add to ppData
    internalSigma = responseSigma / sqrt(2);
    ppData.sigmaVal = internalSigma;

    % Write back ppData to the participant .json file
    fid = fopen(participantPath, 'w');
    fwrite(fid, jsonencode(ppData), 'char');
    fclose(fid);

    % NOW WE JUST SAVE THE CONDITIONS DIRECTLY
    runTable = table();
    runTable.runN = (1:g.nRuns)';
    
    % Create a matrix where each column contains two of each reward threshold, to shuffle
    % Note nRuns must be divisible by 4
    PTConds = repmat([1; 2], 2, g.nRuns/4);
    
    % First block of 4 runs always alternates, with starting difficulty counterbalanced by subject number
    startingRTIdx = mod(fileHandler.subN-1, 2) + 1;
    if startingRTIdx == 2; PTConds(:, 1) = flip(PTConds(:, 1)); end

    % Randomise every other column by shuffling (block of 4 runs)
    for i = 2:size(PTConds, 2); PTConds(:, i) = PTConds(randperm(size(PTConds, 1)), i); end  % shuffle each column

    runTable.RTCondition = PTConds(:);  % concat columns into longform

    % Write run table to file
    if ~exist(fileparts(runTablePath), 'dir'); mkdir(fileparts(runTablePath)); end
    writetable(runTable, runTablePath);
end


%% Initialise each match run
while fileHandler.trueRunN < max(g.nRuns)  
    fileHandler = fileHandler.findNextAvailableRun();

    try
        % Get reward threshold for this run
        if g.RToverride
            RT = g.RToverride;
            RTVal = "Override";
        else
            
            RTCond = runTable.RTCondition(runTable.runN == fileHandler.trueRunN);
            alpha0s = [1/sqrt(6), 1];  % Easy, difficult
            alpha0 = alpha0s(RTCond);  % Index at the given value

            % self.r_t = avg_sigma_0 / avg_alpha_0
            RT = ppData.sigmaVal / alpha0; 

            % Multiply to make it easier (>1) or harder (<1) if needed
            RT = RT * ppData.RTMultiplier;

            if RTCond == 1; RTVal = "Easy";
            else; RTVal = "Difficult";
            end
            
            disp(ppData.RTMultiplier)
            disp(RT)
            if (RT < 0) || (RT > 90); error('Illegal value for reward threshold: %s', mat2str(RT)); end
        end

        runMatchTask({g, d, t, s, pix, k, conf}, eyetracker, fileHandler, RT, RTVal, fileHandler.trueRunN);
    catch expError
        gracefulQuit(d, eyetracker, expError);
        return;
    end
end

end