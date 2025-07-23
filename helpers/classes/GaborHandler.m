classdef GaborHandler
%GABORHANDLER Class to handle Gabor patch generation and drawing
% 
% RR 2025.07.23

properties
    opacityMask (:, :) {mustBeNumeric} = []  % Opacity mask for the Gabor stimulus
    image (:, :) {mustBeNumeric} = []        % Gabor image generated from the parameters
end

% DEFINE CLASS METHODS
methods
    % Constructor
    function obj = GaborHandler(outerRadius, innerRadius, fadeThreshold)
        obj.opacityMask = obj.createOpacityMask(outerRadius, innerRadius, fadeThreshold);
    end


    function [mask] = createOpacityMask(~, outerRadius, innerRadius, fadeThreshold)
    % CREATEGABOROPACITYMASK  Create the opacity mask for the Gabor stimuli
    %
    %   [MASK] = createGaborOpacityMask(OUTER_RADIUS, INNER_RADIUS, FADE_THRESH)
    %   Creates a circular or annular mask with linearly faded edges. The mask has
    %   a value of 1 within the valid radius range and fades to 0 over the fade
    %   threshold distance at both inner and outer edges.
    %
    % Returns:
    %   MASK - Matrix [2*OUTER_RADIUS x 2*OUTER_RADIUS] of opacity values (0-1).
    %          Values are 1 within the valid radius range and fade linearly to 0
    %          over FADE_THRESH distance at the edges.

    arguments
        ~
        outerRadius (1,1) double {mustBeNumeric, mustBePositive}  % Maximum radius of the stimulus in pixels
        innerRadius (1,1) double {mustBeNumeric, mustBeNonnegative}  % Inner radius in pixels (0 for a circle)
        fadeThreshold (1,1) double {mustBeNumeric, mustBeNonnegative}  % Distance in px over which opacity should linearly fade from 0-1
    end

    % Generate (diam x diam) meshgrid with coordinate values centred around (0,0)
    % Then we can use the distance in each coord to calculate its eccentricity
    [X, Y] = genCenteredCoords(2*outerRadius);
    mask = hypot(X, Y);

    % Create mask which is the distance from inner / outer radius
    % Then we normalise it so that fade threshold is 1, and clamp to 1 (max opacity)
    inRadMask = min(abs(mask - innerRadius) / fadeThreshold, 1);
    outRadMask = min(abs(mask - outerRadius) / fadeThreshold, 1);
    fadeMask = min(inRadMask, outRadMask);

    % Remove values outside of the valid ranges
    mask = mask .* (mask >= innerRadius) & (mask < outerRadius);
    mask = mask .* fadeMask;

    end
    

    function [image] = imageFromMask(obj, frequency, angle, phase, amp, mean)
    % CREATEGABOR  Create a Gabor grating pattern
    %
    %   [IMAGE] = createGabor(RADIUS, FREQUENCY, ANGLE, AMP, MEAN) creates a 
    %   2D Gabor grating pattern with specified spatial frequency, orientation, 
    %   phase, and intensity parameters.
    %
    % Returns:
    %   IMAGE - Matrix [2*RADIUS x 2*RADIUS]. Gabor grating image with values 
    %         ranging from MEAN-AMP to MEAN+AMP.
    %
    %   RR 2025.04.13

    arguments
        obj (1, 1) GaborHandler  % Instance of GaborHandler
        frequency (1, 1) {mustBeNumeric}    % Grating frequency (cycles/pixel)
        angle (1, 1) {mustBeNumeric}        % Angle of grating in degrees, from positive vertical
        phase (1, 1) {mustBeNumeric}        % Phase of the sine wave
        amp (1, 1) {mustBeNumeric} = 1      % Amplitude of the sine wave (abs. contrast from brightest to darkest)
        mean (1, 1) {mustBeNumeric} = 0     % Mean contrast level of the Gabor
    end
        mask = obj.opacityMask; width = size(mask, 1);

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


    function [stimTextures] = createTextures(~, windowID, gabor, frametimes, stimContrast, stimMeanBrightness, stimContrastMod)
    %createTextures Creates a series of textures for the Gabor stimulus
    %
    %   [STIMTEXTURES] = createTextures(WINDOWID, GABOR, S, FRAMETIMES) creates a series of textures for the Gabor stimulus.
    %   The textures are generated based on the provided Gabor image, stimulus settings, and frame times.
    %
    %   R.R 2025.04.17

    arguments
        ~
        windowID (1, 1) {mustBeNumeric}             % Window ID for the display
        gabor (:, :) {mustBeNumeric}                % Gabor image matrix
        frametimes (1, :) {mustBeNumeric}           % Frame times for the stimulus. One texture is drawn per frametime
        stimContrast (1, 1) {mustBeNumeric}              % Amplitude of the Gabor stimulus
        stimMeanBrightness (1, 1) {mustBeNumeric}   % Mean brightness of the Gabor stimulus
        stimContrastMod (1, 1) {mustBeNumeric}      % Contrast modulation frequency of the Gabor stimulus
    end

    % Intialise stimTextures
    nFrames = length(frametimes);
    stimTextures = zeros(1, nFrames);

    % Generate the contrast in terms of angular frequency
    % sin(integer * 2pi) is always 0 (sin range [-1, 1]); because frametimes are in seconds, this means it would do one full cycle per second
    % contrast modulation allows us to change the speed of this (e.g. 2 = 2 cycles per second)
    % Multiply by stim amplitude (contrast * mean brightness) to get in range (0, 255)
    % Then we add the mean brightness to get the final values in range (mean - amp, mean + amp)
    for frameIdx = 1 : nFrames
        amplitude = stimContrast * stimMeanBrightness * sin((2*pi) * frametimes(frameIdx) * stimContrastMod);
        currentStim = gabor * amplitude + stimMeanBrightness;
        stimTextures(frameIdx) = Screen('MakeTexture', windowID, currentStim);
    end

    end
end
end