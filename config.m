% Configuration file listing experimental variables, including for specific machines.
% All paths should be given as relative to the current working directory
function [c] = config()
addpath('helpers')

% --- GENERAL VARIABLES ---
% Monitor: [bhvLab2, officeRight, rioHome, dummyScanner]
% New monitors can be set up in helpers -> classes -> Monitors.m script
monitor = Monitors.bhvLab2;         % monitor to use (see Monitors.m for options) (we don't save the enumeration member itself)

% Path variables
% Projects: ["effortExp1", "dev"]
c.g.projectName = "dev";        % default project name, used in BIDS filenames % exp1Pilot, selfTesting

c.g.rootSavepath = "data";              % root save folder for data (BIDS convention used for subfolders)
c.g.suffixes = ["practice.mat", "main.mat", "funcLoc.mat"];  % suffixes for different types of data files (practice, main, functional localiser)
c.g.taskNameMatch = "match";

% Trial numbers
c.g.nTrialsInRunMatch = 18;            % 18 number of trials per run in the match task *LG

% Options when running
c.g.skipSync = 0;                       % whether to skip sync tests (0 = no skip, 1 = skip, 2 = skip and show warning)
c.g.showInstructions = true;            % whether to show the initial instructions screen in initialiseSession
c.g.isEyetracking = false;               % whether to use eyetracking (true/false)
c.g.inScanner = false;                   % whether the experiment is run in the fMRI scanner (true/false)
c.g.showIntroScreen = true;             % whether to show intro screen before experiment starts (true/false)
c.g.showFeedbackScreen = true;          % whether to show feedback screen at the end of the run (true/false)
c.g.saveData = true;                    % whether to save data to file (true/false)
c.g.saveDebug = false;                  % whether to save debug data on force quit (true/false)

c.g.PTNames = ["Narrow", "Wide"];
c.g.PTMultipliers = [0.5, 1.7];           % multipliers for the response threshold relative to sigma, for the narrow and wide conditions

c.g.onlyFeedback = false;               % if true, skips experiment and shows feedback immediately (true/false)
c.g.genFakeBehavErrors = false;         % if true, generates fake behavioral errors for feedback if onlyFeedback == true(true/false)

% Misc settings
c.g.randSeed = 'shuffle';               % random seed for the experiment. if 'shuffle', will be randomly generated and assigned
c.g.scanFrequency = 1.5;                % 1.5 how often in seconds the scanner pulses
c.g.nResponseRows = 100;                % number of rows in the response matrix (used for logging responses)
c.g.bgColor = 127;                      % screen background color, middle grey at 127.5 (0-255)
c.g.displayFont = 'Verdana';            % font used for displaying text
c.g.defaultInstructionsFilepath = "instruction-images\instructions-button-boxes.png";  % default path for the instructions png

% --- DISPLAY VARIABLES ---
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
c.d.anticlockwise = nan;                % keycode for anticlockwise rotation (from Monitors.m)
c.d.clockwise = nan;                    % keycode for clockwise rotation (from Monitors.m
c.d.instructionsFilepath = "";         % local path for instructions image

dispOverrides = false;
c.d = applyOverrides(c.d, monitor, dispOverrides);
if c.d.instructionsFilepath == ""; c.d.instructionsFilepath = c.g.defaultInstructionsFilepath; end

% Assigned in initialiseTask.m
c.d.windowID = nan;                     % window ID of the experimental display (from Screen.m)
c.d.windowRect = nan;                   % window rectangle of the experimental display (from Screen.m)


% --- TIMING VARIABLES ---
c.t.durTrial = NaN;                     % duration of the trial (s, automated)
c.t.durPreFix = 1.5;                    % 1.5 % duration of fixation before experiment starts (s, once per run)
c.t.durPostFix = 0;                     % duration of fixation after experiment ends (s, once per run)
c.t.durITI = 4.5;                       % 1.5 % duration of inter-trial interval (s)

c.t.onsetFlash = -0.5;                  % onset of stimulus flash cue (s wrt stimulus onset)
c.t.durFlash = 0.1;                     % duration of stimulus flash cue (s)
c.t.durStim = 1.5;                      % 4.5 % duration of stimulus presentation (s)
c.t.durDelay = 6;                       % 6 % duration of delay period before response (s)
c.t.durResp = 4.5;                      % 4.5 % duration of response window (s)
c.t.onsetRespDim = -1;                  % onset of response bar dimming (s wrt response offset)
c.t.introStimWaitTime = 3;              % amount of time before participants can start each run after showing reward level

% 2AFC task timing variables
% c.g.nTrialsInRun2AFC = 32;              % number of trials per run in 2AFC task
% c.t2afc.durTrial = NaN;                 % duration of the trial (s, automated)
% c.t2afc.durPreFix = 1;                  % 1.5 % duration of fixation before experiment starts (s, once per run) *YD
% c.t2afc.durPostFix = 0;                 % duration of fixation after experiment ends (s, once per run)
% c.t2afc.durITI = 1;                     % 1.5 % duration of inter-trial interval (s) *YD

% c.t2afc.onsetFlash = -0.5;              % onset of stimulus flash cue (s wrt stimulus onset) *YD
% c.t2afc.durFlash = 0.1;                 % duration of stimulus flash cue (s)
% c.t2afc.durStim = 0.5;                  % 4.5 % duration of stimulus presentation (s) *YD
% c.t2afc.durISI = 1;                     % duration of the inter-stimulus interval (s) *YD
% c.t2afc.durResp = 1;                    % 4.5 % duration of response window (s)


% --- STIMULUS VARIABLES ---
% LG means that variables are kept the same with Laura Geurts' experiment (and have been checked via the paper)
% Experimental manipulations
c.s.stimContrast = 0.1;                 % stimulus contrast values (0-1) *LG

% Initial pre-run screen parameters
c.s.introStimOrientation = -90;         % orientation of the intro screen hourglass (degrees)
c.s.introHourglassBrightness = 200;     % brightness of the intro screen hourglass (1-255)
c.s.introTextYPos = 0.8;                % relative y position of the text from top of screen (0-1)
c.s.degTextSize = 0.75;                 % default text size (dva)
c.s.ETCalibTargetOffset = 3;            % offset of the eyetracker calibration targets from the center (dva)

% Gabor grating stimulus parameters
c.pix.stimSpatialFrequency = 1;           % spatial frequency (cycles per dva) *LG
c.s.stimOuterRad = 7.5;                 % outer radius (dva) *LG
c.s.stimInnerRad = 1.5;                 % inner radius (dva) *LG
c.s.stimFadeRange = 1;                  % 0.5 *LG % range over which stimulus contrast decreases linearly (dva)
c.s.stimContrastModulation = 2;         % temporal frequency of the contrast modulation of the stimulus (Hz) *LG

% Fixation stimulus parameters
c.s.fixRad = 0.375;                     % fixation bull's eye radius (dva) *LG
c.s.fixTexScaling = 2^1;                % graphical scaling factor for the fixation texture

% Response line stimulus parameters
c.s.respContrast = 0.4;                 % contrast (0-1) *LG
c.s.respLineRadius = 1.4;               % radius (not length) of response line (dva) *LG
c.s.respLineWidth = 0.1;                % width of response line (dva) *LG
c.s.respInnerRadius = nan;              % inner radius of the response line (dva, automated)

% --- KEYCODE VARIABLES ---
c.k.anticlockwise = c.d.anticlockwise; % keycode for anticlockwise rotation (from Monitors.m)
c.k.clockwise = c.d.clockwise;         % keycode for clockwise rotation (from Monitors.m
c.k.quit = 27;                   % Keycode to quit the experiment (usually esc)
c.k.calibrate = 82;            % Keycode to calibrate the eyescanner (usually 'R')
c.k.trigger = 15;                % Keycode that the scanner sends as a trigger (usually '5')
c.k.continue = 32;   % Keycode to continue past the instructions window


% --- APPLY MACHINE-SPECIFIC OVERRIDES ---
c.g.computerName = string(java.net.InetAddress.getLocalHost().getHostName());
machineConfigs = genMachineConfigs();
if isKey(machineConfigs, c.g.computerName); c = applyOverrides(c, machineConfigs(c.g.computerName), dispOverrides); end


% --- AUTOMATICALLY GENERATED VARIABLES (may rely on machine overrides) --- 
if c.g.skipSync > 0; Screen('Preference', 'SkipSyncTests', c.g.skipSync); end

% pix.respInnerRadius set to diagonal of fixation bounding box from 0
c.s.respInnerRadius = hypot(c.s.fixRad*2, c.s.fixRad*2) / 2;

% Generate trial duration for 2AFC and match tasks
c.t.durTrial = c.t.durStim + c.t.durDelay + c.t.durResp + c.t.durITI;
% c.t2afc.durTrial = 2*c.t2afc.durStim + c.t2afc.durISI + c.t2afc.durResp + c.t2afc.durITI;

% Finally we set RNG (and reassign seed if random) using twister algorithm
% No randomness has happened yet so this is fine
rng(c.g.randSeed, 'twister'); c.g.RandSeed = rng().Seed;



% --- PIXEL VALUE VARIABLES ---
% There are many ways to do this, but for future ease convering to table we just do it manually like this
% These are defined after machine-specific overrides because they are all automated (so we want to allow manual overrides first)
ppd = c.d.pixPerDeg;
c.pix.textSize = deg2pix(c.s.degTextSize, ppd, false);     % don't need to round to even number of pixels
c.pix.ETCalibTargetOffset = deg2pix(c.s.ETCalibTargetOffset, ppd, false);
c.pix.stimOuterRad = deg2pix(c.s.stimOuterRad, ppd);
c.pix.stimInnerRad = deg2pix(c.s.stimInnerRad, ppd);
c.pix.stimFadeRange = deg2pix(c.s.stimFadeRange, ppd);
c.pix.fixRad = deg2pix(c.s.fixRad, ppd);
c.pix.respLineRadius = deg2pix(c.s.respLineRadius, ppd);
c.pix.respLineWidth = deg2pix(c.s.respLineWidth, ppd);
c.pix.respInnerRadius = deg2pix(c.s.respInnerRadius, ppd);
c.pix.stimSpatialFrequency = c.pix.stimSpatialFrequency / ppd;  % have to divide to convert to cycles / pixel
c.pix.ETCalibTargetOffset = round(c.s.ETCalibTargetOffset * c.d.pixPerDeg);  % Offset for eyetracker calibration targets in pixels


% --- ALL CONFIDENCE VARIABLES ---
% DEFINED AT END SO WE DON'T HAVE TO SAVE FOR THE FIRST VERSION OF THE EXPERIMENT
c.conf.reportConfidence = false;           % g: whether to report confidence at the end of the trial (true/false)
c.conf.useConfMapA = true;                 % g: if true, flips the confidence wedge compared to what it would have been (true/false)

c.conf.durConf = 4.5;                      % t: duration of the confidence response window (s)
c.conf.onsetConfDim = -1;                  % t: onset of confidence response dimming (s wrt confidence offset)

c.conf.Rad = 1.4;                       % s: radius of confidence wedge (dva)
c.conf.DotRad = 0.1/2;                  % s: radius of the confidence dot (dva)
c.conf.MinWidth = 0.1;                  % s: minimum width of the confidence wedge (dva)
c.conf.MaxWidth = 0.5;                  % s: maximum width of the confidence wedge (dva)
c.conf.Symmetry = 1;                    % s: 1 for symmetrical size increase (outside / inside of circle) (0/1)
c.conf.Contrast = 0.4;                  % s: contrast of the confidence wedge (0-1)
c.conf.Brightness = 0;                  % s: brightness of the confidence wedge (0-255)
c.conf.DotBrightness = 255;             % s: brightness of the confidence dot (0-255)
c.conf.Lum = nan;                       % s: luminance of the confidence wedge (0-255, automated)
c.conf.DotLum = nan;                    % s: luminance of the confidence dot (0-255, automated)

c.conf.Lum = calcLum(c.conf.Contrast, c.conf.Brightness, c.g.bgColor);
c.conf.DotLum = calcLum(c.conf.Contrast, c.conf.DotBrightness, c.g.bgColor);
if c.conf.reportConfidence; c.t.durTrial = (c.t.durTrial + c.conf.durConf); end



% --- HANDLE WARNINGS ---
% Warnings are manually given if certain conditions are not met
% We're just going to do this manually because of problems with variable types
fprintf(newline);
warn('projectName', 'exp1Pilot', c.g.projectName)
warn('nTrialsInRunMatch', 18, c.g.nTrialsInRunMatch)
warn('skipSync', 0, c.g.skipSync)
warn('eyetracking', true, c.g.isEyetracking)
warn('showIntroScreen', true, c.g.showIntroScreen)
warn('showFeedbackScreen', true, c.g.showFeedbackScreen)
warn('saveData', true, c.g.saveData)
warn('onlyFeedback', false, c.g.onlyFeedback)
warn('monitorName', 'Behavioural lab 2', c.d.monitorName)
warn('introStimWaitTime', 3, c.t.introStimWaitTime)
warn('showInstructions', true, c.g.showInstructions)

% If in scanner, check if trial duration is valid according to the T.R. If not, return
if c.g.inScanner && mod(c.t.durTrial, c.g.scanFrequency)
    errordlg(sprintf('Trial duration (%3.2f s) MUST be an integer multiple of TR length (%3.2f s)', c.t.durTrial, c.g.scanFrequency), 'Timing Error')
    return;
end 


function warn(fieldName, expected, found)
    if found == expected; return; end
    fprintf('WARNING: `%s` expected `%s` but found `%s`\n', fieldName, mat2str(expected), mat2str(found));
end
end

function machineConfigs = genMachineConfigs()
    % --- MACHINE-SPECIFIC OVERRIDES ---
    % Rio DCCN Laptop (DCCNLPT185)
    dccn.g.skipSync = 2;
    dccn.t.durStim = 0.5;                        % 4.5 % duration of stimulus presentation (s)
    dccn.t.durDelay = 0.5;                       % 6 % duration of delay period before response (s)
    dccn.t.durResp = 2;                        % 4.5 % duration of response window (s)
    dccn.g.scanFrequency = 0.1;
    dccn.t.durITI = 0.5;
    dccn.g.isEyetracking = false;  % disable eyetracking on DCCN laptop
    dccn.k.trigger = 32;

    % Rio PC laptop
    rioPC.g.skipSync = 2;
    rioPC.g.isEyetracking = false;

    % Rembrandt Linux PC (viscomp-GL502VMK)
    rembrandt.k.quit = 10;

    % Prisma test machine (name unknown)
    prisma.k.anticlockwise = 35;
    prisma.k.clockwise = 30;
    prisma.t.durPreFix = 4.5;
    prisma.t.durPostFix = 15;
    
    % Assign the structs we have created to a map of the machine names, so they can be recognised automatically
    machineConfigs = containers.Map();
    machineConfigs('prisma') = prisma;
    machineConfigs('DCCNLPT185') = dccn;
    machineConfigs('viscomp-GL502VMK') = rembrandt;
    machineConfigs('DESKTOP-PKES4IQ') = rioPC;
end


% --- HELPER FUNCTIONS ---
function [c] = applyOverrides(c, machineSettings, dispOverrides)
    % Loops recursively through a given struct c and applies overrides from machineSettings. Overrides can be many levels deep.
    % Includes warnings about applied overrides
    fields = fieldnames(machineSettings);
    for i = 1:numel(fields)
        fieldName = fields{i};
        if ~isfield(c, fieldName); error(['Machine-specific field ', fieldName ' does not exist in default config.']); end
        if isstruct(machineSettings.(fieldName)) && ~isstruct(c.(fieldName)); error(['Trying to assign machine-specific struct ', fieldName, ' to non-struct default value.']); end

        % If the field is a struct in both machineSettings and c, recursively apply overrides
        if isstruct(machineSettings.(fieldName))
            c.(fieldName) = applyOverrides(c.(fieldName), machineSettings.(fieldName), dispOverrides);
        else
            c.(fieldName) = machineSettings.(fieldName);

            % Limit to 50 characters
            fieldValue = mat2str(c.(fieldName));
            l = length(fieldValue);
            if l > 50; fieldValue = [fieldValue(1:50), '...']; end
            
            if dispOverrides; fprintf('OVERRIDE: `%s` -> %s\n', fieldName, fieldValue); end
        end
    end
end

function pix = deg2pix(deg, pixPerDeg, roundEven)
%DEG2PIX Convert visual angle in degrees to pixels.
%
%   PIX = DEG2PIX(DEG, PIXPERDEG) converts from dva to pixels, using the provided 
%   ratio PIXPERDEG. Rounds to the nearest even integer, ensuring stimuli can be
%   positioned at the center of the screen (which also has an even number of pixels).
%
%   PIX = DEG2PIX(DEG, PIXPERDEG, ROUNDEVEN) allows you to specify whether to round to
%   an even number of pixels (true) or to the nearest integer (false).
%
%   Default value for ROUNDEVEN is true.
%
%   RR 2025.04.13

arguments
    deg (1, :) {mustBeNumeric}  % Degrees to convert
    pixPerDeg (1, 1) {mustBeNumeric}  % Pixels per degree of visual angle
    roundEven (1, 1) logical = true  % Whether to round to even number of pixels
end
if roundEven; pix = round(deg * pixPerDeg / 2) * 2;
else; pix = round(deg * pixPerDeg); end

end

