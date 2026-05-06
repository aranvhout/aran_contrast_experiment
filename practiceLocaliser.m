function practiceLocaliser()
%% Initialise the parameters and settings
% Load in helper packages from folders
addpath(genpath('helpers'))
beep off  % turn off annoying MATLAB error noise
close all

% First we unload the settings variables from the config file
c = config(false, "mri01");  % spoof sesID so that the function knows we're in prisma
[g, d, s, pix, k, funcLoc] = deal(c.g, c.d, c.s, c.pix, c.k, c.funcLoc);


%% Assign screen settings and load the screen
[d.windowID, d.hardwareCLUT] = loadScreen(d.screenNumber, d.CLUT, g.bgColor, g.displayFont, pix.textSize, g.consoleVerbosity, d.windowRect);

% Once the screen has been made, keep everything within a try loop and graceful quit on error
try
%% Initialise stimuli that only need to be generated once
stimuli = struct();
stimuli.gabor = GaborHandler(pix.stimOuterRad, pix.stimInnerRad, pix.stimFadeRange);
[stimuli.fix.BB, stimuli.fix.texture] = createFixation(d.windowID, pix.fixRad, 3, s.fixTexScaling);


%% Run a single functional localiser run
runFunctionalLocaliser( ...
    stimuli = stimuli, ...
    windowID = d.windowID, ...
    pixelsPerDegree = d.pixPerDeg, ...
...
... % Pass in response keys
    responseKey = k.right, ...
    quitKey = k.quit, ...
    triggerKey = k.trigger, ...
...
    blockLength = funcLoc.blockLength, ...
    nOnBlocks = funcLoc.nOnBlocks, ...
    savePath = "", ... % don't give a savePath for now
    seed = 1 ...  % seed can always be run for the practice
);

%% Get YES/NO response screen if in scanner
showResponseScreen(d.windowID, d.pixPerDeg, k.continue, k.left, k.right, k.quit);

%% Catch errors and gracefully quit
catch expError
    % Handle quit gracefully
    gracefulQuit(d, [], expError);
    return;
end  % end try


%% End the experiment
fprintf("\nAll runs in this session have been completed. Exiting...\n")
gracefulQuit(d, []);
return;

end