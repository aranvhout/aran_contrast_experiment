% Configuration file listing experimental variables, including for specific machines.
% All paths should be given as relative to the current working directory

function [c] = config()
addpath('helpers')

% --- GENERAL VARIABLES ---
% Path variables
c.g.rootSavepath = "data";  % Root save folder for data (BIDS for children)
c.g.projectNameDefault = "effortPilot";  % Default project name for BIDS data

% Options when running
c.g.showDialogue = false;  % Whether to open the initial dialogue
c.g.skipSync = 0;
c.g.eyetracking = false;
c.g.inScanner = false;
c.g.reportConfidence = false;
c.g.skipInitialPress = true;
% TODO randseed not setting?
c.g.randSeed = true;  % random seed for the experiment. if true, randomly generated each time.
c.g.useConfMapA = true;  % flips the confidence wedge compared to what it would have been. However, because it is also randomly flipped during the experiment, I have no idea what the purpose of this is. I think a different side is specified as high confidence?
c.g.scanFrequency = 0.1;  % 1.5 How often in seconds the scanner pulses
c.g.saveDebug = true;  % Whether to save all data on force quit
c.g.nResponseRows = 100;  % Number of rows in the response matrix (for logging)

% Trial numbers
c.g.nSessions = 1;          % Number of sessions per participant
c.g.nRuns = 20;              % Number of runs per session
c.g.nTrials = 2;            %20;  % Number of trials per run

% --- DISPLAY VARIABLES ---
% Most of these should really be overwritten for every monitor
c.d.screenNumber = 2;
c.d.framerate = 60;
c.d.screenWidthCm = 60;
c.d.screenHeightCm = 40;
c.d.pixPerDeg = 30;
c.d.calibrationFilepath = "";
c.d.bgColor = 127;  % Set background color to grey
c.d.font = 'Verdana';
c.d.degTextSize = 0.75;


% --- TIMING VARIABLES ---
c.t.durTrial = NaN;     % Duration of the trial (seconds, calculated later)
c.t.durPreFix = 0;    % 1.5 Duration of pre-fixation, once per experiment (seconds)
c.t.durPostFix = 0;
c.t.durITI = 0;       % 1.5 Duration of inter-trial interval (seconds)

c.t.durCue = 0.1;       % Duration of stimulus cue
c.t.durStim = 0.1;        % 4.5? Duration of stimulus presentation (seconds)
c.t.durFix = 0;         % 6 % Duration of fixation/decoding window (seconds) - SET TO 2 SOMEWHERE
c.t.durResp = 0;        % 4.5 % Duration of match response window (seconds)
c.t.durConf = 3;      % 4.5 % Duration of the confidence response window (seconds)

c.t.onsetCue = -0.5;    % Onset of stimulus cue (seconds before trial onset)
c.t.onsetDim = -1;      % Onset of resp stimulus dimming (wrt end of response)
c.t.onsetConfDim = -1;  % Onset of confidence response dimming (wrt end of conf. response)


% --- STIMULUS VARIABLES ---
% Gabor grating stimulus parameters
c.s.stimSpatialFrequency = 1;  % Spatial frequency (cycles per degree)
c.s.stimOuterRad = 7.5;  % Outer radius (degrees)
c.s.stimInnerRad = 1.5;  % Inner radius (degrees)
c.s.stimFadeRange = 0.5;  % Range over which stimulus contrast decreases linearly (degrees)
c.s.stimContrast = 0.1;  % Stimulus contrast (0-1)
c.s.stimMeanBrightness = c.d.bgColor;  % Mean stimulus brightness (0-255)
c.s.stimAmplitude = c.s.stimMeanBrightness * c.s.stimContrast;  % Max change in brightness from min to max (0-255)
c.s.stimContrastModulation = 2;  % Temporal frequency of the contrast modulation of the stimulus (Hz)

% Fixation stimulus parameters
c.s.fixRad = 0.75/2;  % Fixation bull's eye radius (degrees)
c.s.fixTexScaling = 2^1;  % Graphical scaling factor for the fixation texture

% Response line stimulus parameters
c.s.respContrast = 0.4;  % Contrast (0-1)
c.s.respLineRadius = 1.4;  % Line radius (degrees)
c.s.respLineWidth = 0.08;  % Line width (degrees)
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
c.g.computerName = getenv('COMPUTERNAME');
machineConfigs = genMachineConfigs();
if isKey(machineConfigs, c.g.computerName); c = applyOverrides(c, machineConfigs(c.g.computerName)); end

% --- AUTOMATICALLY GENERATED VARIABLES (may rely on machine overrides) --- 
c.d.pixTextSize = round(c.d.degTextSize * c.d.pixPerDeg);
if c.g.skipSync > 0; Screen('Preference', 'SkipSyncTests', c.g.skipSync); end

% respInnerRadius set to diagonal of fixation bounding box from 0
fixDiam = c.s.fixRad*2;
c.s.respInnerRadius = hypot(fixDiam, fixDiam) / 2;

% Generate trial duration
c.t.durTrial = c.t.durStim + c.t.durFix + c.t.durResp + c.t.durITI;
if c.g.reportConfidence; c.t.durTrial = (c.t.durTrial + c.t.durConf); end

% Finally we set RNG (and reassign seed if random) using twister algorithm
if c.g.randSeed == true; rng('shuffle', 'twister'); c.g.RandSeed = rng(1).Seed;
else; rng(c.g.randSeed, 'twister'); end
end


function machineConfigs = genMachineConfigs()
    % --- MACHINE-SPECIFIC OVERRIDES  ---
    % Rio home PC (DESKTOP-PKES4IQ)
    rh.g.eyetracking = false;
    rh.g.skipSync = 2;
    rh.d.framerate = 120;
    rh.d.screenNumber = 2;
    
    % DCCN Laptop (DCCNLPT185)
    dccn.g.eyetracking = false;
    dccn.g.skipSync = 2;
    dccn.d.screenNumber = 1;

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