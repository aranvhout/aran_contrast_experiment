% TODO fix bug when every trial in a run timesout (because there is no valid data, only inf)
% Check how it works when only one is considered infinite; does this affect the mean? Maybe it's auto excluded.
% ALSO WE COULD TURN THIS INTO A CLASS, WITH SPLIT FUNCTIONS 'GETFEEDBACKDATA' AND 'GENERATEFEEDBACK' (OR SIMILAR)

function figOut = generateFeedback(dimensions, fileHandler, pixTextSize, asTexture)
arguments
    dimensions (1, 2) double       % [width, height] in normalized units
    fileHandler  BIDSFileHandler   % File handler to get paths and other info
    pixTextSize  double            % Font size for text in pixels
    asTexture logical = true       % Whether to render as texture or normal figure
end

% --- PROCESS DATA ---
% Make sure that there's at least one path this session
paths = fileHandler.allPathsInSession();
if numel(paths) == 0; error('No runs found in session. Please check the file handler and ensure data is saved correctly.'); end

% Use current path to get RT which we will use to filter the other paths
currentPath = fileHandler.genPath();
currInfo = load(currentPath, 'tInfo').tInfo;
rewardThreshold = unique(currInfo.rewardThreshold);  % should only be one value
if ~isscalar(rewardThreshold); error('More than one RT recorded for run %d', fileHandler.runN); end
    
% Load data from all other paths into cell array
paths = fileHandler.allPathsInSession();
paths = paths(paths ~= currentPath);

% Keep track of stats this run
behavError = currInfo.behavioralError;  % get reference to current run
nCorrectThisRun = sum(abs(behavError) <= rewardThreshold);
nTrialsThisRun = numel(behavError);

% Keep track of how many total correct and how many in other runs
nCorrect = nCorrectThisRun; nTrials = nTrialsThisRun;
for path = 1:numel(paths)
    tmpInfo = load(paths(path), 'tInfo').tInfo;
    if tmpInfo.rewardThreshold(1) ~= rewardThreshold; continue; end  % skip if RT does not match
    nCorrect = nCorrect + sum(abs(tmpInfo.behavioralError) <= rewardThreshold);
    nTrials = nTrials + height(tmpInfo);
end


% --- GENERATE FIGURE --- 
% Initialise the figure (displaying fullscreen on experimental screen)
bgColor = [0.7, 0.7, 0.7];
fontColor = [0 0 0];  % white font color
fig = figure(Units='pixels', Position=[0 0 dimensions], Color=bgColor);
set(fig,'Visible','off')

% FIGURE VARIABLES
% Generate the text
annotate(0.5, 0.9, sprintf('Feedback: Run %d', fileHandler.runN),'bold', pixTextSize, fontColor);
genText(0.5, 0.35, 'Performance for this run', nCorrectThisRun, nTrialsThisRun);
genText(0.5, 0.2, 'Performance for this reward level this session', nCorrect, nTrials);

% Polar plot parameters
pp.width = 0.4;
pp.yOffset = +0.1;  % from the centre of the figure, weirdly
pp.pos = [(1-pp.width)/2, pp.yOffset, pp.width, 1];
pp.pointSize = pixTextSize*3;
pp.faceColor = [0.1 0.2 0.4];
pp.pointOpacity = 0.5;

% Reward threshold parameters 
rt.color = [0 1 0];
rt.opacity = 0.2;
rt.valRad = deg2rad(rewardThreshold);

% Generate the polar axes and limit to half the circle
pax = polaraxes(Position = pp.pos); % Expliclty create polar axes
% set(gcf, 'color', [1 1 0])
polarscatter(deg2rad(behavError), ones(nTrialsThisRun, 1), ...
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
function genText(xPos, yPos, titleText, nCorrect, nTrials)
    subtitleText = sprintf('%.0f%% correct (%d/%d trials)', (nCorrect/nTrials)*100, nCorrect, nTrials);

    % Generate title and subtitle
    annotate(xPos, yPos, titleText, "normal", pixTextSize*(4/5), fontColor);
    annotate(xPos, yPos-0.05, subtitleText, "bold", pixTextSize, fontColor);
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
