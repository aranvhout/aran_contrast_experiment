function [image] = createGaborImage(frequency, angle, phase, radius, mask, amp, mean)
% CREATEGABOR  Create a Gabor grating pattern
%
%   [IMAGE] = createGabor(RADIUS, FREQUENCY, ANGLE, PHASE, MEAN, AMP, MASK) creates a 
%   2D Gabor grating pattern with specified spatial frequency, orientation, 
%   phase, and intensity parameters.
%
% Returns:
%   IMAGE - Matrix [2*RADIUS x 2*RADIUS]. Gabor grating image with values 
%         ranging from MEAN-AMP to MEAN+AMP.
%
%   RR 2025.04.13

arguments
    frequency (1, 1) {mustBeNumeric}    % Grating frequency (cycles/pixel)
    angle (1, 1) {mustBeNumeric}        % Angle of grating in degrees, from positive vertical
    phase (1, 1) {mustBeNumeric}        % Phase of the sine wave
    radius (1, 1) {mustBeNumeric}       % Gabor radius (pixels). If 0, uses size of the mask (/2).
    mask (:, :) {mustBeNumeric} = []    % Mask to apply to the Gabor (optional)
    amp (1, 1) {mustBeNumeric} = 1      % Amplitude of the sine wave (abs. contrast from brightest to darkest)
    mean (1, 1) {mustBeNumeric} = 0     % Mean contrast level of the Gabor
end
    if radius == 0; width = size(mask, 1); else; width = 2 * radius; end  % image width

    % Assign default value to mask and check it is the same size as our meshgrid
    if isempty(mask); mask = ones(width, width); end
    if (size(mask, 1) ~= width || size(mask, 2) ~= width)
        error('Mask must be the same size as the Gabor image.');
    end

    % Use meshgrid to generate indexes for the image from 0 to width-1
    [X,Y] = meshgrid(0:(width-1), 0:(width-1));

    % Calculate orientation of each point
    angle = angle * (-pi/180);  % convert to radians, anticlockwise
    orientation = X*sin(angle) + Y*cos(angle);

    % Freq and orientation are both in cycles/pixel (or pixels), so convert to radians before inputting to sin
    image = (sin((frequency * orientation * 2*pi) - phase));		% make sine wave, range from -1 to 1
    % If a mask is provided, apply it to the image
    image = image .* mask; 

    % Scale from range [-1, 1] to [mean-amp, mean+amp], (within range 0-255)
    image = image*amp + mean;						
end
