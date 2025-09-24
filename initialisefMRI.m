% Load each run according to the protocol.
% Just have a runs list, have a .json file that loops through, and then call scripts according to the run 
% Either practice, funcLocaliser, or matchTask

function initialisefMRI()
%% SET TASK PARAMETERS AND CALL FUNCTION TO START THE TASK ITSELF
% Load in helper packages from folders
addpath(genpath('helpers'))
beep off  % turn off annoying MATLAB error noise
close all

% Load initial variables from config file
% g = general settings
% d = display settings
% t = trial timing settings
% s = stimulus settings
% pix = pixel values (derived from degree settings)
% k = keycode settings
% conf = confidence settings
c = config();
[g, d, t, s, pix, k, conf] = deal(c.g, c.d, c.t, c.s, c.pix, c.k, c.conf);


%% Confirm valid trial duration according to TR
if mod(t.durTrial, g.scanFrequency)
    errordlg(sprintf('Trial duration (%3.2f s) MUST be an integer multiple of TR length (%3.2f s)', t.durTrial, g.scanFrequency), 'Timing Error')
    return;
end 


%% Generate BIDS-compatible filename (automatically, with manual override)
% Initialise the filename templates according to the BIDS standard.
% This includes a filehandler for the match task and for the functional localiser (no practice for now...)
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
HideCursor;  % TODO doesn't currently work I think? 
ListenChar(2);


%% OPTIONALLY display feedback directly (for debugging purposes)
% if g.onlyFeedback
%     % Example subject, sub, run
%     fileHandler.subN = 1;
%     fileHandler.sesN = 2;
%     fileHandler.runN = 6;

%     % Show feedback with fake data
%     try
%         figImage = generateFeedback(d.screenDimPx, fileHandler, pix.textSize);

%         figTexture = Screen('MakeTexture', d.windowID, figImage);
%         Screen('DrawTexture', d.windowID, figTexture, [], [0 0 d.screenDimPx]);
%         Screen('Flip', d.windowID);

%     catch feedbackError; gracefulQuit(feedbackError);
%     end

%     while true
%         [~, ~, keys] = getKey();
%         if isscalar(keys) && keys == k.quitKeyCode; break; end
%     end
%     gracefulQuit();
%     return
% end


%% Read in the pp data .json file if it exists
% Read pp data into memory, or else define as struct
participantPath = fileHandler.genPath(depth=2, suffix="participant.json");
if isfile(participantPath)
    fid = fopen(participantPath,'r');
    raw = fread(fid, inf, '*char')';
    fclose(fid);
    ppData = jsondecode(raw);
else
    ppData = struct();
    ppData.RTMultiplier = 1;  % Default value
end


%% Initialise eyetracker (if enabled)
targetOffsetPx = round(s.ETCalibTargetOffset * d.pixPerDeg);  % Offset for calibration targets in pixels
eyetracker = Eyetracker(g.eyetracking, g.bgColor, d.windowID, d.screenDimPx, targetOffsetPx);


%% Figure out which reward thresholds to use from the 2AFC analysis
% Generate a run table handling the reward thresholds for each run
% Have blocks of 4 (with 2 of each reward threshold) but randomise the order of runs within blocks
runTablePath = fileHandler.genPath(depth=2, suffix='runTable.csv');

if isnumeric(g.RToverride)  % skip loop if we have an RT override
elseif isfile(runTablePath) && isfile(participantPath)
    gRunTable = readtable(runTablePath);
else
    % If the run table does not exist, we generate it from the 2AFC results
    filepath = fileHandler.genPath(depth=2, taskName=g.taskName2AFC, suffix=g.fit2AFCSuffix);
    disp(filepath)
    if ~exist(filepath, 'file'); gracefulQuit(MException('MyComponent:NoRunTable', 'Run table does not exist and no override provided. Please run the 2AFC task first.')); end
    responseSigma = load(filepath, 'sigma').sigma;

    % Infer internal sigma from the 2AFC results and add to ppData
    internalSigma = responseSigma / sqrt(2);
    ppData.sigmaVal = internalSigma;

    % Write back ppData to the participant .json file
    fid = fopen(participantPath, 'w');
    fwrite(fid, jsonencode(ppData), 'char');
    fclose(fid);

    % NOW WE JUST SAVE THE CONDITIONS DIRECTLY
    gRunTable = table();
    gRunTable.runN = (1:g.nRuns)';
    
    % Create a matrix where each column contains two of each reward threshold, to shuffle
    % Note nRuns must be divisible by 4
    RTConditions = repmat([1; 2], 2, g.nRuns/4);
    
    % First block of 4 runs always alternates, with starting difficulty counterbalanced by subject number
    startingRTIdx = mod(fileHandler.subN-1, 2) + 1;
    if startingRTIdx == 2; RTConditions(:, 1) = flip(RTConditions(:, 1)); end

    % Randomise every other column by shuffling (block of 4 runs)
    for i = 2:size(RTConditions, 2); RTConditions(:, i) = RTConditions(randperm(size(RTConditions, 1)), i); end  % shuffle each column

    gRunTable.RTCondition = RTConditions(:);  % concat columns into longform

    % Write run table to file
    if ~exist(fileparts(runTablePath), 'dir'); mkdir(fileparts(runTablePath)); end
    writetable(gRunTable, runTablePath);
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
            
            RTCond = gRunTable.RTCondition(gRunTable.runN == fileHandler.trueRunN);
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
        gracefulQuit(expError);
        return;
    end
end

function gracefulQuit(expError)
    % Reload the original lookup table
    try
        if ~isnan(d.hardwareCLUT); Screen('LoadCLUT', d.windowID, d.hardwareCLUT); end
    catch lookupError; disp('Error when reloading original CLUT!')
    end

    % Abort eyetracking session if running
    if exist('eyetracker','var'); eyetracker.shutdown(); end

    % Reset settings
    ShowCursor;
    Screen('Close'); Screen('CloseAll');
    if g.saveDebug; saveInFolder(fileHandler.genPath(suffix='debug.mat')); end
    ListenChar; ListenChar(0);

    % Rethrow any error that occurred
    hasError = exist('expError', 'var') && ~isempty(expError);
    if ~hasError; return; end

    % Special case for user abort errors
    if strcmp(expError.identifier, 'exp:userabort'); fprintf('\nExperimented aborted by user.\n'); return; end
    
    % Handle errors passed as arguments differently
    if isempty(expError.stack); throw(expError)
    else; rethrow(expError); end
end

end