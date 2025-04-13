function [mask] = createGaborOpacityMask(outerRadius, innerRadius, fadeThresh)
% CREATEGABOROPACITYMASK Create circular/annular mask with faded edges
%
% Usage & Description:
%   [MASK] = createGaborOpacityMask(OUTER_RADIUS, INNER_RADIUS, FADE_THRESH)
%   Creates a circular or annular mask with linearly faded edges. The mask has
%   a value of 1 within the valid radius range and fades to 0 over the fade
%   threshold distance at both inner and outer edges.
%
% Arguments:
%   OUTER_RADIUS - Double scalar. Maximum radius of the mask in pixels. 
%   INNER_RADIUS - Double scalar. Inner radius in pixels. Set to 0 for a circle.
%   FADE_THRESH  - Double scalar. Distance over which opacity fades linearly
%                 from 1 to 0 at both inner and outer edges.
%
% Returns:
%   MASK - Matrix [2*OUTER_RADIUS x 2*OUTER_RADIUS] of opacity values (0-1).
%          Values are 1 within the valid radius range and fade linearly to 0
%          over FADE_THRESH distance at the edges.

arguments
    outerRadius (1,1) double {mustBeNumeric, mustBePositive}
    innerRadius (1,1) double {mustBeNumeric, mustBeNonnegative}
    fadeThresh (1,1) double {mustBeNumeric, mustBePositive}
end

% Generate (diam x diam) meshgrid with coordinate values centred around (0,0)
% Then we can use the distance in each coord to calculate its eccentricity
[X, Y] = genCenteredCoords(2*outerRadius);
mask = hypot(X, Y);

% Create mask which is the distance from inner / outer radius
% Then we normalise it so that fade threshold is 1, and clamp to 1 (max opacity)
inRadMask = min(abs(mask - innerRadius) / fadeThresh, 1);
outRadMask = min(abs(mask - outerRadius) / fadeThresh, 1);
fadeMask = min(inRadMask, outRadMask);

% Remove values outside of the valid ranges
mask = mask .* (mask >= innerRadius) & (mask < outerRadius);
mask = mask .* fadeMask;

end
