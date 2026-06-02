function offscreenWin = showRetinotopyFeedback(path, windowID)
arguments
    path string  % paths to the trialInfo.csv tables for each run
    windowID double
end

% We hard code this as the height of the BOLDscreen (where most sessions occur)
[~, screenHeight] = Screen('WindowSize', windowID);
dimensions = [screenHeight screenHeight];
winRect = [0 0 dimensions];

% Read in the data from the path
runT = readtable(path);  % read in the trialInfo table for this run
nTargets = sum(runT.isTarget);
hits = sum((runT.Response==1) & (runT.isTarget==1));
nDistractors = sum(~runT.isTarget);
falseAlarms = sum((runT.Response==1) & (runT.isTarget==0));

% --- INITIALISE THE OFFSCREEN WINDOW ---
% We initialise an offscreen window to draw everything to
offscreenWin = Screen('OpenOffscreenWindow', windowID, 127, winRect);
Screen('TextSize', offscreenWin, round(screenHeight/64));  % Set the text size to be dependent on the window size
Screen('BlendFunction', offscreenWin, GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);

% --- RENDER THE TEXT ---
% To draw our text centred (but not in the centre of the screen), we draw it inside of rectangles with size 0 and the coordinates that we want
% Populate information about this current run and the previous run if it exists
leftText = sprintf('Responded to \n%.0f%% of targets (%d/%d)', hits/nTargets*100, hits, nTargets);
rightText = sprintf('and \n%.0f%% of distractors (%d/%d)', falseAlarms/nDistractors*100, falseAlarms, nDistractors);

% Draw the text
runTextHeightRatio = 0.5;
spread = 0.12;  % distance between centre and left/right text

leftRect = repmat([0.5-spread, runTextHeightRatio].*dimensions, 1, 2);  % we repeat it to create one with size 0, so the center = the coordinates we give
DrawFormattedText(offscreenWin, leftText, 'center', 'center', [0 0 0], [], [], [], 1.5, [], leftRect);

rightRect = repmat([0.5+spread, runTextHeightRatio].*dimensions, 1, 2);
DrawFormattedText(offscreenWin, rightText, 'center', 'center', [0 0 0], [], [], [], 1.5, [], rightRect);