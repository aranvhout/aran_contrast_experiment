function offscreenWin = showRetinotopyFeedback(path, windowID)
arguments
    path string  % paths to the trialInfo.csv tables for each run
    windowID double
end

% We hard code this as the height of the BOLDscreen (where most sessions occur)
[~, screenHeight] = Screen('WindowSize', windowID);
screenDimensions = [screenHeight screenHeight];
winRect = [0 0 screenDimensions];

% Read in the data from the path
runT = readtable(path);  % read in the trialInfo table for this run
nTargets = sum(runT.isTarget);
hits = sum((runT.Response==1) & (runT.isTarget==1));
nDistractors = sum(~runT.isTarget);
falseAlarms = sum((runT.Response==1) & (runT.isTarget==0));

% --- INITIALISE THE OFFSCREEN WINDOW ---
% We initialise an offscreen window to draw everything to
offscreenWin = Screen('OpenOffscreenWindow', windowID, 127, winRect);
Screen('TextSize', offscreenWin, round(screenHeight/32));  % Set the text size to be dependent on the window size
Screen('BlendFunction', offscreenWin, GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);

% --- RENDER THE TEXT ---
% To draw our text centred (but not in the centre of the screen), we draw it inside of rectangles with size 0 and the coordinates that we want
% Populate information about this current run and the previous run if it exists
leftText = sprintf('%.0f%%\n of targets (%d/%d)', hits/nTargets*100, hits, nTargets);
rightText = sprintf('%.0f%%\n of distractors (%d/%d)', falseAlarms/nDistractors*100, falseAlarms, nDistractors);

% Draw the text
text_height = 0.55;
spread = 0.2;  % distance between centre and left/right text
centre_text_in_rect(offscreenWin, "Responded to:",  [0.5, 0.4], screenDimensions)
centre_text_in_rect(offscreenWin, leftText,  [0.5-spread, text_height], screenDimensions)
centre_text_in_rect(offscreenWin, rightText, [0.5+spread, text_height], screenDimensions)
end

function centre_text_in_rect(win, text, rect_pos, screen_dimensions)
    % We do this by just drawing a very large rectangle
    rect = [rect_pos - 0.5, rect_pos + 0.5] .* [screen_dimensions, screen_dimensions];

    DrawFormattedText( ...
        win, ...                 % Window to draw into
        char(text), ...                % Text to draw
        'center', ...            % Horizontal position/justification
        'center', ...            % Vertical position/justification
        [0 0 0], ...             % Text colour: black
        [], ...                  % wrapat: no character-based wrapping
        [], ...                  % flipHorizontal: default (false)
        [], ...                  % flipVertical: default (false)
        1.5, ...                 % vSpacing: 1.5× normal line spacing
        [], ...                  % rightJustify: default
        rect ...             % Rectangle defining the drawing area
    );
end