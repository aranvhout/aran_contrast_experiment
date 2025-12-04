function skeleton()

%% Initialise the parameters and settings
% Load in helper packages from folders
addpath(genpath('helpers')); sca;

c = config();
[g, d, s, pix, k, ret] = deal(c.g, c.d, c.s, c.pix, c.k, c.ret);

% Assign screen settings and load the screen
[d.windowID, d.windowRect, d.hardwareCLUT] = loadScreen(d.screenNumber, d.CLUT, g.bgColor, g.displayFont, pix.textSize, g.consoleVerbosity);

% Create fixation stimulus
[fix.BB, fix.texture] = createFixation(d.windowID, pix.fixRad, 3, s.fixTexScaling);


%% Run main script
% Set dummy retinotopy parameters for testing
ret.cycleTime = 2;
ret.nCycles = 2;

try
    runRetinotopy( ...
        type="ECCEN", ...
        isPos=false, ...
        d=d, ...
        k=k, ...
        fixStim=fix, ...
        ret=ret, ...
        filepath='test.mat', ...
        bgColor=g.bgColor ...
    );
catch expError
    gracefulQuit(d, [], expError);
    return;
end

gracefulQuit(d);