% TODO fix bug when every trial in a run timesout (because there is no valid data, only inf)
% Check how it works when only one is considered infinite; does this affect the mean? Maybe it's auto excluded.
% ALSO WE COULD TURN THIS INTO A CLASS, WITH SPLIT FUNCTIONS 'GETFEEDBACKDATA' AND 'GENERATEFEEDBACK' (OR SIMILAR)

function fig = generateFeedback(fileHandler, nTrials, screenNumber, rewardThreshold, pixTextSize, behavErrors)
arguments
    fileHandler  BIDSFileHandler   % File handler to get paths and other info
    nTrials      double            % Number of trials in the run
    screenNumber double            % Screen number to display the feedback on
    rewardThreshold double         % Reward threshold for the current run (degrees)
    pixTextSize  double            % Font size for text in pixels
    behavErrors (:, :) double = [] % Provided data, i.e. fake sample data
end

% --- PROCESS DATA ---
% Load data from file if not provided
disp(behavErrors)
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
        if nTrials ~= tmpRun.g.nTrials; error('Number of trials in each run is not the same. Please check the data files.'); end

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
screens = get(0, 'MonitorPositions');
fig = figure(Position=screens(screenNumber, :), Color=bgColor);
set(fig,'Visible','off')

% FIGURE VARIABLES
% Polar plot parameters
pp.width = 0.55;
pp.yOffset = -0.15;
pp.pos = [(1-pp.width)/2, pp.yOffset, pp.width, 1];

pp.pointSize = 100;
pp.faceColor = [0.1 0.2 0.4];
pp.pointOpacity = 0.7;

% Reward threshold parameters 
rt.color = [0 1 0];
rt.opacity = 0.2;
rt.valRad = deg2rad(rewardThreshold);

% Generate the polar axes and limit to half the circle
pax = polaraxes(Position = pp.pos); % Expliclty create polar axes
polarscatter(deg2rad(thisBehavError), ones(nTrialsThisRun, 1), ...
    pp.pointSize, pp.faceColor, 'filled', ...
    MarkerFaceAlpha = pp.pointOpacity ...
);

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
annotate(0.95, sprintf('Run %d of %d', fileHandler.runN, nRuns), 'bold', 20, fontColor);
genText(0.85, 'Overall performance for this difficulty', nCorrect, nTrials);
genText(0.75, 'Performance for this run', nCorrectThisRun, nTrialsThisRun);
annotate(0.65, 'Visualization for this run', 'normal', 16, fontColor);

% Make the figure visible
set(fig,'Visible', 'on')


% HELPER FUNCTIONS TO GENERATE TEXT
function genText(yPos, titleText, nCorrect, nTrials)
    % Initialise variables (can be manually changed)
    fontWeights = ["normal", "bold"];
    fontSizes = [16, 20];

    % Generate title and subtitle
    annotate(yPos, titleText, fontWeights(1), fontSizes(1), fontColor);
    subtitleText = sprintf('%.0f%% correct (%d/%d trials)', (nCorrect/nTrials)*100, nCorrect, nTrials);
    annotate(yPos - 0.03, subtitleText, fontWeights(2), fontSizes(2), fontColor);
end
function ann = annotate(yPos, text, fontWeight, fontSize, fontColor)
    ann = annotation(fig, 'textbox', [0.5, yPos, 0, 0], ... 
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
