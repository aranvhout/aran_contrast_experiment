function [img] = createFixation(outerRadius, nR, bgColor, colors)
arguments
    outerRadius (1,1) double {mustBeNumeric};  % Outer px radius of the fixation dot
    nR      (1,1) double {mustBeInteger, mustBePositive};  % Number of rings
    bgColor (1,1) double {mustBeNumeric};  % Background color (0-255)
    colors  (1,2) double {mustBeNumeric} = [0, 255];  % Ring colors (0-255)
end

% Calculate radii of rings
ringBounds = (0:nR) * 1/nR * outerRadius;

% Generate (diam x diam) meshgrid with coordinate values centred around (0,0)
% Then we can use the distance in each coord to calculate its eccentricity
[X, Y] = genCenteredCoords(2*outerRadius);
eccenMap = hypot(X, Y);

% Initialise image array and iteratively fill pixels, starting from inside
img = ones(size(eccenMap))* bgColor;
for n = 1:nR
    % Calculate current ring color (subtract then add 1 to put in range [1-2])
    color = colors(1 + mod(n-1, 2));

    circle = (eccenMap >= ringBounds(n)) & (eccenMap < ringBounds(n+1));	
    img = img + (circle * (color - bgColor));
end

end
    