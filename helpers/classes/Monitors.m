classdef Monitors
%MONITORS Enumeration for monitor information

enumeration
    % DCCN office, right monitor
    officeRight(1, 60, [59.6841, 33.5723], [2560, 1440], 60, "")

    % Behavioral lab 2, CRT screen
    bhvLab2    (1, 60, [37.5, 30.0], [1280, 1024], 47, "25.04.14-bhvlab2.csv")
end
properties
    screenNumber
    framerate
    screenDimCm
    screenDimPx
    screenDistCm
    calibrationFilepath
    pixPerDeg
    CLUT
end
methods
    function obj = Monitors(scrNum, fr, dmCm, dmPx, dstCm, calibFP)
        [obj.screenNumber, obj.framerate, obj.screenDimCm, obj.screenDimPx, obj.screenDistCm, obj.calibrationFilepath] = deal(scrNum, fr, dmCm, dmPx, dstCm, calibFP);
        obj.pixPerDeg = getDva(dmCm, dmPx, dstCm);

        % Assign c.CLUT if CLUT filepath given
        if strtrim(calibFP) == ""; obj.CLUT = nan;
        else; obj.CLUT = readmatrix(calibFP); end
    end
end

end

function [pixPerDeg] = getDva(screenDimCm, screenDimPx, screenDistCm)
    pixPerCm = screenDimPx(1) / screenDimCm(1);
    distPx = screenDistCm * pixPerCm;  % Express distance in pixels
    pixPerDeg = 2 * distPx * tan(deg2rad(0.5));  % Use trig to calculate opposite side of triangle
end