function [X, Y] = genCentredCoords(r)
% GENCENTREDCOORDS Generate coordinate matrices centered around origin
%   [X, Y] = GENCENTREDCOORDS(r) generates two matrices X and Y, containing x- and 
%   y-coordinates of point (i, j) in a square grid of size 2r x 2r,  and centered 
%   around the origin (0,0). Each pixel is treated as a 1x1 unit with  its center at
%   (0.5, 0.5) relative to the pixel's corner.
%
%   Examples:
%   [X, Y] = GENCENTREDCOORDS(2) generates 4x4 coordinate matrices centered 
%   at (0,0) spanning from -1.5 to 1.5 in both dimensions.
%
%   RR 25.04.13

arguments
    r (1,1) double {mustBeNumeric};  % Radius of the square in pixels
end

% We pull in our bounds by 0.5 to represent that each pixel is 1x1, so its centre is at (0.5, 0.5)
[left, right] = deal(-r + 0.5, r - 0.5);

% Generate our 1D coordinates system, with 2*r n points
coords1d = linspace(left, right, 2*r);

% Generate centred meshgrid coordinates
[X,Y] = meshgrid(coords1d, coords1d);

end