function confDotTexture = createConfidenceDot(windowID, imageRadius, eccentricity, dotRadius, color)
%CREATECONFIDENCEDOT Create the confidence dot texture.
%
%   CONFDOTTEXTURE = createConfidenceDot(WINDOWID, IMAGERADIUS, ECCENTRICITY, DOTRADIUS, COLOR)
%
%   Modified by R.R. 2025.04.17 to create the texture within the argument

arguments
    windowID (1, 1) {mustBeNumeric};            % window ID for the screen to draw on
    imageRadius (1,1) double {mustBeNumeric};   % radius of the full image/grid, in pixels
    eccentricity (1,1) double {mustBeNumeric};  % eccentricity at which the dot should appear, in pixels
    dotRadius (1,1) double {mustBeNumeric};     % radius of the dot, in pixels
    color (1,3) double {mustBeNumeric};         % color of the dot (0-255)
end

% Shift the grid so that zero is where you want to center the dot
range_x = linspace(-imageRadius + eccentricity, imageRadius + eccentricity, imageRadius);
range_y = linspace(-imageRadius, imageRadius, imageRadius);

[x,y] = meshgrid(range_x, range_y);
[~,r] = cart2pol(x,y); 
dot = r <= dotRadius;

img = -1 * ones(size(x));
img(dot) = color;

% Generate the alpha channel, setting outside the dot to transparent
img(:, :, 2) = (img(:, :, 1) ~= -1) * 255;

% Create the texture
confDotTexture = Screen('MakeTexture', windowID, img);

end