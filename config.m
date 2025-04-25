% Configuration file listing experimental variables, including for specific machines.
% All paths should be given as relative to the current working directory

function [c] = config()
addpath('helpers')

% --- GENERAL VARIABLES ---
% Path variables
c.g.rootSavepath = "data";  % Root save folder for data (BIDS for children)
c.g.projectNameDefault = "effortPilot";  % Default project name for BIDS data

% Trial numbers
c.g.nSessions = 1;           % Number of sessions per participant
c.g.nRuns = 20;              % Number of runs per session
c.g.nTrials = 2;            % Number of trials per run

% Options when running
c.g.showDialogue = false;  % Whether to open the initial dialogue
c.g.skipSync = 0;
c.g.eyetracking = false;
c.g.inScanner = false;
c.g.reportConfidence = false;
c.g.showIntroScreen = true;
c.g.showIntroStim = true;  % Show example reward threshold on the intro screen
c.g.showFeedbackScreen = true;
c.g.onlyFeedback = false;  % Skip the actual experiment and just show feedback screen for runs so far
c.g.saveData = true;  % Whether to save data to file

% Misc settings
c.g.randSeed = 'shuffle';  % random seed for the experiment. if 'shuffle', will be randomly generated and assigned
c.g.scanFrequency = 1.5;  % 1.5 How often in seconds the scanner pulses
c.g.saveDebug = true;  % Whether to save all data on force quit
c.g.nResponseRows = 100;  % Number of rows in the response matrix (for logging)
c.g.useConfMapA = true;  % flips the confidence wedge compared to what it would have been. However, because it is also randomly flipped during the experiment, I have no idea what the purpose of this is. I think a different side is specified as high confidence?


% --- DISPLAY VARIABLES ---
% Most of these should really be overwritten for every monitor
c.d.screenNumber = max(Screen('Screens'));
c.d.screenNumber = 1;  % TODO FIX THIS 
c.d.CLUT = nan;
c.d.hardwareCLUT = nan;
c.d.monitor = Monitors.officeRight;
c.d.bgColor = 127;  % Set background color to grey
c.d.font = 'Verdana';
c.d.degTextSize = 0.75;


% TODO make this nice lol
[c.d.framerate, c.d.screenWidthCm, c.d.screenHeightCm, c.d.pixPerDeg, c.d.calibrationFilepath] = deal(c.d.monitor.framerate, c.d.monitor.screenDimCm, c.d.monitor.screenDimPx, c.d.monitor.pixPerDeg, c.d.monitor.calibrationFilepath);


% --- TIMING VARIABLES ---
% 'Onset' variables are wrt the event afterwards (hence negative numbers)
c.t.durTrial = NaN;     % Duration of the trial
c.t.durPreFix = 1.5;      % 1.5 % [ONE TIME] Duration of fixation before experiment starts
c.t.durPostFix = 0;     % [ONE TIME] Duration of fixation after experiment ends
c.t.durITI = 1.5;        % 1.5 % Duration of inter-trial interval

c.t.durFlash = 0.1;     % Duration of stimulus flash cue
c.t.onsetFlash = -0.5;  % Onset of stimulus flash cue, relative to trial onset
c.t.durStim = 4.5;        % 4.5 % Duration of stimulus presentation
c.t.durDelay = 6;       % 6 % Duration of delay period before response
c.t.durResp = 4.5;        % 4.5 % Duration of response window
c.t.onsetRespDim = -1;  % Onset of response stimulus dimming, relative to response offset
c.t.durConf = 3;        % 4.5 % Duration of the confidence response window
c.t.onsetConfDim = -1;  % Onset of confidence response dimming, relative to confidence offset


% --- STIMULUS VARIABLES ---
% Experimentally manipulated stimulus parameters
c.s.stimContrast = [0.1, 0.2];  % Stimulus contrast values (0-1). INTERLEAVED
c.s.rewardThreshold = [5, 10];  % Reward threshold values in degreees (0-90). BLOCKED

% Initial pre-run screen parameters
c.s.introStimContrast = 0.1;  % Contrast of the example Gabor grating (0-1)
c.s.introStimOrientation = -90;  % Orientation of the example Gabor grating (degrees)
c.s.introHourglassAlpha = 0.5;
c.s.introHourglassBrightness = 200;  % 1-255
c.s.introTextYPos = 0.7; % Relative y position of the text (0-1, 0 is top of screen)

