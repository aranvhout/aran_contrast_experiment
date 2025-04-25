classdef Monitors
%MONITORS Enumeration for monitor information

enumeration
    % DCCN office, right monitor
    officeRight(1, 60, [52.5, 29.5], [1920, 1080], 70, "")

    % Behavioral lab 2, CRT screen
    bhvLab2    (2, 60, [37.5, 30.0], [1280, 1024], 47, "25.04.14-Frida-bhvlab2.mat")
end
properties
    screenNumber
    framerate
    screenDimCm
    screenDimPx
    screenDistCm
    calibrationFilepath
    pixPerDeg
end
methods
    function c = Monitors(scrNum, fr, dmCm, dmPx, dstCm, calibFP)
        [c.screenNumber, c.framerate, c.screenDimCm, c.screenDimPx, c.screenDistCm, c.calibrationFilepath] = deal(scrNum, fr, dmCm, dmPx, dstCm, calibFP);
        c.pixPerDeg = getDva(dmCm, dmPx, dstCm);
    end
end

end

function [pixPerDeg] = getDva(screenDimCm, screenDimPx, screenDistCm)
    pixPerCm = screenDimPx(1) / screenDimCm(1);
    distPx = screenDistCm * pixPerCm;  % Express distance in pixels
    pixPerDeg = 2 * distPx * tan(deg2rad(0.5));  % Use trig to calculate opposite side of triangle
end