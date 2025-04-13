function [fixBb, fixTexture] = createFixation(windowID, outerRadius, nR, bgColor, scalingFactor, colors)
% CREATEFIXATION  Create the bull's eye fixation texture an centred bounding box
%
%   [FIX_BB, FIX_TEXTURE] = createFixation(WINDOW_ID, OUTER_RADIUS, N_R, BG_COLOR, 
%   SCALING_FACTOR, COLORS)
%   Creates a bull's eye fixation texture with alternating colored rings and
%   alpha channel masking for the background color.
%
% Returns:
%   FIX_BB      - Vector [1x4]. Bounding box for the fixation texture.
%   FIX_TEXTURE - Integer. PTB texture handle for the generated fixation.

arguments
    windowID (1, 1) {mustBeNumeric};  % Window ID for the screen to draw on
    outerRadius (1,1) double {mustBeNumeric};  % Outer px radius of the fixation dot
    nR      (1,1) double {mustBeInteger, mustBePositive};  % Number of rings
    bgColor (1,1) double {mustBeNumeric};  % Background color (0-255)
    scalingFactor (1,1) double {mustBeNumeric} = 2^0;  % Scaling factor for the fixation texture
    colors  (1,2) double {mustBeNumeric} = [0, 255];  % Ring colors (0-255)
end

% First we create the fixation bounding box (bb)
fixBb = CenterRect([0 0 2*outerRadius 2*outerRadius], Screen('Rect', windowID));

% Calculate radii of rings
ringBounds = (0:nR) * 1/nR * outerRadius;

% Generate (diam x diam) meshgrid with coordinate values centred around (0,0)
% Then we can use the distance in each coord to calculate its eccentricity
[X, Y] = genCenteredCoords(2*outerRadius, 2*outerRadius, 2*outerRadius*scalingFactor);
eccenMap = hypot(X, Y);

% Initialise image array and iteratively fill pixels, starting from inside
fixImage = ones(size(eccenMap))* bgColor;
for n = 1:nR
    % Calculate current ring color (subtract then add 1 to put in range [1-2])
    color = colors(1 + mod(n-1, 2));

    circle = (eccenMap >= ringBounds(n)) & (eccenMap < ringBounds(n+1));	
    fixImage = fixImage + (circle * (color - bgColor));
end

% Now we add the alpha (opacity) channel, setting the alpha value to 0 for the background color and 255 for everything else
% Then we can make the texture
fixImage(:,:,2) = 255 * (fixImage(:,:,1) ~= bgColor);
fixTexture = Screen('MakeTexture', windowID, fixImage);

end
