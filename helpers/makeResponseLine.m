function img = makeResponseLine(iw, ih, diamPix, innerRadius, outerRadius, pixPerDeg)
%UNTITLED Summary of this function goes here
%   Detailed explanation goes here
arguments
    iw (1, 1) {mustBeNumeric}  % Image width in pixels
    ih (1, 1) {mustBeNumeric}  % Image height in pixels
    diamPix (1, 1) {mustBeNumeric} = 1  % Diameter of the line in pixels
    innerRadius (1, 1) {mustBeNumeric} = 0  % Inner radius in degrees
    outerRadius (1, 1) {mustBeNumeric} = inf  % Outer radius in degrees
    pixPerDeg (1, 1) {mustBeNumeric} = 1  % Pixels per degree of visual angle
end

% If pixPerDeg given, convert values into degrees
% Otherwise, it will be set to 1, so nothing is changed
innerRadius = innerRadius * pixPerDeg; 
outerRadius = outerRadius * pixPerDeg;

% All values should be even, to make sure they are centered in the screen
iw = roundEven(iw);
ih = roundEven(ih);
diamPix = roundEven(diamPix);

% Generate the line image
range_x = linspace(iw/-2, iw/2, iw);
range_y = linspace(ih/-2, ih/2, ih);
[x, y] = meshgrid(range_x, range_y);
img = (y > (0-diamPix/2) & y < (diamPix/2));

eccen = sqrt(x.^2 + y.^2);
img(eccen > outerRadius | eccen < innerRadius) = 0;



end

function evenresult = roundEven(input)
    %ROUNDEVEN Rounds each input to the nearest even integer.
    arguments
        input (1, :) {mustBeNumeric} % Default changed for clarity if needed
    end
    
    % Divide by 2, round, multiply by 2. Vectorized.
    evenresult = round(input / 2) * 2;
end
    
