function contrastVal = calcContrastValue(contrast, bgColor)
%CALCCONTRASTVALUE Calculate contrast value based on contrast and background color.
%
%   CONTRASTVAL = CALCCONTRASTVALUE(CONTRAST, BGCOLOR) calculates a contrast
%   value by adjusting the background color value based on the given contrast.
%
%   RR 2025.04.13

arguments
    contrast (1, 1) {mustBeNumeric, mustBeNonnegative} % Contrast value (0-1)
    bgColor (1, 1) {mustBeNumeric} % Background color value (0-255)
end

contrastVal = bgColor*(1-contrast);

end