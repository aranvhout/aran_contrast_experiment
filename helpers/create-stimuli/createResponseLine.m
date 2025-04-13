function [lineRect, lineTexture] = createResponseLine(windowID, lineRadius, lineWidth, innerRadius, pixPerDeg, contrastVal)    
% CREATERESPONSELINE  Create the response line texture and bounding box
%
%   [LINE_RECT, LINE_TEXTURE] = createResponseLine(WINDOW_ID, LINE_RADIUS, LINE_WIDTH, 
%   INNER_RADIUS, PIX_PER_DEG, CONTRAST_VAL) creates a response line texture with a 
%   specified radius, width, and inner cutout. The line has variable contrast and 
%   alpha channel masking for the inner radius.
%
% Returns:
%   LINE_RECT    - Vector [1x4]. Bounding box for the line texture.
%   LINE_TEXTURE - Integer. PTB texture handle for the generated line.

arguments
    windowID    (1, 1) {mustBeNumeric}  % Window ID for the screen to draw on
    lineRadius  (1, 1) {mustBeNumeric, mustBePositive}
    lineWidth   (1, 1) {mustBeNumeric, mustBePositive}
    innerRadius (1, 1) {mustBeNumeric, mustBeNonnegative}
    pixPerDeg   (1, 1) {mustBeNumeric, mustBePositive}
    contrastVal (1, 1) {mustBeNumeric}  % Contrast value (0-255)
end
% Convert degrees to pixels (also ensures even number of pixels)
[rad, width] = matsplit(deg2pix([lineRadius, lineWidth], pixPerDeg, true));

% First define the 2d bounding box for the line texture, centering rect around the origin
lineRect = CenterRect([0 0 2*rad width], Screen('Rect', windowID));

% Get proportion of the outer radius that should not be drawn (e.g., 0.25 means that the first quarter of the line radius IN BOTH DIRECTIONS from 0 is not drawn)
proportionInvisible = (innerRadius / lineRadius);

% Use abs(linspace(line)) to generate 1d array of values representing normalised distance from 0 (i.e., 1 at both edges)
% Set all values within insideRadius to 0, all others to 1, & multiply by 255 to get our alpha (opacity) channel
alpha = (abs(linspace(-1, 1, 2*rad)) > proportionInvisible) * 255;

% Now we add an initial 'colour' (/brightness) channel with our contrast val
brightness = ones(size(alpha)) * contrastVal;

% We use the 'cat' function to concatenate our two channels along the third dimension
line = cat(3, brightness, alpha);

% Draw the (1d) line texture to the screen so we can use it
lineTexture = Screen('MakeTexture', windowID, line);

end