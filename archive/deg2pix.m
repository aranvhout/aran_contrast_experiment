function pix = deg2pix(deg, pixPerDeg, roundEven)
%DEG2PIX Convert visual angle in degrees to pixels.
%
%   PIX = DEG2PIX(DEG, PIXPERDEG) converts from dva to pixels, using the provided 
%   ratio PIXPERDEG. Rounds to the nearest even integer, ensuring stimuli can be
%   positioned at the center of the screen (which also has an even number of pixels).
%
%   PIX = DEG2PIX(DEG, PIXPERDEG, ROUNDEVEN) allows you to specify whether to round to
%   an even number of pixels (true) or to the nearest integer (false).
%
%   Default value for ROUNDEVEN is true.
%
%   RR 2025.04.13

arguments
    deg (1, :) {mustBeNumeric}  % Degrees to convert
    pixPerDeg (1, 1) {mustBeNumeric}  % Pixels per degree of visual angle
    roundEven (1, 1) logical = true  % Whether to round to even number of pixels
end
if roundEven; pix = round(deg * pixPerDeg / 2) * 2;
else; pix = round(deg * pixPerDeg); end

end