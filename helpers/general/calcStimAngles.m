function angles = calcStimAngles(n)
%CALCSTIMANGLES Calculates a set of n 'balanced' integer-value stimulus orientations.
%
%   ANGLES = CALCSTIMANGLES(N) calculates a set of n stimulus orientations
%   that are evenly distributed across the range of possible orientations
%   (1 to 2pi radians). The function divides the full range of orientations
%   into n equal-width bins and selects one integer value randomly from
%   within each bin.
%
%   Outputs:
%       ANGLES (array): A 1xn array of integer-value stimulus orientations. Angles are in RADIANS, 
%       calculated COUNTERCLOCKWISE from the POSITIVE HORIZONTAL.
%
%   Example:
%       ANGLES = CALCSTIMANGLES(4); % Generates 4 balanced stimulus angles
%
%   RR 25.04.09

arguments
    n (1,1) double {mustBeInteger, mustBePositive} = 2; % Number of trials in the run
end

% Check for legal argument
if ((n >= 180) && (mod(n, 180) ~= 0)) || (mod(180, n) ~= 0)
    error('Number of angles must be a factor of 180 or less than 180.')
end

binWidth = ceil(180 / n); % Calculate bin size
lBounds = cumsum(repmat(binWidth, n, 1)) - binWidth;  % Get start of each bin

% Generate a random number from (0 : binWidth - 1) and add to each bin start
% Then shuffle to randomise the order
angles = arrayfun(@(x) randi(binWidth) + x - 1, lBounds);
angles = Shuffle(angles);

% Convert to radians
% Why is it minus?
angles = angles * (-pi/180);

end