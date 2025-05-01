% --- Initialise variables ---
screenNumber = 2;
nPoints = 20;


% Polar plot parameters
pp.width = 0.4;
pp.yOffset = -0.2;
pp.pos = [(1-pp.width)/2, pp.yOffset, pp.width, 1];

% pp.pos = [(1-pp.dim)/2 - [0, 0.1], pp.dim];
pp.pointSize = 100;
pp.faceColor = [0.1 0.2 0.4];
pp.opacity = 0.8;

% Reward threshold parameters 
rt.valDeg = 7.5;
rt.color = [0 1 0];
rt.opacity = 0.2;
rt.valRad = deg2rad(rt.valDeg);

% Generate the angles and their radii (always at 1)
angleMinRad = -pi/2;
angleMaxRad = pi/2;
angles = angleMinRad + (angleMaxRad - angleMinRad) * rand(1, nPoints);

% Close existing figure, initialise figure on screen 2
close all
screens = get(0, 'MonitorPositions');
fig = figure('Position', screens(2, :));

% Generate the polar axes and limit to half the circle
pax = polaraxes(Position = pp.pos); % Expliclty create polar axes
polarscatter(angles, ones(1, nPoints), ...
    pp.pointSize, pp.faceColor, 'filled', ...
    MarkerFaceAlpha = pp.opacity ...
);

% Limit the axes to half the circle
pax.ThetaZeroLocation = 'top';
pax.ThetaDir = 'clockwise';
pax.ThetaLim = [-90, 90];
pax.RAxis.TickLabels = [];
pax.ThetaAxis.TickValues = [-90, 90];

% Add text
txt = {'Overall performance for this difficulty =', '30% (3/20 trials)'};
fontWeight = 'bold';
fontSize = 20;
fontColor = [0 0 0]; % White color

anno = annotation(fig, 'textbox', [0.5, 0.9, 0, 0], ... 
    String = sprintf('%s\n', txt{:}), ...
    FontWeight = fontWeight, ...
    FontSize = fontSize, ...
    Color = fontColor, ...
    HorizontalAlignment = 'center', ... % Center text horizontally at x_pos_norm
    VerticalAlignment = 'middle', ...   % Center text vertically at y_pos_norm
    FitBoxToText = 'on', ...            % Adjust box size to text
    EdgeColor = 'none', ...             % No border around the text
    Units = 'normalized' ...            % Use normalized units for positioning
);              

% Draw the reward threshold wedge
thetaregion(-rt.valRad, rt.valRad, FaceColor=rt.color, FaceAlpha=rt.opacity);
rlim([0 1]);