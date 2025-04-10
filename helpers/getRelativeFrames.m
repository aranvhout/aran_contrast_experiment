function [relativeFrames, nFrames] = getRelativeFrames(eventLength, framerate)
% GETRELATIVEFRAMES calculates the relative frames for a given event length and framerate.
%   relativeFrames = getRelativeFrames(eventLength, framerate) returns a vector of relative frames
%   INCLUDES THE OFFSET FRAME (which should not actually be rendered)

nFrames = eventLength * framerate;
relativeFrames = linspace(0, eventLength, nFrames+1);
% relativeFrames = relativeFrames(1 : end-1);

end