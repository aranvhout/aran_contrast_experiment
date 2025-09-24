function initialise2AFCTask()
%% INITIALISE FILE VARIABLES
% Load in helper packages from folders
addpath(genpath('helpers'))
beep off
close all
 
% Load initial variables from config file
% g = general settings11666116111111616116161161691
% d = display settings
% t = trial timing settings

% s = stimulus settings
% k = keycode settings
c = config();
[g, d, t2afc, s, pix, k] = deal(c.g, c.d, c.t2afc, c.s, c.pix, c.k);


%% Generate BIDS-compatible filename (automatically, with manual override)
% Initialise the filename templates acc ording to the BIDS standard.
fileHandler = BIDSFileHandler(g.rootSavepath, g.projectName, g.taskName2AFC, g.behSuffix);
if g.showDialogue; fileHandler = fileHandler.initialiseSession(); end  % Launch the new session dialogue


%% Load in 2AFC run table or create for each new participant
runTablePath = fileHandler.genPath(depth=2, suffix='runTable.csv');
if exist(runTablePath, 'file')
    gRunTable = readtable(runTablePath);
else
    gRunTable = gen2AFCRunTable(g.nTrialsInRun2AFC);
    if ~exist(fileparts(runTablePath), 'dir'); mkdir(fileparts(runTablePath)); end
    writetable(gRunTable, runTablePath);
end


%% Assign settings and open the screen
% Assign screen settings
KbName('UnifyKeyNames'); % Provide a consistent mapping of keyCodes to key names on all operating systems
Screen('Preference', 'DefaultFontName', g.displayFont);
Screen('Preference', 'DefaultFontStyle', 1);  % Bold font
Screen('Preference', 'DefaultFontSize', pix.textSize);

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
HideCursor;
ListenChar(2);


%% Show feedback and practice run (before initialising eyetracker)
% try showInstructionsBlock();
% catch instructionError; gracefulQuit(instructionError)
% end


%% Initialise eyetracker (if enabled)
targetOffsetPx = round(s.ETCalibTargetOffset * d.pixPerDeg);  % Offset for calibration targets in pixels
eyetracker = Eyetracker(g.eyetracking, g.bgColor, d.windowID, d.screenDimPx, targetOffsetPx);


%% Initialise each 2AFC run
while fileHandler.trueRunN < max(gRunTable.runN)  
    fileHandler = fileHandler.findNextAvailableRun();
    
    try
        if fileHandler.trueRunN > max(gRunTable.runN); fprintf('Completed all runs specified in run table.'); break; end
        runTable = gRunTable(gRunTable.runN == fileHandler.trueRunN, :);
        run2AFCTask({g, d, t2afc, s, pix, k}, eyetracker, fileHandler, runTable);
    catch expError; gracefulQuit(expError);
    end
end
gracefulQuit();


%% At the end of all runs, we automatically run the analysis script
calculateSigmaFrom2AFC(fileHandler.subN, true, true)


function gracefulQuit(expError)
    % Display any error that was passed
    hasError = exist('expError', 'var') && ~isempty(expError);
    if hasError; disp({expError, expError.message, expError.stack}); end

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
    if ~hasError; return; end
    if isempty(expError.stack); throw(expError)
    else; rethrow(expError); end
end

function showInstructionsBlock()
    % Generate stimuli to use
    % Fixation bullseye stimulus
    windowID = d.windowID;

    % Create the fixation textures
    [fixBb, fixTexture] = createFixation(windowID, pix.fixRad, 3, s.fixTexScaling);
    [~, flashTexture] = createFixation(windowID, pix.fixRad, 1, s.fixTexScaling);
    [~, respFixTexture] = createFixation(windowID, pix.fixRad, 3, s.fixTexScaling, [0, 127]);

    % Gabor opacity mask (textures made on a trial by trial basis)
    gHandler = GaborHandler(pix.stimOuterRad, pix.stimInnerRad, pix.stimFadeRange);

    % Can have the same ref and probe image every time, it's fine
    % We always use 22.5 and an anticlockwise rotation of -7
    refImage = gHandler.imageFromMask(pix.stimSpatialFrequency, 22.5, 0);
    probeImage = gHandler.imageFromMask(pix.stimSpatialFrequency, 15.5, 0);

    % s.stimContrastModulation determines how many full phases the stimulus does in a second. Because we're generating forever, we only really need to generate one of these phases, so 1/s.stimContrastModulation frames.
    durStim = 1/s.stimContrastModulation;
    [relStimFrametimes, nStimFrames] = getRelativeFrames(durStim, d.framerate);  % includes end frame

    stimTextures = {
        gHandler.createTextures(windowID, refImage, relStimFrametimes(1:end-1), s.stimContrast, g.bgColor, s.stimContrastModulation), ...
        gHandler.createTextures(windowID, probeImage, relStimFrametimes(1:end-1), s.stimContrast, g.bgColor, s.stimContrastModulation)
    };

    respDelayTime = 0.5;
    
    % DISPLAY INITIAL FIXATION
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID);
    hasResponded = false;
    while ~hasResponded
        [~, ~, keys] = getKey();
        handleQuit(k.quitKeyCode, keys);
        if isscalar(keys); break; end
    end

    % DISPLAY FIRST STIMULUS
    % First we display the flash 
    Screen('DrawTexture', windowID, flashTexture, [], fixBb);
    Screen('Flip', windowID);
    
    % Present normal fixation dot after flash
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID, GetSecs() + t2afc.durFlash);

    % Wait the right amount of time before the stim would be presented
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID, GetSecs() -(t2afc.onsetFlash-t2afc.durFlash));

    startTime = GetSecs();
    hasResponded = false;
    frameIdx = 1;
    while ~hasResponded
        [~, ~, keys] = getKey();
        handleQuit(k.quitKeyCode, keys);

        % Get response only after delay time
        if (GetSecs - startTime > respDelayTime) && (isscalar(keys)); break; end

        Screen('DrawTexture', windowID, stimTextures{1}(frameIdx))
        Screen('DrawTexture', windowID, fixTexture, [], fixBb);
        Screen('Flip', windowID);
        frameIdx = mod(frameIdx, 30) + 1;
    end

    % DISPLAY SECOND FIXATION
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID);
    startTime = GetSecs();
    hasResponded = false;
    while ~hasResponded
        [~, ~, keys] = getKey();
        handleQuit(k.quitKeyCode, keys);
        if (GetSecs - startTime > respDelayTime) && (isscalar(keys)); break; end
    end

    % DISPLAY SECOND STIMULUS
    % First we display the flash 
    Screen('DrawTexture', windowID, flashTexture, [], fixBb);
    Screen('Flip', windowID);
    
    % Present normal fixation dot after flash
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID, GetSecs() + t2afc.durFlash);

    % Wait the right amount of time before the stim would be presented
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('Flip', windowID, GetSecs() -(t2afc.onsetFlash-t2afc.durFlash));

    startTime = GetSecs();
    hasResponded = false;
    frameIdx = 1;
    while ~hasResponded
        [~, ~, keys] = getKey();
        handleQuit(k.quitKeyCode, keys);

        % Get response only after delay time
        if (GetSecs - startTime > respDelayTime) && (isscalar(keys)); break; end

        Screen('DrawTexture', windowID, stimTextures{2}(frameIdx))
        Screen('DrawTexture', windowID, fixTexture, [], fixBb);
        Screen('Flip', windowID);
        frameIdx = mod(frameIdx, 30) + 1;
    end


end

end