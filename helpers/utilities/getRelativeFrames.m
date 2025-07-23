function [relativeFrames, nFrames] = getRelativeFrames(eventLength, framerate)
%GETRELATIVEFRAMES calculates the relative frames for a given event length and framerate.
%
%   RELATIVEFRAMES = GETRELATIVEFRAMES(EVENTLENGTH, FRAMERATE) returns a vector of 
%   frametimes relative to the start of the event, as well as the number of frames.
%
%   INCLUDES THE OFFSET FRAME (which should not actually be rendered)
%
%   RR 2025.04.13

arguments
    eventLength (1,1) double {mustBeNumeric, mustBeNonnegative}  % Length of the event in seconds
    framerate (1,1) double {mustBeNumeric, mustBePositive}  % Framerate in Hz
end

nFrames = eventLength * framerate;
relativeFrames = linspace(0, eventLength, nFrames+1);

end