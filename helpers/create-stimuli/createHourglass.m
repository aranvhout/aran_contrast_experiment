function [hgBb, hgTexture, img] = createHourglass(windowID, outerRadius, angle, brightness, innerRadius, alpha, fadeThreshold)

arguments
    windowID (1, 1) {mustBeNumeric};  % Window ID for the screen to draw on
    outerRadius (1,1) double {mustBeNumeric};  % Outer px radius of the fixation dot
    angle (1,1) double {mustBeNumeric};  % Angle of the hourglass in degrees
    brightness (1,1) double {mustBeNumeric};  % Brightness of the hourglass (0-255)
    innerRadius (1,1) double {mustBeNumeric};  % Inner px radius of the fixation dot
    alpha (1,1) double {mustBeNumeric} = 1;  % Alpha value for the hourglass (0-1)
    fadeThreshold (1,1) double {mustBeNumeric} = 0;  % Fade threshold for the hourglass (px)
end
outerRadius = round(outerRadius);

% First we create the fixation bounding box (bb)
hgBb = CenterRect([0 0 2*outerRadius 2*outerRadius], Screen('Rect', windowID));

% Generate (diam x diam) meshgrid with coordinate values centred around (0,0)
% Then we can use the distance in each coord to calculate its eccentricity
[X, Y] = genCenteredCoords(2*outerRadius);

% Eccentricity mask sets all values outside the radius to 0
% Also needs to be greater than or equal to inner radius
eccentricity = hypot(X, Y);
eccenMask = eccentricity >= innerRadius & eccentricity <= outerRadius;

% Hourglass mask removes values further than angle degrees from the x-axis
% This is done by using abs(X) and abs(Y) to account for the symmetry of the hourglass
hourglassMask = rad2deg(atan2(abs(Y), abs(X))) <= angle;

% Create fade mask for the hourglass, from 0-1?
inRadMask = min(abs(eccentricity - innerRadius) / fadeThreshold, 1);
outRadMask = min(abs(eccentricity - outerRadius) / fadeThreshold, 1);
fadeMask = min(inRadMask, outRadMask);

img = brightness * ones(size(X));  % Create a blank image to draw on
img(:, :, 2) = 255 * alpha * eccenMask .* hourglassMask .* fadeMask;  % Generate alpha layer using masks

% Create the texture
hgTexture = Screen('MakeTexture', windowID, img);

end
