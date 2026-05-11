% Configuration file listing experimental variables, including for specific machines.
% All paths should be given as relative to the current working directory
function [c] = config(sesID)
arguments
    sesID (1,1) string = ""
end
addpath(genpath('helpers'))  % necessary when called on its own

% --- GENERAL VARIABLES ---
% Path variables
% Projects: ["effortExp1", "dev", "effortPilot1",]
c.g.projectName = "effortPilot1";
c.g.nTrialsInRunMatch = 18;                         % 18 % number of trials per run in the match task *LG

% Experiment 'modes' / options
c.g.skipSync = 0;                                   % whether to skip sync tests (0 = no skip, 1 = skip, 2 = skip and show warning)
c.g.showIntroScreen = true;                         % whether to show intro screen before run starts (true/false)
c.g.showFeedbackScreen = true;                      % whether to show feedback screen at the end of the run (true/false)
c.g.saveData = true;                                % whether to save data to file (true/false)
c.g.saveDebug = false;                              % whether to save debug data on force quit (true/false)
c.g.skipRunIncrement = false;                       % whether to skip incrementing a run, repeating it forever. for debugging (true/false)
c.g.showResponseWedge = true;                       % whether to show the difficulty wedge around the response bar (true/false)

% Misc settings
c.g.randSeed = 'shuffle';                           % random seed for the experiment. if 'shuffle', will be randomly generated and assigned
c.g.scanTR = 1.5;                                   % 1.5 how often in seconds the scanner pulses
c.g.nResponseRows = 100;                            % number of rows in the response matrix (used for logging responses)
c.g.bgColor = 127;                                  % screen background color, middle grey at 127.5 (0-255)
c.g.displayFont = 'Verdana';                        % font used for displaying text
c.g.consoleVerbosity = 1;                           % 'verbosity' for PsychToolbox console entries (0=nothing, 1=errors, 2+=warnings, 3+=info)

c.g.ppJsonSuffix = "participant.json";


% --- TIMING VARIABLES ---
c.t.durTrial = NaN;                                 % duration of the trial (s, automated)
c.t.durRun = NaN;                                   % duration of the run (s, automated)
c.t.nTRsInRun = NaN;                                % number of TRs in the run (automated)

c.t.durPreFix = 4.5;                                % duration of fixation before run starts (s, once per run, OVERRIDEN OUT OF SCANNER)
c.t.durPostFix = 1.5;                               % duration of fixation after run ends (s, once per run, OVERRIDEN OUT OF SCANNER)

c.t.onsetFlash = -0.5;                              % onset of stimulus flash cue (s wrt stimulus onset)
c.t.durFlash = 0.1;                                 % duration of stimulus flash cue (s, within prefix / ITI)
c.t.durStim = 1.5;                                  % 4.5 % duration of stimulus presentation (s)
c.t.durDelay = 6;                                   % 6 % duration of delay period before response (s)
c.t.durResp = 4.5;                                  % 4.5 % duration of response window (s)
c.t.onsetRespDim = -1;                              % onset of response bar dimming (s wrt response offset)
c.t.durITI = 4.5;                                   % duration of inter-trial interval (s, OVERRIDEN OUT OF SCANNER)
c.t.durTrialFeedback = 1.5;                         % duration of trial-by-trial feedback - must be shorter than ITI (s)
c.t.onsetFeedbackDim = -0.75;                       % onset of feedback bar dimming (s wrt response offset)

c.t.introStimWaitTime = 3;                          % amount of time before participants can start each run after showing reward level (OVERRIDEN *IN* SCANNER)
c.t.feedbackScreenWaitTime = 2;                     % amount of time before participants can skip the feedback screen


% --- STIMULUS VARIABLES ---
% LG means that variables are kept the same with Laura Geurts' experiment (and have been checked via Geurts et al., 2022)
% Experimental manipulations
c.s.stimContrast = 0.1;                             % stimulus contrast values (0-1) *LG

% Initial pre-run screen parameters         
c.s.introStimOrientation = -90;                     % orientation of the intro screen hourglass (degrees)
c.s.introHourglassBrightness = 200;                 % brightness of the intro screen hourglass (1-255)
c.s.introTextYPos = 0.8;                            % relative y position of the text from top of screen (0-1)
c.s.degTextSize = 0.5;                              % default text size (dva)
c.s.ETCalibTargetOffset = 3;                        % offset of the eyetracker calibration targets from the center (dva)

