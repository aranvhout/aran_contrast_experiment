% TODO fix bug when every trial in a run timesout (because there is no valid data, only inf)
% Check how it works when only one is considered infinite; does this affect the mean? Maybe it's auto excluded.
% ALSO WE COULD TURN THIS INTO A CLASS, WITH SPLIT FUNCTIONS 'GETFEEDBACKDATA' AND 'GENERATEFEEDBACK' (OR SIMILAR)

function figOut = generateFeedback(dimensions, fileHandler, pixTextSize, asTexture)
arguments
    dimensions (1, 2) double       % [width, height] in normalized units
    fileHandler  BIDSFHRevised   % File handler to get paths and other info
    pixTextSize  double            % Font size for text in pixels
    asTexture logical = true       % Whether to render as texture or normal figure
end

% --- PROCESS DATA ---
% Make sure that there's at least one path this session
paths = fileHandler.allPathsInSession();
if numel(paths) == 0; error('No runs found in session. Please check the file handler and ensure data is saved correctly.'); end

% Iterate through paths and take information that we need
paths = fileHandler.allPathsInSession();
nCorrect = 0; nTrials = 0; totalAbsBehavError = 0;

for pathIdx = 1:numel(paths)
    tmpInfo = load(paths(pathIdx), 'tInfo').tInfo;
    nCorrect = nCorrect + sum(tmpInfo.pointAwarded);
    totalAbsBehavError = totalAbsBehavError + sum(abs(tmpInfo.behavioralError));
    nTrials = nTrials + height(tmpInfo);

    % Handle current run
    if pathIdx == numel(paths)
        behavError = tmpInfo.behavioralError;
        nCorrectThisRun = sum(tmpInfo.pointAwarded);
        nTrialsThisRun = height(tmpInfo);
        nTimeouts = sum(tmpInfo.respTimeout);

        PT = tmpInfo.performanceThreshold(1);  % take first value as all equivalent
        includePT = ~isnan(PT);
    end
end

% --- GENERATE FIGURE --- 
% Initialise the figure (displaying fullscreen on experimental screen)
bgColor = [0.7, 0.7, 0.7];
fontColor = [0 0 0];  % white font color
fig = figure(Units='pixels', Position=[0 0 dimensions], Color=bgColor);
set(fig,'Visible','off')

% GENERATE TEXT, TOP TO BOTTOM
% Generate title text
annotate(0.5, 0.9, sprintf('Feedback: Run %d', fileHandler.runN),'bold', pixTextSize*4/5, fontColor);

% Polar plot figure goes here on the screen (not generated till later)

spread = 0.15;

if includePT
    % Generate the this run text, on the left of the middle
    annotate(0.5-spread, 0.45, "You earned", "normal", pixTextSize*4/5, fontColor);
    annotate(0.5-spread, 0.40, sprintf("%d out of 18 points", nCorrectThisRun), "bold", pixTextSize*4/5, fontColor);
    annotate(0.5-spread, 0.35, "on this run.", "normal", pixTextSize*4/5, fontColor);

    % Generate this session text, on the right of the middle
    annotate(0.5+spread, 0.45, "You have earned", "normal", pixTextSize*4/5, fontColor);
    annotate(0.5+spread, 0.40, sprintf("%d total points", nCorrect), "bold", pixTextSize*4/5, fontColor);
    annotate(0.5+spread, 0.35, "this session.", "normal", pixTextSize*4/5, fontColor);
else
    % Generate the this run text, on the left of the middle
    annotate(0.5-spread, 0.45, "You responded with", "normal", pixTextSize*4/5, fontColor);
    annotate(0.5-spread, 0.40, sprintf("%.1f° of average error", sum(abs(behavError))/nTrialsThisRun), "bold", pixTextSize*4/5, fontColor);
    annotate(0.5-spread, 0.35, "on trials this run.", "normal", pixTextSize*4/5, fontColor);

    % Generate this session text, on the right of the middle
    annotate(0.5+spread, 0.45, "and", "normal", pixTextSize*4/5, fontColor);
    annotate(0.5+spread, 0.40, sprintf("%.1f° of average error", totalAbsBehavError/nTrials), "bold", pixTextSize*4/5, fontColor);
    annotate(0.5+spread, 0.35, "on trials this session.", "normal", pixTextSize*4/5, fontColor);
end

% Generate number of timeouts text, at the bottom
if nTimeouts == 0
    text = "None of your responses timed out.";
else
    if nTimeouts == 1; rText = "response was"; else; rText = "responses were"; end
    text = sprintf("%d %s too slow\nto be counted!", nTimeouts, rText);
end
annotate(0.5, 0.12, text, "normal", pixTextSize*3/5, fontColor);

% Polar plot parameters
pp.width = 0.4;
pp.yOffset = +0.2;  % from the centre of the figure upwards, weirdly
pp.pos = [(1-pp.width)/2, pp.yOffset, pp.width, 1];
pp.pointSize = pixTextSize*3;
pp.faceColor = [0.1 0.2 0.4];
pp.pointOpacity = 0.5;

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
if includePT
    % Reward threshold parameters 
    PTstim.color = [0 1 0];
    PTstim.opacity = 0.2;
    PTstim.valRad = deg2rad(PT);

    thetaregion(-PTstim.valRad, PTstim.valRad, FaceColor=PTstim.color, FaceAlpha=PTstim.opacity);
    rlim([0 1]);
end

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
