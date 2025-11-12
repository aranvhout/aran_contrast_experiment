function dist = circOriDistance(angles1, angles2)
%circOriDistance: Calculate the circular angles (distance) between two sets of orientations in degrees.
% 
%   DIST = circOriDistance(ANGLES1, ANGLES2) calculates the circular distance between two sets of angles in 
%   degrees. Returns signed angles relative to ANGLES1. Both ANGLES1 and ANGLES2 must be column vectors of 
%   the same length.
%
%   Example: 
%   circOriDistance([10, 160], [-70, 40]) = [-80, 60]
%
%   R.R 2025.04.16
arguments
    angles1 (:, 1) {mustBeNumeric} % First set of angles in degrees as column vector
    angles2 (:, 1) {mustBeNumeric} % Second set of angles in degrees as column vector
end

% Check compatible
if length(angles1) ~= length(angles2); error('Input vectors must be of the same length.'); end

% Convert to radians, calculate, then back to degrees
% To calculate we map each difference onto the unit circle, and then take the angle of the difference
% Because angle takes the smallest angle, this means that e.g. (179) will become (-1).
thetas = [angles1, angles2] * pi/90;
radDist = angle(exp(1i * diff(thetas, 1, 2)));
dist = radDist * 90/pi;

end

