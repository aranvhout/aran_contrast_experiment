function img = cc2(radius, checkEccentricity, checkAngle)
arguments
    radius
    checkEccentricity
    checkAngle
end
%img = createCheckerboard(radius, sector, checkSizePolarCoords)
% Returns a bitmap image of a radial checkerboard pattern.
% The image is a square of 2*OuterRadius pixels.
%
% Parameters of wedge:
%   radius :    eccentricity of radii in pixels = [outer, inner] 
%   sector :    polar angles in degrees = [start, end] from -180 to 180
%   checkSizePolarCoords :      size of checks in log factors & degrees respectively = [eccentricity, angle]
%

checkerboard = [0 255; 255 0];
img = ones(2*radius, 2*radius) * 127;

% Define coordinates for distance from the centre
coords = -radius+0.5 : radius-0.5;    % centered around 0 - this is what it SHOULD be
coords = -radius : radius-1;          % NOT centered around 0 - MAKES IT IDENTICAL TO PREVIOUS FUNCTION

% Generate meshgrid and convert to polar
[xg, yg] = meshgrid(coords, coords);
[theta, magnitude] = cart2pol(xg, yg); 
theta = theta * 180/pi;  % convert to degrees

% Create mask of all points where distance from centre is less than radius
mask = (magnitude < radius) & (magnitude > 0);  % need second part if using old (bad!) coords

% Indices for checkerboard
eccIdx = mod(floor(log(magnitude) * checkEccentricity), 2) + 1;
angIdx = mod(floor((theta) / checkAngle), 2) + 1;

img(mask) = checkerboard(sub2ind([2 2], eccIdx(mask), angIdx(mask)));

% Flip image and mask to int8
img = flipud(img);
img = uint8(img);

end