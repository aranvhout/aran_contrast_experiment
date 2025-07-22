% Configuration file listing experimental variables, including for specific machines.
% All paths should be given as relative to the current working directory

function [c] = config()
addpath('helpers')

% --- GENERAL VARIABLES ---
% Path variables
c.g.rootSavepath = "data";              % root save folder for data (BIDS convention used for subfolders)
c.g.projectNameDefault = "selfTesting"; % default project name, used in BIDS filenames
c.g.fit2AFCSuffix = "mleResults.mat";   % suffix for the 2AFC fitted data file

% Trial numbers
c.g.nRuns = 32;                         % number of runs PER PARTICIPANT for the match task
c.g.nTrialsInRun = 18;                  % 18 number of trials per run

c.g.nTrialsInRun2AFC = 32;              % number of trials per run in 2AFC task

% Options when running
c.g.skipSync = 0;                       % whether to skip sync tests (0 = no skip, 1 = skip, 2 = skip and show warning)
c.g.showDialogue = true;                % whether to show a dialogue box for user input (true/false)
c.g.eyetracking = true;                 % whether to use eyetracking (true/false)
c.g.inScanner = false;                  % whether the experiment is run in the fMRI scanner (true/false)
c.g.showIntroScreen = true;             % whether to show intro screen before experiment starts (true/false)
c.g.showIntroStim = true;               % whether to show example reward threshold on the intro screen (true/false)
c.g.showFeedbackScreen = true;          % whether to show feedback screen at the end of the run (true/false)
c.g.saveData = true;                    % whether to save data to file (true/false)
c.g.saveDebug = false;                  % whether to save debug data on force quit (true/false)
c.g.reportConfidence = false;           % whether to report confidence at the end of the trial (true/false)
c.g.overrideRTs = false;                % whether to override RTs with fake data (either false or a vector of RTs)

c.g.onlyFeedback = false;               % if true, skips experiment and shows feedback immediately (true/false)
c.g.genFakeBehavErrors = true;          % if true, generates fake behavioral errors for feedback if onlyFeedback == true(true/false)

% Misc settings
c.g.randSeed = 'shuffle';               % random seed for the experiment. if 'shuffle', will be randomly generated and assigned
c.g.scanFrequency = 1.5;                % 1.5 how often in seconds the scanner pulses
c.g.nResponseRows = 100;                % number of rows in the response matrix (used for logging responses)
c.g.useConfMapA = true;                 % if true, flips the confidence wedge compared to what it would have been (true/false), FIGURE OUT PURPOSE)
c.g.bgColor = 127;                      % screen background color, middle grey at 127.5 (0-255)
c.g.displayFont = 'Verdana';            % font used for displaying text


