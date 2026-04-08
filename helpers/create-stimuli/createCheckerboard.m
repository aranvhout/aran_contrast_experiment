function img = createCheckerboard(radius, checkEccentricity, checkAngle, invert)
arguments
    radius
    checkEccentricity
    checkAngle
    invert (1,1) logical = false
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
img = ones(2*radius, 2*radius) * 127;

% Define coordinates for distance from the centre
coords = -radius+0.5 : radius-0.5;    % centered around 0 - this is what it SHOULD be

% Generate meshgrid and convert to polar
[xg, yg] = meshgrid(coords, coords);
[theta, magnitude] = cart2pol(xg, yg); 
theta = theta * 180/pi;  % convert to degrees

% Create mask of all points where distance from centre is less than radius
mask = (magnitude < radius) & (radius > 0);  % need second part if using old (bad!) coords

% Indices for checkerboard
% Each 'idx' matrix has values of only 0 or 1, corresponding to whether it's an even or odd row/column
% Then we XOR ('exclusive' or) them together to get instances where they're not the same
% This is how we define our checkerboard along these dimensions
eccIdx = mod(floor(log(magnitude + 1e-6) * checkEccentricity), 2);  % add small val to stop log(0)
angIdx = mod(floor((theta) / checkAngle), 2);
checks = xor(eccIdx(mask), angIdx(mask));
if invert; checks = ~checks; end
img(mask) = checks*255;

% Flip image (not sure why) and convert to int8
img = flipud(img);
img = uint8(img);

end