% Gabor grating stimulus parameters         
c.s.stimSpatialFrequency = 1;                       % spatial frequency (cycles per dva - put in pix for easier access) *LG
c.s.stimOuterRad = 7.5;                             % outer radius (dva) *LG
c.s.stimInnerRad = 1.5;                             % inner radius (dva) *LG
c.s.stimFadeRange = 1;                              % 0.5 *LG % range over which stimulus contrast decreases linearly (dva)
c.s.stimContrastModulation = 2;                     % temporal frequency of the contrast modulation of the stimulus (Hz) *LG

% Fixation stimulus parameters          
c.s.fixRad = 0.375;                                 % fixation bull's eye radius (dva) *LG
c.s.fixTexScaling = 2^1;                            % graphical scaling factor for the fixation texture

% Response line stimulus parameters         
c.s.respContrast = 0.4;                             % contrast (0-1) *LG
c.s.respLineRadius = 1.4;                           % radius (not length) of response line (dva) *LG
c.s.respLineWidth = 0.1;                            % width of response line (dva) *LG
c.s.respInnerRadius = ...                           % inner radius of the response line (dva, automated)
    hypot(c.s.fixRad*2, c.s.fixRad*2) / 2;

% Feedback line colors
c.s.corrFeedbackColor = [75 225 75];                % color of the feedback line for correct responses
c.s.incorrFeedbackColor = [225 75 75];              % color of the feedback line for incorrect responses


% --- KEYCODE VARIABLES ---
c.k.quit = 10;                                      % Keycode to quit the experiment (usually ='esc')
c.k.calibrate = 28;                                 % Keycode to calibrate the eyescanner (usually ='R')
c.k.trigger = 15;                                   % Keycode that the scanner sends as a trigger (usually ='5')
c.k.continue = 55;                                  % Keycode to continue past the instructions window (usually ='c')


% --- RETINOTOPY VARIABLES ---
c.ret.cycleTime = 24;                               % 24 % duration of each cycle (s)
c.ret.nCycles = 8;                                  % 8 %number of cycles to run     
c.ret.checkEccen = 7;                               % 7 %eccentricity of the check bars (dva)
c.ret.checkAngle = 5;                               % 5 %angle of the check bars (degrees)
c.ret.checkUpdateFrequency = 2;                     % Hz, not s
c.ret.scanTR = c.g.scanTR;
c.ret.totalTime = ...
    c.ret.cycleTime * c.ret.nCycles;
c.ret.totalNTRs = ...
    c.ret.totalTime / c.ret.scanTR;


% --- THRESHOLD VARIABLES ---
% General parameters for thethresholding
c.thresh.bvBeta = 0.85;                             % alpha value determining the 'forgetting' rate / learning rate of the behavioral variance on each trial
c.thresh.biasBeta = 0.95;                           % alpha value determining the 'forgetting' rate / learning rate of the bias on each trial
c.thresh.guessRateBeta = 0.95;                      % learning rate for the guessRate (should be very low, changes over ~20 runs)
c.thresh.narrowThreshold.targetPerformance = 0.8;   % target performance, (0-1)
c.thresh.wideThreshold.targetPerformance = 0.95;    % target performance, (0-1)


% --- FUNCTIONAL LOCALISER VARIABLES
% Functional_localiser settings
c.funcLoc.blockLength = 12;                         % 12 % length of a Functional_localiser block (s)
c.funcLoc.nOnBlocks = 7;                            % 7 % the total n. blocks is (2*nOnBlocks + 1) (starts and ends with 'off' block)
c.funcLoc.totalTime = ...                           % 180 % total duration of the Functional_localiser (s)    
    (c.funcLoc.nOnBlocks * 2 + 1) * c.funcLoc.blockLength;
c.funcLoc.totalNTRs = ...                           % total number of TRs in the Functional_localiser (should be 120)
    c.funcLoc.totalTime / c.g.scanTR;   


% If not calling config with session parameter, return here
if strlength(sesID) == 0; return; end


%% --- LOAD SESSION-SPECIFIC VARIABLES (gets messy below here) ---
% First, we extract the session information using the sesID
sessionInfo = readtable("files/setups/sessionInfo.csv", TextType="string");
sessionInfo = sessionInfo(sessionInfo.sesID == sesID, :);  % limit to just the row for this session
if height(sessionInfo) == 0; error("Session %s not found in sessionInfo.csv", sesID); end