% --- DISPLAY VARIABLES ---
monitor = Monitors.bhvLab2;             % monitor to use (see Monitors.m for options) (we don't save the enumeration member itself)

% Assigned from Monitors enum
c.d.monitorName = nan;                  % name of the monitor (from Monitors.m)
c.d.screenNumber = nan;                 % screen number of experimental display (from Monitors.m)
c.d.framerate = nan;                    % screen refresh rate (Hz, from Monitors.m)
c.d.screenDimCm = nan;                  % screen dimensions (cm, from Monitors.m)
c.d.screenDimPx = nan;                  % screen dimensions (px, from Monitors.m)
c.d.screenDistCm = nan;                 % distance to screen (cm, from Monitors.m)
c.d.calibrationFilepath = nan;          % calibration file path (from Monitors.m)
c.d.pixPerDeg = nan;                    % pixels per degree (px/deg, from Monitors.m)
c.d.CLUT = nan;                         % gamma-corrected colour lookup table (CLUT) (0-255)
c.d.hardwareCLUT = nan;                 % original lookup table of the monitor (0-255)
c.d = applyOverrides(c.d, monitor);

% Assigned in initialiseTask.m
c.d.windowID = nan;                    % window ID of the experimental display (from Screen.m)
c.d.windowRect = nan;                  % window rectangle of the experimental display (from Screen.m)


% --- TIMING VARIABLES ---
c.t.durTrial = NaN;                     % duration of the trial (s, automated)
c.t.durPreFix = 1.5;                    % 1.5 % duration of fixation before experiment starts (s, once per run)
c.t.durPostFix = 0;                     % duration of fixation after experiment ends (s, once per run)
c.t.durITI = 1.5;                       % 1.5 % duration of inter-trial interval (s)

c.t.onsetFlash = -0.5;                  % onset of stimulus flash cue (s wrt stimulus onset)
c.t.durFlash = 0.1;                     % duration of stimulus flash cue (s)
c.t.durStim = 1.5;                      % 4.5 % duration of stimulus presentation (s)
c.t.durDelay = 6;                       % 6 % duration of delay period before response (s)
c.t.durResp = 4.5;                      % 4.5 % duration of response window (s)
c.t.onsetRespDim = -1;                  % onset of response bar dimming (s wrt response offset)

c.t.durConf = 3;                        % 4.5 % duration of the confidence response window (s)
c.t.onsetConfDim = -1;                  % onset of confidence response dimming (s wrt confidence offset)

% 2AFC task timing variables
c.t2afc.durTrial = NaN;                 % duration of the trial (s, automated)
c.t2afc.durPreFix = 1;                  % 1.5 % duration of fixation before experiment starts (s, once per run) *YD
c.t2afc.durPostFix = 0;                 % duration of fixation after experiment ends (s, once per run)
c.t2afc.durITI = 1;                     % 1.5 % duration of inter-trial interval (s) *YD

c.t2afc.onsetFlash = -0.5;              % onset of stimulus flash cue (s wrt stimulus onset) *YD
c.t2afc.durFlash = 0.1;                 % duration of stimulus flash cue (s)
c.t2afc.durStim = 0.5;                  % 4.5 % duration of stimulus presentation (s) *YD
c.t2afc.durISI = 1;                     % duration of the inter-stimulus interval (s) *YD
c.t2afc.durResp = 1;                    % 4.5 % duration of response window (s)


% --- STIMULUS VARIABLES ---
% LG means that variables are kept the same with Laura Geurts' experiment (and have been checked via the paper)
% Experimental manipulations
c.s.stimContrast = 0.1;                 % stimulus contrast values (0-1) *LG

% Initial pre-run screen parameters
c.s.introStimOrientation = -90;         % orientation of the intro screen hourglass (degrees)
c.s.introHourglassBrightness = 200;     % brightness of the intro screen hourglass (1-255)
c.s.introTextYPos = 0.8;                % relative y position of the text from top of screen (0-1)
c.s.degTextSize = 0.75;                 % default text size (degrees)
c.s.ETCalibTargetOffset = 3;            % offset of the eyetracker calibration targets from the center (degrees)

% Gabor grating stimulus parameters
c.s.stimSpatialFrequency = 1;           % spatial frequency (cycles per degree) *LG
c.s.stimOuterRad = 7.5;                 % outer radius (degrees) *LG
c.s.stimInnerRad = 1.5;                 % inner radius (degrees) *LG
c.s.stimFadeRange = 1;                  % 0.5 *LG % range over which stimulus contrast decreases linearly (degrees)
c.s.stimContrastModulation = 2;         % temporal frequency of the contrast modulation of the stimulus (Hz) *LG

% Fixation stimulus parameters
c.s.fixRad = 0.375;                     % fixation bull's eye radius (degrees) *LG
c.s.fixTexScaling = 2^1;                % graphical scaling factor for the fixation texture

% Response line stimulus parameters
c.s.respContrast = 0.4;                 % contrast (0-1) *LG
c.s.respLineRadius = 1.4;               % radius (not length) of response line (degrees) *LG
c.s.respLineWidth = 0.1;                % width of response line (degrees) *LG
c.s.respInnerRadius = nan;              % inner radius of the response line (degrees, automated)

% Confidence wedge stimulus parameters
c.s.confRad = 1.4;                      % radius of confidence wedge (degrees)
c.s.confMinWidth = 0.1;                 % minimum width of the confidence wedge (degrees)
c.s.confMaxWidth = 0.5;                 % maximum width of the confidence wedge (degrees)
c.s.confSymmetry = 1;                   % 1 for symmetrical size increase (outside / inside of circle) (0/1)
c.s.confContrast = 0.4;                 % contrast of the confidence wedge (0-1)
c.s.confBrightness = 0;                 % brightness of the confidence wedge (0-255)
c.s.confDotBrightness = 255;            % brightness of the confidence dot (0-255)
c.s.confLum = nan;                      % luminance of the confidence wedge (0-255, automated)

% Confidence dot stimulus parameters
c.s.confDotRad = 0.1/2;                 % radius of the confidence dot (degrees)
c.s.confDotLum = nan;                   % luminance of the confidence dot (0-255, automated)

% --- KEYCODE VARIABLES ---
c.k.quitKeyCode = 27;                    % Keycode to quit the experiment (usually esc)
c.k.leftKeyCode = 37;                   % Keycode for 'rotate left' (usually left arrow)
c.k.rightKeyCode = 39;                  % Keycode for 'rotate right' (usually right arrow)




% --- APPLY MACHINE-SPECIFIC OVERRIDES --- 
c.g.computerName = string(java.net.InetAddress.getLocalHost().getHostName());
machineConfigs = genMachineConfigs();
if isKey(machineConfigs, c.g.computerName); c = applyOverrides(c, machineConfigs(c.g.computerName)); end



% --- AUTOMATICALLY GENERATED VARIABLES (may rely on machine overrides) --- 
c.d.pixTextSize = round(c.s.degTextSize * c.d.pixPerDeg);
if c.g.skipSync > 0; Screen('Preference', 'SkipSyncTests', c.g.skipSync); end

% Set confidence luminance values
c.s.confLum = calcLum(c.s.confContrast, c.s.confBrightness, c.g.bgColor);
c.s.confDotLum = calcLum(c.s.confContrast, c.s.confDotBrightness, c.g.bgColor);

% respInnerRadius set to diagonal of fixation bounding box from 0
c.s.respInnerRadius = hypot(c.s.fixRad*2, c.s.fixRad*2) / 2;

% Generate trial duration
c.t.durTrial = c.t.durStim + c.t.durDelay + c.t.durResp + c.t.durITI;
if c.g.reportConfidence; c.t.durTrial = (c.t.durTrial + c.t.durConf); end

% Generate 2AFC trial duration
c.t2afc.durTrial = 2*c.t2afc.durStim + c.t2afc.durISI + c.t2afc.durResp + c.t2afc.durITI;

% Finally we set RNG (and reassign seed if random) using twister algorithm
rng(c.g.randSeed, 'twister'); c.g.RandSeed = rng().Seed;
end


function machineConfigs = genMachineConfigs()
    % --- MACHINE-SPECIFIC OVERRIDES  ---
    % Rio home PC (DESKTOP-PKES4IQ)
    rh.g.skipSync = 2;
    
    % DCCN Laptop (DCCNLPT185)
    dccn.g.skipSync = 2;
    dccn.t.durStim = 3;                      % 4.5 % duration of stimulus presentation (s)
    dccn.t.durDelay = 3;                       % 6 % duration of delay period before response (s)
    dccn.t.durResp = 3;                      % 4.5 % duration of response window (s)
    dccn.g.scanFrequency = 0.1;
    dccn.t.durITI = 1;
    dccn.g.eyetracking = false;  % disable eyetracking on DCCN laptop

    % Rembrandt Linux PC (viscomp-GL502VMK)
    rembrandt.k.quitKeyCode = 10;
    rembrandt.k.leftKeyCode = 114;
    rembrandt.k.rightKeyCode = 115;

    % Prisma test machine (name unknown)
    prisma.k.leftKeyCode = 35;
    prisma.k.rightKeyCode = 30;
    prisma.t.durPreFix = 4.5;
    prisma.t.durPostFix = 15;
    
    % Define machine conf
    machineConfigs = containers.Map();
    machineConfigs('DESKTOP-PKES4IQ') = rh;
    machineConfigs('prisma') = prisma;
    machineConfigs('DCCNLPT185') = dccn;
    machineConfigs('viscomp-GL502VMK') = rembrandt;
end

% --- HELPER FUNCTIONS ---
function [c] = applyOverrides(c, machineSettings)
    fields = fieldnames(machineSettings);
    for i = 1:numel(fields)
        fieldName = fields{i};
        if ~isfield(c, fieldName); error(['Machine-specific field ', fieldName ' does not exist in default config.']); end
        if isstruct(machineSettings.(fieldName)) && ~isstruct(c.(fieldName)); error(['Trying to assign machine-specific struct ', fieldName, ' to non-struct default value.']); end

        % If the field is a struct in both machineSettings and c, recursively apply overrides
        if isstruct(machineSettings.(fieldName))
            c.(fieldName) = applyOverrides(c.(fieldName), machineSettings.(fieldName));
        else
            c.(fieldName) = machineSettings.(fieldName);
        end
    end
end

