function [X, Y] = genCenteredCoords(w, h, nPoints)
%GENCENTREDCOORDS Generate coordinate matrices centered around origin
%
%   [X, Y] = GENCENTREDCOORDS(W) generates two matrices X and Y, containing x- and 
%   y-coordinates of point (i, j) in a square grid of size (WxW), and centered 
%   around the origin (0,0). Each pixel is treated as a 1x1 unit with  its center at
%   (0.5, 0.5) relative to the pixel's corner.
%
%   [X, Y] = GENCENTREDCOORDS(W, H) allows a separate height H for the rectangle.
%
%   [X, Y] = GENCENTREDCOORDS(W, H, NPOINTS) allows you to specify the number of points 
%   in the meshgrid.
%
%   W and H must be EVEN positive integers.
%
%   Examples:
%   [X, Y] = GENCENTREDCOORDS(2, 2) generates 4x4 coordinate matrices centered 
%   at (0,0) spanning from -1.5 to 1.5 in both dimensions.
%
%   RR 2025.04.13

arguments
    w (1,1) double {mustBeNumeric};             % Width of the rectangle in pixels
    h (1,1) double {mustBeNumeric} = w;         % Height of the rectangle in pixels
    nPoints (1,1) double {mustBeInteger} = w; % Number of points in the meshgrid
end

if mod(w, 2) ~= 0 || mod(h, 2) ~= 0; error('Width and height must be even integers.'); end

% We pull in our bounds by 0.5 to represent that each pixel is 1x1, so its centre is at (0.5, 0.5)
[left, right, top, bottom] = deal(-w/2 + 0.5, w/2 - 0.5, -h/2 + 0.5, h/2 - 0.5);

% Generate our 1D coordinates system, with 2*r n points
[x, y] = deal(linspace(left, right, nPoints), linspace(top, bottom, nPoints));

% Generate centred meshgrid coordinates
[X,Y] = meshgrid(x, y);

end