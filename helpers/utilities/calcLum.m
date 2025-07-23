function lum = calcLum(contrast, brightness, bgColor)
%CALCLUM Calculate luminance based on contrast, brightness, and background color.
%
%   LUM = CALCLUM(CONTRAST, BRIGHTNESS, BGCOLOR) calculates the luminance
%   based on the given contrast, brightness, and background color values.
%
%   RR 2025.04.13

arguments
    contrast (1, 1) {mustBeNumeric, mustBeNonnegative} % Contrast value (0-1)
    brightness (1, 1) {mustBeNumeric} % Brightness value (0-255)
    bgColor (1, 1) {mustBeNumeric} % Background color value (0-255)
end

    lum = (contrast * brightness) + ((1 - contrast) * bgColor);