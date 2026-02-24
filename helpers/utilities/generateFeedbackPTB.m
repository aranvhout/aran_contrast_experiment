function offscreenWin = generateFeedbackPTB(dimensions, paths, runN, windowID, bgColor)
arguments
    dimensions (1,2) double
    paths string
    runN (1,1) double
    windowID double
    bgColor
end

% --- GET DATA FROM ALL PATHS IN SESSION (WITH SAME SUFFIX)
if isempty(paths); error('No runs found in session.'); end

nCorrect = 0; nTrials = 0; totalAbsBehavError = 0;
runFound = false;
for pathIdx = 1:numel(paths)
    tmpInfo = readtable(paths(pathIdx));  % read in the trialInfo table for this run
    nCorrect = nCorrect + sum(tmpInfo.nPoints);
    totalAbsBehavError = totalAbsBehavError + sum(abs(tmpInfo.behavioralError));
    nTrials = nTrials + height(tmpInfo);

    % Use the given run number to extract info for this run
    if runN == tmpInfo.runN(1)
        runFound = true;
        behavError = tmpInfo.behavioralError;  
        nCorrectThisRun = sum(tmpInfo.nPoints);  
        nTrialsThisRun = height(tmpInfo);  
        nTimeouts = sum(tmpInfo.respTimeout);  
        PT = tmpInfo.performanceThreshold(1);  
        includePT = ~isnan(PT);  
    end  
end

if runFound == false; error('Provided run number %d not found in session data.', runN); end

% INITIALISE OFFSCREEN WINDOW
% We initialise an offscreen window to draw everything to
offscreenWin = Screen('OpenOffscreenWindow', windowID, bgColor, [0 0 dimensions]);
Screen('BlendFunction', offscreenWin, GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);


% --- TEXT ---
% To draw our text centred, we define rectangles with size 0 and the coordinates that we want, to draw text inside of
% First we have to change the value of this global variable according to the docs
% global ptb_drawformattedtext_disableClipping
% ptb_drawformattedtext_disableClipping = 0;

% Initialise rectangles for left and right blocks
spread = 0.15;  % distance between centre and left/right text
leftRect = repmat([0.5-spread, 0.65].*dimensions, 1, 2);  % we repeat it to create one with size 0, so the center = the coordinates we give
rightRect = repmat([0.5+spread, 0.65].*dimensions, 1, 2);

% Draw title text
DrawFormattedText(offscreenWin, sprintf('Feedback: Run %d', runN), 'center', dimensions(2)*0.1, [0 0 0]);

% Draw left and right blocks
if includePT
    lText = sprintf('You earned\n%d points\non this run.', nCorrectThisRun);    
    rText = sprintf('You have earned\n%d total points\nthis session.', nCorrect);
else
    lText = sprintf('You responded with\n%.1f° of average error\non trials this run', sum(abs(behavError))/nTrialsThisRun);
    rText = sprintf('and\n%.1f° of average error\non trials this session.', totalAbsBehavError/nTrials);
end
DrawFormattedText(offscreenWin, lText, 'center', 'center', [0 0 0], [], [], [], 1.5, [], leftRect);
DrawFormattedText(offscreenWin, rText, 'center', 'center', [0 0 0], [], [], [], 1.5, [], rightRect);

% Draw timeout text
if nTimeouts == 0
    timeoutText = 'None of your responses timed out.';
else
    rText = ternary(nTimeouts==1,'response was','responses were');
    timeoutText = sprintf('%d %s too slow to be counted!', nTimeouts, rText);
end
DrawFormattedText(offscreenWin, timeoutText, 'center', 0.65*dimensions(1), [0 0 0]);


% --- SEMICIRCLE / POLAR POINTS ---
[xc, yc] = RectCenter([0 0 dimensions]);
radius = 250;
arcStart = -90; arcEnd = 90;
Screen('FillArc', offscreenWin, [150 150 150], [xc-radius yc-radius xc+radius yc+radius], arcStart, arcEnd-arcStart);

% --- REWARD THRESHOLD ---
if includePT
    Screen('FillArc', offscreenWin, [50 120 30 255], [xc-radius yc-radius xc+radius yc+radius], -PT, 2*PT);
end

% polar scatter points
theta = deg2rad(behavError);
xPoints = xc + radius*sin(theta);
yPoints = yc - radius*cos(theta);

% Draw dots with colours according to whether they were correct or not
colors = repmat([25 50 100 150]', 1, length(theta)); % default color
outIdx = abs(behavError) > PT; % indices outside the PT
colors(:, outIdx) = repmat([100 25 25 150]', 1, sum(outIdx)); % red for outside
Screen('DrawDots', offscreenWin, [xPoints'; yPoints'], 20, colors, [], 2);

Screen('DrawTexture', windowID, offscreenWin);
end

function out = ternary(cond, valTrue, valFalse)
if cond; out = valTrue; else; out = valFalse; end
end
