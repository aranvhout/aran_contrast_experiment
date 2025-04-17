function [hgBb, hgTexture] = createHourglass(windowID, outerRadius, angle, brightness, innerRadius)

arguments
    windowID (1, 1) {mustBeNumeric};  % Window ID for the screen to draw on
    outerRadius (1,1) double {mustBeNumeric};  % Outer px radius of the fixation dot
    angle (1,1) double {mustBeNumeric};  % Angle of the hourglass in degrees
    brightness (1,1) double {mustBeNumeric};  % Brightness of the hourglass (0-255)
    innerRadius (1,1) double {mustBeNumeric};  % Inner px radius of the fixation dot
end

% First we create the fixation bounding box (bb)
hgBb = CenterRect([0 0 2*outerRadius 2*outerRadius], Screen('Rect', windowID));

% Generate (diam x diam) meshgrid with coordinate values centred around (0,0)
% Then we can use the distance in each coord to calculate its eccentricity
[X, Y] = genCenteredCoords(2*outerRadius);

% Eccentricity mask sets all values outside the radius to 0
% Also needs to be greater than or equal to inner radius
eccenMask = hypot(X, Y) >= innerRadius & hypot(X, Y) <= outerRadius;

% Hourglass mask removes values further than angle degrees from the x-axis
% This is done by using abs(X) and abs(Y) to account for the symmetry of the hourglass
hourglassMask = rad2deg(atan2(abs(Y), abs(X))) <= angle;

mask = eccenMask & hourglassMask;  % Combine masks to get the hourglass shape
img = -1 * ones(size(mask));
img(mask) = brightness;
img(:,:,2) = 255 * (img(:,:,1) ~= -1);  % generate alpha channel

% Create the texture
hgTexture = Screen('MakeTexture', windowID, img);

end
