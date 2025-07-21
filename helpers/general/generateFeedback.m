% TODO fix bug when every trial in a run timesout (because there is no valid data, only inf)
% Check how it works when only one is considered infinite; does this affect the mean? Maybe it's auto excluded.
% ALSO WE COULD TURN THIS INTO A CLASS, WITH SPLIT FUNCTIONS 'GETFEEDBACKDATA' AND 'GENERATEFEEDBACK' (OR SIMILAR)

function figOut = generateFeedback(dimensions, fileHandler, nTrials, rewardThreshold, pixTextSize, behavErrors, asTexture)
arguments
    dimensions (1, 2) double       % [width, height] in normalized units
    fileHandler  BIDSFileHandler   % File handler to get paths and other info
    nTrials      double            % Number of trials in the run
    rewardThreshold double         % Reward threshold for the current run (degrees)
    pixTextSize  double            % Font size for text in pixels
    behavErrors (:, :) double = [] % Provided data, i.e. fake sample data
    asTexture logical = true       % Whether to render as texture or normal figure
end

% --- PROCESS DATA ---
% Load data from file if not provided
if isempty(behavErrors)
    % First we load data for all runs in the session (INCLUDING current run because data is already saved)
    paths = fileHandler.allPathsInSession(); n = numel(paths);
    if n == 0; error('No runs found in session. Please check the file handler and ensure data is saved correctly.'); end

    % Load all previous runs and store relevant info in arrays
    behavErrors = NaN(nTrials, n);  % preallocate for behavioral errors
    for i = 1:n
        tmpRun = load(paths(i), 'g', 'tInfo');
        tmpRT = tmpRun.tInfo.rewardThreshold(1);

        if tmpRT ~= rewardThreshold; continue; end  % only plot runs with the same reward threshold
        if nTrials ~= tmpRun.g.nTrialsInRun; error('Number of trials in each run is not the same. Please check the data files.'); end

        behavErrors(:, i) = tmpRun.tInfo.behavioralError;
    end
end

% Process the behavioral errors data to get nCorrect
nRuns = size(behavErrors, 2);
thisBehavError = behavErrors(:, end);  % get reference to current run
nCorrect = sum(abs(behavErrors(:)) <= rewardThreshold); nTrials = numel(behavErrors);
nCorrectThisRun = sum(abs(thisBehavError) <= rewardThreshold); nTrialsThisRun = numel(thisBehavError);


% --- GENERATE FIGURE --- 
% Initialise the figure (displaying fullscreen on experimental screen)
bgColor = [0.7, 0.7, 0.7];
fontColor = [0 0 0];  % white font color
fig = figure(Units='pixels', Position=[0 0 dimensions], Color=bgColor);
set(fig,'Visible','off')

% FIGURE VARIABLES
% Polar plot parameters
pp.width = 0.55;
pp.yOffset = -0.05;
pp.pos = [(1-pp.width)/2, pp.yOffset, pp.width, 1];
pp.pointSize = 100;
pp.faceColor = [0.1 0.2 0.4];
pp.pointOpacity = 0.7;
annotate(0.5, 0.15, 'Visualization for this run', 'normal', pixTextSize, fontColor);

% Reward threshold parameters 
rt.color = [0 1 0];
rt.opacity = 0.2;
rt.valRad = deg2rad(rewardThreshold);

% Generate the polar axes and limit to half the circle
pax = polaraxes(Position = pp.pos); % Expliclty create polar axes
% set(gcf, 'color', [1 1 0])
polarscatter(deg2rad(thisBehavError), ones(nTrialsThisRun, 1), ...
    pp.pointSize, pp.faceColor, 'filled', ...
    MarkerFaceAlpha = pp.pointOpacity ...
);
pax.Color = [0.8, 0.8, 0.8];

% Limit the axes to half the circle
pax.ThetaZeroLocation = 'top';
pax.ThetaDir = 'clockwise';
pax.ThetaLim = [-90, 90];
pax.RAxis.TickLabels = [];
pax.ThetaAxis.TickValues = [-90, 90];


% Draw the reward threshold wedge
thetaregion(-rt.valRad, rt.valRad, FaceColor=rt.color, FaceAlpha=rt.opacity);
rlim([0 1]);

% Genetate the text
annotate(0.5, 0.95, sprintf('Feedback: run %d of %d', fileHandler.runN, nRuns),'bold', pixTextSize*(4/5), fontColor);
genText(0.3, 'Overall performance for this difficulty', nCorrect, nTrials);
genText(0.7, 'Performance for this run', nCorrectThisRun, nTrialsThisRun);

% Convert to texture if a windowID is provided
% Assumes that the size is set to the entire size of the window
if asTexture
    drawnow;  % ensure the figure is drawn before converting to texture
    figOut = getframe(fig);
    figOut = figOut.cdata;  % TODO maybe can combine?
else
    % Make the figure visible
    set(fig,'Visible', 'on')
    figOut = fig;  % return the figure
end



% HELPER FUNCTIONS TO GENERATE TEXT
function genText(xPos, titleText, nCorrect, nTrials)
    subtitleText = sprintf('%.0f%% correct (%d/%d trials)', (nCorrect/nTrials)*100, nCorrect, nTrials);

    % Generate title and subtitle
    annotate(xPos, 0.85, titleText, "normal", pixTextSize*(4/5), fontColor);
    annotate(xPos, 0.80, subtitleText, "bold", pixTextSize, fontColor);
end
function ann = annotate(xPos, yPos, text, fontWeight, fontSize, fontColor)
    ann = annotation(fig, 'textbox', [xPos, yPos, 0, 0], ... 
        String = text, ...
        FontWeight = fontWeight, ...
        FontSize = fontSize, ...
        Color = fontColor, ...
        HorizontalAlignment = 'center', ... % Center text horizontally at x_pos_norm
        VerticalAlignment = 'middle', ...   % Center text vertically at y_pos_norm
        FitBoxToText = 'on', ...            % Adjust box size to text
        EdgeColor = 'none', ...             % No border around the text
        Units = 'normalized' ...            % Use normalized units for positioning
    );    
end
end