% Gabor grating stimulus parameters
c.s.stimSpatialFrequency = 1;  % Spatial frequency (cycles per degree)
c.s.stimOuterRad = 7.5;  % Outer radius (degrees)
c.s.stimInnerRad = 1.5;  % Inner radius (degrees)
c.s.stimFadeRange = 1;  % 0.5 % Range over which stimulus contrast decreases linearly (degrees)
c.s.stimMeanBrightness = c.d.bgColor;  % Mean stimulus brightness (0-255)
c.s.stimContrastModulation = 2;  % Temporal frequency of the contrast modulation of the stimulus (Hz)

% Fixation stimulus parameters
c.s.fixRad = 0.75/2;  % Fixation bull's eye radius (degrees)
c.s.fixTexScaling = 2^1;  % Graphical scaling factor for the fixation texture

% Response line stimulus parameters
c.s.respContrast = 0.4;  % Contrast (0-1)
c.s.respLineRadius = 1.4;  % Line radius (degrees)
c.s.respLineWidth = 0.1;  % Line width (degrees)
c.s.respInnerRadius = NaN; % Inner radius of the response line (degrees, automated)

% Confidence wedge stimulus parameters
c.s.confRad = 1.4;  % Radius of confidence wedge (degrees)
c.s.confMinWidth = 0.1;  % Minimum width of the confidence wedge (degrees)
c.s.confMaxWidth = 0.5;  % Maximum width of the confidence wedge (degrees)
c.s.confSymmetry = 1;  % 1 for symmetrical size increase (outside / inside of circle) (0-1)
c.s.confContrast = 0.4;  % Contrast of the confidence wedge (0-1)
c.s.confBrightness = 0;  % Brightness of the confidence wedge (0-255)
c.s.confDotBrightness = 255;  % Brightness of the confidence dot (0-255)
c.s.confLum = calcLum(c.s.confContrast, c.s.confBrightness, c.d.bgColor);  % Luminance of the confidence wedge (0-255)

% Confidence dot stimulus parameters
c.s.confDotRad = 0.1/2;  % Radius of the confidence dot (degrees)
c.s.confDotLum = calcLum(c.s.confContrast, c.s.confDotBrightness, c.d.bgColor);  % Luminance of the confidence dot (0-255)


% --- KEYCODE VARIABLES ---
c.k.escKeyCode = 27;  % Key to quit the experiment
c.k.leftKeyCode = 37;  % Key for 'rotate left' - F on most keyboards
c.k.rightKeyCode = 39;  % Key for 'rotate right' - J on most keyboards


% --- APPLY MACHINE-SPECIFIC OVERRIDES --- 
c.g.computerName = string(java.net.InetAddress.getLocalHost().getHostName());
machineConfigs = genMachineConfigs();
if isKey(machineConfigs, c.g.computerName); c = applyOverrides(c, machineConfigs(c.g.computerName)); end


% --- AUTOMATICALLY GENERATED VARIABLES (may rely on machine overrides) --- 
c.d.pixTextSize = round(c.d.degTextSize * c.d.pixPerDeg);
if c.g.skipSync > 0; Screen('Preference', 'SkipSyncTests', c.g.skipSync); end

% respInnerRadius set to diagonal of fixation bounding box from 0
c.s.respInnerRadius = hypot(c.s.fixRad*2, c.s.fixRad*2) / 2;

% Generate trial duration
c.t.durTrial = c.t.durStim + c.t.durDelay + c.t.durResp + c.t.durITI;
if c.g.reportConfidence; c.t.durTrial = (c.t.durTrial + c.t.durConf); end

% Finally we set RNG (and reassign seed if random) using twister algorithm
rng(c.g.randSeed, 'twister'); c.g.RandSeed = rng().Seed;
end


function machineConfigs = genMachineConfigs()
    % --- MACHINE-SPECIFIC OVERRIDES  ---
    % Rio home PC (DESKTOP-PKES4IQ)
    rh.g.eyetracking = false;
    rh.g.skipSync = 2;
    rh.d.framerate = 120;
    
    % DCCN Laptop (DCCNLPT185)
    dccn.g.skipSync = 2;

    % Rembrandt Linux PC
    rembrandt.d.framerate = 60;  % TEST THIS
    rembrandt.d.screenWidthCm = 34.5;
    rembrandt.d.screenHeightCm = 19.5;
    rembrandt.d.pixPerDeg = 30;  % CHANGE THIS
    rembrandt.k.escKeyCode = 10;
    rembrandt.k.leftKeyCode = 84;
    rembrandt.k.rightKeyCode = 86;
    rembrandt.d.calibrationFilepath = "25.04.14-Frida-bhvlab2.mat";

    % Prisma test machine (NOT SURE ABOUT NAME)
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

