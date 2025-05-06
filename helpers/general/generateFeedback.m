% TODO fix bug when every trial in a run timesout (because there is no valid data, only inf)
% Check how it works when only one is considered infinite; does this affect the mean? Maybe it's auto excluded.
% ALSO WE COULD TURN THIS INTO A CLASS, WITH SPLIT FUNCTIONS 'GETFEEDBACKDATA' AND 'GENERATEFEEDBACK' (OR SIMILAR)

function fig = generateFeedback(fileHandler, nTrials, screenNumber, pixTextSize)
fakeSampleData = true;
% TODO turn this to false

if ~fakeSampleData
    % First we load data for all runs in the session (INCLUDING current run because data is already saved)
    paths = fileHandler.allPathsInSession(); nRuns = numel(paths);
    if nRuns == 0; error('No runs found in session. Please check the file handler and ensure data is saved correctly.'); end

    % Load all previous runs and store relevant info in arrays
    rewardThresholds = NaN(1, nRuns);  % preallocate for reward thresholds
    behavErrors = NaN(nTrials, nRuns);  % preallocate for behavioral errors
    for i = 1:nRuns
        tmpRun = load(paths(i), 'g', 'tInfo');
        if nTrials ~= tmpRun.g.nTrials; error('Number of trials in each run is not the same. Please check the data files.'); end
        rewardThresholds(i) = tmpRun.tInfo.rewardThreshold(1);
        behavErrors(:, i) = tmpRun.tInfo.behavioralError;

        if i == nRuns
            thisBehavError = behavErrors(:, i);  % Current run
            bgColor = tmpRun.g.bgColor;  % Background color
        end
    end

    % We only want to load data with the same reward threshold as the current run, so remove all other rows
    rewardThreshold = rewardThresholds(end);  % get the reward threshold for the current run
    behavErrors = behavErrors(:, rewardThresholds == rewardThreshold);
    nRuns = size(behavErrors, 2);  % update the number of runs to the number of runs with the same reward threshold

% OTHERWISE WE FAKE SAMPLE DATA (WILL BE REMOVED)
else
    nTrials = 20;
    rewardThreshold = 10;
    sigma = deg2rad(10);  % in rad
    nRuns = 4;
    bgColor = 127;

    % Sample from the von Mises distribution and wrap to the range [-pi, pi)
    behavErrors = normrnd(0, sigma, [nTrials, nRuns]);
    behavErrors = max(min(rad2deg(behavErrors), 90), -90);  % limit to the range [-90, 90]
    thisBehavError = behavErrors(:, end);  % Current run
end
nCorrect = sum(abs(behavErrors(:)) <= rewardThreshold); nTrials = numel(behavErrors);
nCorrectThisRun = sum(abs(thisBehavError) <= rewardThreshold); nTrialsThisRun = numel(thisBehavError);

% LOAD FIGURE
% First we convert bg color to RGB
bgColor = [bgColor, bgColor, bgColor] / 255;  % Make it RGB
bgColor = [0.7, 0.7, 0.7];
fontColor = [0 0 0];  % White font color

% Initialise the figure (displaying fullscreen on experimental screen)
screens = get(0, 'MonitorPositions');
fig = figure(Position=screens(screenNumber, :), Color=bgColor);
set(fig,'Visible','off')

% FIGURE VARIABLES
% Polar plot parameters
pp.width = 0.55;
pp.yOffset = -0.15;
pp.pos = [(1-pp.width)/2, pp.yOffset, pp.width, 1];

% pp.pos = [(1-pp.dim)/2 - [0, 0.1], pp.dim];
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