% Set eyetracking and scanning based on the session
c.g.isEyetracking = ...                             % whether to use eyetracking (true/false, set above)
    sessionInfo.isEyetracking;    
c.g.isScanning = ...                                % whether the session is conducted in the scanner
    sessionInfo.isScanning;

% Set the monitor based on session and read in the setup info for that monitor
monitor = sessionInfo.monitor;  % default to the monitor specified in sessionInfo
PCName = string(java.net.InetAddress.getLocalHost().getHostName());
if PCName == "DCCNLPT185"; monitor = "officeRight";  % If on Rio DCCN, use officeRight monitor settings
elseif PCName == "riotab"; monitor = "officeRightLinux";  % If on riotab, use the linux monitor config
end

setups = readtable("files/setups/setups.csv", TextType="string");
m = setups(setups.name == monitor, :);

% Assign variable names
c.d.monitorDesc = string(m.description);            % long name of the monitor
c.d.screenNumber = m.screenNumber;                  % screen number of experimental display used by PsychToolbox
c.d.screenDimPx = jsondecode(m.dimensionsPx)';      % screen dimensions (px)
c.d.offsetPx = jsondecode(m.offsetPx)';
c.d.framerate = m.framerate;                        % screen refresh rate (Hz)
c.d.screenDimCm = jsondecode(m.dimensionsCm)';      % screen dimensions (cm)
c.d.screenDistCm = m.distanceCm;                    % distance to screen (cm)
c.d.acKeyCode = m.acKeyCode;                        % keycode to be used for anticlockwise rotation
c.d.cwKeyCode = m.cwKeyCode;                        % keycode to be used for clockwise rotation
c.d.CLUTFilepath = fullfile(m.CLUTFilepath);        % filepath for the CLUT
c.d.instrImgFilepath = ...                          % filepath for the initial instructions image
    fullfile(m.instrImgFilepath);    

c.k.left = c.d.acKeyCode;                           % keycode for anticlockwise rotation (taken from monitors.json)
c.k.right = c.d.cwKeyCode;                          % keycode for clockwise rotation (taken from monitors.json)

% Calculate pixels per degree
c.d.windowRect = [c.d.offsetPx (c.d.offsetPx + c.d.screenDimPx)];
c.d.pixPerDeg = getDva(c.d.screenDimCm, c.d.screenDimPx, c.d.screenDistCm);

% Read in CLUT according to calibration filepath provided for each monitor (0-255)
if strtrim(c.d.CLUTFilepath) == ""; c.d.CLUT = nan; else; c.d.CLUT = readmatrix(c.d.CLUTFilepath); end

% Initialise any display variables which are assigned in initialiseSession.m
c.d.hardwareCLUT = nan;                             % original lookup table of the monitor (0-255)
c.d.windowID = nan;                                 % window ID of the experimental display (from Screen.m)


% --- APPLY OVERRIDES ---
% We apply specific overrides to the trial time if we're not scanning
if ~sessionInfo.isScanning
    c.t.ITI = 1;                                    % shorten the ISI time to 1 second
    c.t.durPreFix = 1.5;                            % shorten the run prefix time to 1.5s
    c.t.durPostFix = 0;                             % remove the run postfix time out of the scanner
end

% Handle timing overrides for bugfixing in my office Rio DCCN laptop (officeRight) - used when testing
PCName = string(java.net.InetAddress.getLocalHost().getHostName());
if (PCName == "DCCNLPT185") || (PCName == "riotab")
    c.g.isEyetracking = false;                      % eyetracking impossible in office
    c.g.skipSync = 2;                               % always skip sync tests since timing won't work anyway
    
    % Shorten the timing of each trial
    c.g.nTrialsInRunMatch = 1;                      % reduce the number of trials in a run to 5
    c.t.durStim = 0.5;          
    c.t.durPreFix = 1;          
    c.t.durDelay = 0.5;         
    c.t.durResp = 2;            
    c.t.durITI = 1.5;           
    c.t.introStimWaitTime = 0.5;

    % Override timing settings for functional localiser
    c.funcLoc.blockLength = 1;
    c.funcLoc.nOnBlocks = 1;   

    % Override timing settings for retinotopy
    c.ret.cycleTime = 3;
    c.ret.nCycles = 2;
end

