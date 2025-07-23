function [stimTextures] = createGaborTextures(windowID, gabor, frametimes, stimContrast, stimMeanBrightness, stimContrastMod)
%CREATEGABORTEXTURES Creates a series of textures for the Gabor stimulus
%
%   [STIMTEXTURES] = createGaborTextures(WINDOWID, GABOR, S, FRAMETIMES) creates a series of textures for the Gabor stimulus.
%   The textures are generated based on the provided Gabor image, stimulus settings, and frame times.
%
%   R.R 2025.04.17

arguments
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