function skeleton()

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
c = config();
[g, d, t, s, pix, k] = deal(c.g, c.d, c.t, c.s, c.pix, c.k);


%% Assign screen settings and load the screen
[d.windowID, d.windowRect, d.hardwareCLUT] = loadScreen(d.screenNumber, d.CLUT, g.bgColor, g.displayFont, pix.textSize, g.consoleVerbosity);
ListenChar(2);


%% Initialise stimuli that only need to be generated once
stimuli = struct();
[stimuli.fix.BB, stimuli.fix.texture] = createFixation(d.windowID, pix.fixRad, 3, s.fixTexScaling);
stimuli.gabor = GaborHandler(pix.stimOuterRad, pix.stimInnerRad, pix.stimFadeRange);
[~, stimuli.flash.texture] = createFixation(d.windowID, pix.fixRad, 1, s.fixTexScaling);

% Response bar
lineContrast = calcContrastValue(s.respContrast, g.bgColor);
[stimuli.resp.BB, stimuli.resp.texture] = createResponseLine(d.windowID, pix.respLineRadius, pix.respLineWidth, pix.respInnerRadius, lineContrast);
[~, stimuli.resp.feedbackTexture] = createResponseLine(d.windowID, pix.respLineRadius, pix.respLineWidth, pix.respInnerRadius, 200, [0, 1, 0]);



%% Run main script
% 'True' values
% ret = struct();
% ret.cycleTime = 24;
% ret.nCycles = 8;
% ret.checkEccen = 7;
% ret.checkAngle = 5;                 
% ret.checkUpdateFrequency = 2;       % Hz, not s
% ret.scanTR = g.scanTR;

% Initialise ret struct (should be added to config file later)
ret = struct();
ret.cycleTime = 2;
ret.nCycles = 2;
ret.checkEccen = 7;
ret.checkAngle = 5;                 
ret.checkUpdateFrequency = 2;       % Hz, not s
ret.scanTR = g.scanTR;

try
    runRetinotopy( ...
        type="ECCEN", ...
        isPos=false, ...
        d=d, ...
        k=k, ...
        fixStim=stimuli.fix, ...
        ret=ret, ...
        filepath='test.mat', ...
        bgColor=g.bgColor ...
    );
catch expError
    gracefulQuit(d, [], expError);
    return;
end

gracefulQuit(d);