% Handle specific key overrides for DCCN laptop
if (PCName == "DCCNLPT185")
    c.k.trigger = 32;                               % trigger is 'Spacebar' on this machine when testing scanner version of exp
    c.k.quit = 27;                                  % 'Esc' key on this machine
    c.k.continue = 32;                              % 'Spacebar'   key on this machine 
    c.k.calibrate = 82;                             % 'R'   key on this machine
    c.k.left = 37;
    c.k.right = 39;
end

% Handle issues caused by running PTB on Wayland in riotab
if PCName == "riotab"
    % These settings are needed for running on wayland
    setenv('WAYLAND_DISPLAY');
    Screen('Preference', 'ConserveVRAM', 2^19);

    c.k.trigger = 38;                               % 'Ctrl'
    c.k.continue = 51;                              % 'Shift'
end


% --- APPLY AUTOMATICALLY GENERATED VARIABLES ---
% This has to be done after machine overrides / settings are finalised in case they change variables
if c.g.skipSync > 0; Screen('Preference', 'SkipSyncTests', c.g.skipSync); end  % skip sync based on value

% Generate trial duration for match tasks
c.t.durTrial = c.t.durStim + c.t.durDelay + c.t.durResp + c.t.durITI;
c.t.durRun = c.t.durPreFix + (c.t.durTrial * c.g.nTrialsInRunMatch) + c.t.durPostFix;
c.t.nTRsInRun = c.t.durRun / c.g.scanTR;

% Finally we set RNG (and reassign seed if random) using twister algorithm
% No randomness has happened yet so this is fine
% Because of the new rng per run, I don't think this actually does anything so we shouldn't need this, but better to set it anyway
rng(c.g.randSeed, 'twister'); c.g.RandSeed = rng().Seed;


% --- CALCULATE PIXEL VALUES FOR STIMULUS VARIABLES ---
% There are many ways to do this, but the easiest is to just define the pixel values in a structure so they can be looked at later
% These are defined after machine-specific overrides because they are all automated (so we want to allow manual overrides first)
ppd = c.d.pixPerDeg;
c.pix.ETCalibTargetOffset = deg2pix(c.s.ETCalibTargetOffset, ppd, false); % false when we don't need to round to even number of pixels
c.pix.textSize = deg2pix(c.s.degTextSize, ppd);
c.pix.stimOuterRad = deg2pix(c.s.stimOuterRad, ppd);
c.pix.stimInnerRad = deg2pix(c.s.stimInnerRad, ppd);
c.pix.stimFadeRange = deg2pix(c.s.stimFadeRange, ppd);
c.pix.fixRad = deg2pix(c.s.fixRad, ppd);
c.pix.respLineRadius = deg2pix(c.s.respLineRadius, ppd);
c.pix.respLineWidth = deg2pix(c.s.respLineWidth, ppd);
c.pix.respInnerRadius = deg2pix(c.s.respInnerRadius, ppd);
c.pix.stimSpatialFrequency = c.s.stimSpatialFrequency / ppd;  % have to divide to convert to cycles / pixel
c.pix.ETCalibTargetOffset = round(c.s.ETCalibTargetOffset * c.d.pixPerDeg);  % Offset for eyetracker calibration targets in pixels


% --- HANDLE WARNINGS ---
% Warnings are manually given in the console if certain conditions are not met, i.e. if a variable is not set to the 'right' number
% This can be a nice 'sanity check' in the console as when testing for real, no warnings should activate
fprintf(newline);
warn('projectName', 'effortPilot1', c.g.projectName)
warn('nTrialsInRunMatch', 18, c.g.nTrialsInRunMatch)
warn('skipSync', 0, c.g.skipSync)
warn('eyetracking', true, c.g.isEyetracking)
warn('showIntroScreen', true, c.g.showIntroScreen)
warn('showFeedbackScreen', true, c.g.showFeedbackScreen)
warn('saveData', true, c.g.saveData)
warn('validscanTR', true, ~mod(c.t.durTrial, c.g.scanTR))
warn('skipRunIncrement', false, c.g.skipRunIncrement)
warn('nTRsInRun', 202, c.t.nTRsInRun)
warn('totalNTRs', 120, c.funcLoc.totalNTRs)
fprintf('Current monitor is %s\n', c.d.monitorDesc)

function warn(fieldName, expected, found)
    if found == expected; return; end
    fprintf('WARNING: `%s` expected `%s` but found `%s`\n', fieldName, mat2str(expected), mat2str(found));
end
end

