function offscreenWin = showFeedbackScreen(screenHeight, paths, runN, nRunsInSession, windowID)
arguments
    screenHeight double
    paths string  % paths to the trialInfo.csv tables for each run
    runN (1,1) double
    nRunsInSession (1,1) double
    windowID double
end

% We hard code this as the height of the BOLDscreen (where most sessions occur)
dimensions = [screenHeight screenHeight];
winRect = [0 0 dimensions];

% --- GET DATA FROM ALL PATHS IN SESSION (WITH SAME SUFFIX)
if isempty(paths); error('No runs found in session.'); end

% Initialise our run results table
n = numel(paths);
T = table( ...
    Size=[n 5], ...
    VariableTypes = {'double', 'string', 'double', 'double', 'double'}, ...
    VariableNames = {'runN', 'runType', 'nPoints', 'pCorrect', 'averageError'} ...
);

% Read in the data from the run tables
for idx = 1:n
    runT = readtable(paths(idx));  % read in the trialInfo table for this run

    % Store info for this run
    T.runN(idx) = runT.runN(1);
    T.runType(idx) = runT.runType(1);
    T.nPoints(idx) = sum(runT.nPoints);
    T.pCorrect(idx) = sum(runT.pointAwarded) / height(runT);
    T.averageError(idx) = mean(abs(runT.behavioralError(~runT.respTimeout)));

    % If run number matches the one passed in, we take the performance threshold of this run automatically
    if runN == runT.runN(1)
        PT = runT.performanceThreshold(1);
        currentRunType = runT.runType(1);
        nTimeoutsThisRun = sum(runT.respTimeout);
        behavioralError = runT.behavioralError;
    end  
end

% Confirm that the provided run actually exists
if ~exist('PT', 'var'); error('Provided run number %d not found in session data.', runN); end

% Now we filter to take the current and previous runs
% get two largest runN within that subset
idxType = (T.runType == currentRunType) & (T.runN <= runN);
[~, order] = maxk(T.runN(idxType), 2);

% logical index of selected rows in original table
idxAll = find(idxType);
rows = idxAll(order);
T_filtered = T(rows, :);  % first row will be the current run, second row (if exists) will be the previous run


% --- INITIALISE THE OFFSCREEN WINDOW ---
% We initialise an offscreen window to draw everything to
offscreenWin = Screen('OpenOffscreenWindow', windowID, 127, winRect);
Screen('TextSize', offscreenWin, round(screenHeight/64));  % Set the text size to be dependent on the window size
Screen('BlendFunction', offscreenWin, GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);


% --- RENDER THE TEXT ---
% Draw the title text
DrawFormattedText(offscreenWin, sprintf('Run %d/%d', runN, nRunsInSession), 'center', screenHeight*0.2, [0 0 0]);

% To draw our text centred (but not in the centre of the screen), we draw it inside of rectangles with size 0 and the coordinates that we want
% Populate information about this current run and the previous run if it exists
pCorrectThisRun = T_filtered.pCorrect(1);
avgErrorThisRun = round(T_filtered.averageError(1), 1);
if currentRunType == "practice"; leftText = sprintf('Average error was \n%.2f° this run', avgErrorThisRun);  % HAS TO BE STRING SCALAR COS MATLAB SUCKS
else; leftText = sprintf('Correct on \n%.0f%% of trials this run', pCorrectThisRun*100); end
runTextHeightRatio = 0.58;

if height(T_filtered) > 1
    pCorrectLastRun = T_filtered.pCorrect(2);
    rightText = sprintf('and %.0f%% of trials\nlast run (of this difficulty)', pCorrectLastRun*100);

    % Initialise rectangles for left and right blocks
    spread = 0.12;  % distance between centre and left/right text
    leftRect = repmat([0.5-spread, runTextHeightRatio].*dimensions, 1, 2);  % we repeat it to create one with size 0, so the center = the coordinates we give
    rightRect = repmat([0.5+spread, runTextHeightRatio].*dimensions, 1, 2);
    DrawFormattedText(offscreenWin, rightText, 'center', 'center', [0 0 0], [], [], [], 1.5, [], rightRect);
else
    % If there is only one run we just draw the text in the middle
    leftRect = textRect([0.5, runTextHeightRatio].*dimensions);
end
DrawFormattedText(offscreenWin, leftText, 'center', 'center', [0 0 0], [], [], [], 1.5, [], leftRect);



% Draw timeout text
if nTimeoutsThisRun == 0
    timeoutText = 'None of your responses were too slow.';
else
    rightText = ternary(nTimeoutsThisRun==1,'response was','responses were');
    timeoutText = sprintf('%d %s too slow to be counted!', nTimeoutsThisRun, rightText);
end
DrawFormattedText(offscreenWin, timeoutText, 'center', 0.65*dimensions(2), [0 0 0]);


% --- RENDER SEMICIRCLE / POLAR POINTS ---
[xc, yc] = RectCenter(winRect);
radius = round(screenHeight/4);  % in pixels?
arcStart = -90; arcEnd = 90;
Screen('FillArc', offscreenWin, [150 150 150], [xc-radius yc-radius xc+radius yc+radius], arcStart, arcEnd-arcStart);

% --- REWARD THRESHOLD ---
Screen('FillArc', offscreenWin, [50 120 30 255], [xc-radius yc-radius xc+radius yc+radius], -PT, 2*PT);

% polar scatter points
theta = deg2rad(behavioralError);
xPoints = xc + radius*sin(theta);
yPoints = yc - radius*cos(theta);

% Draw dots with colours according to whether they were correct or not
colors = repmat([25 50 100 150]', 1, length(theta)); % default color
outIdx = abs(behavioralError) > PT; % indices outside the PT
colors(:, outIdx) = repmat([100 25 25 150]', 1, sum(outIdx)); % red for outside
Screen('DrawDots', offscreenWin, [xPoints'; yPoints'], min(round(screenHeight/50),20), colors, [], 2);

Screen('DrawTexture', windowID, offscreenWin);
end

function out = ternary(cond, valTrue, valFalse)
if cond; out = valTrue; else; out = valFalse; end
end  
