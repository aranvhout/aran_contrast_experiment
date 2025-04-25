classdef Monitors
%RESPONSESTATE Enumeration for monitor information
    properties
       framerate
       screenDimCm
       screenDimPx
       screenDistCm
       calibrationFilepath
       pixPerDeg
    end
    enumeration
        % DCCN office right monitor
        officeRight(60, [52.5, 29.5], [1920, 1080], 70, "")
        bhvLab2    (60, [37.5, 30.0], [1280, 1024], 47, "25.04.14-Frida-bhvlab2.mat")
    end
    methods
        function c = Monitors(fr, dmCm, dmPx, dstCm, calibFP)
           c.framerate = fr;
           c.screenDimCm = dmCm;
           c.screenDimPx = dmPx;
           c.screenDistCm = dstCm;
           c.calibrationFilepath = calibFP;
           c.pixPerDeg = getDva(dmCm, dmPx, dstCm);
        end
    end
end

function [pixPerDeg] = getDva(screenDimCm, screenDimPx, screenDistCm)
    pixPerCm = screenDimPx(1) / screenDimCm(1);
    distPx = screenDistCm * pixPerCm;  % Express distance in pixels
    pixPerDeg = 2 * distPx * tan(deg2rad(0.5));  % Use trig to calculate opposite side of triangle
end