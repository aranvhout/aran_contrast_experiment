function offscreenWin = generateFeedbackPTB(dimensions, paths, runN, windowID, usePointsAsFeedback)
arguments
    dimensions (1,2) double
    paths string  % paths to the trialInfo.csv tables for each run
    runN (1,1) double
    windowID double
    usePointsAsFeedback (1,1) logical
end

% --- GET DATA FROM ALL PATHS IN SESSION (WITH SAME SUFFIX)
if isempty(paths); error('No runs found in session.'); end

% Initialise our run results table
n = numel(paths);
T = table( ...
    Size=[n 4], ...
    VariableTypes = {'double', 'string', 'double', 'double'}, ...
    VariableNames = {'runN', 'runType', 'nPoints', 'pCorrect'} ...
);

% Read in the data from the run tables
for idx = 1:n
    runT = readtable(paths(idx));  % read in the trialInfo table for this run

    % Store info for this run
    T.runN(idx) = runT.runN(1);
    T.runType(idx) = runT.runType(1);
    T.nPoints(idx) = sum(runT.nPoints);
    T.pCorrect(idx) = sum(runT.pointAwarded) / height(runT);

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
idxType = T.runType == currentRunType;
[~, order] = maxk(T.runN(idxType), 2);

% logical index of selected rows in original table
idxAll = find(idxType);
rows = idxAll(order);
T_filtered = T(rows, :);  % first row will be the current run, second row (if exists) will be the previous run

% Populate information about this current run
if usePointsAsFeedback
    nPointsThisRun = T_filtered.nPoints(1);
    leftText = sprintf('Points earned on\nthis run:\n%d', nPointsThisRun);
else
    pCorrectThisRun = T_filtered.pCorrect(1);
    leftText = sprintf('\nThis run:\n%.0f%%', pCorrectThisRun*100);
end

% Populate information about previous run, if exists
if height(T_filtered) > 1
    if usePointsAsFeedback
        nPointsLastRun = T_filtered.nPoints(2);
        rightText = sprintf('Points earned on the\nprevious run of this type:\n%d', nPointsLastRun);
    else
        pCorrectLastRun = T_filtered.pCorrect(2);
        rightText = sprintf('Previous run\n(of this type):\n%.0f%%', pCorrectLastRun*100);
    end
else
    rightText = sprintf('First run of this type\nin this session.');
end


% --- INITIALISE THE OFFSCREEN WINDOW ---
% We initialise an offscreen window to draw everything to
offscreenWin = Screen('OpenOffscreenWindow', windowID, 127, [0 0 dimensions]);
Screen('BlendFunction', offscreenWin, GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);


% --- RENDER THE TEXT ---
% To draw our text centred, we define rectangles with size 0 and the coordinates that we want, to draw text inside of
% Initialise rectangles for left and right blocks
spread = 0.15;  % distance between centre and left/right text
leftRect = repmat([0.5-spread, 0.65].*dimensions, 1, 2);  % we repeat it to create one with size 0, so the center = the coordinates we give
rightRect = repmat([0.5+spread, 0.65].*dimensions, 1, 2);

DrawFormattedText(offscreenWin, sprintf('Feedback: Run %d', runN), 'center', dimensions(2)*0.1, [0 0 0]);
DrawFormattedText(offscreenWin, leftText, 'center', 'center', [0 0 0], [], [], [], 1.5, [], leftRect);
DrawFormattedText(offscreenWin, rightText, 'center', 'center', [0 0 0], [], [], [], 1.5, [], rightRect);

% Draw timeout text
if nTimeoutsThisRun == 0
    timeoutText = 'None of your responses timed out.';
else
    rightText = ternary(nTimeoutsThisRun==1,'response was','responses were');
    timeoutText = sprintf('%d %s too slow to be counted!', nTimeoutsThisRun, rightText);
end
DrawFormattedText(offscreenWin, timeoutText, 'center', 0.65*dimensions(1), [0 0 0]);


% --- RENDER SEMICIRCLE / POLAR POINTS ---
[xc, yc] = RectCenter([0 0 dimensions]);
radius = 250;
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
Screen('DrawDots', offscreenWin, [xPoints'; yPoints'], 20, colors, [], 2);

Screen('DrawTexture', windowID, offscreenWin);
end

function out = ternary(cond, valTrue, valFalse)
if cond; out = valTrue; else; out = valFalse; end
end
