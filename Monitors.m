classdef Monitors
%MONITORS Enumeration for monitor information

enumeration
    % DCCN office, right monitor
    officeRight ("DCCN Office Right monitor", 1, 60, [59.6841, 33.5723], [2560, 1440], 60, "", 37, 39, "")

    % Behavioral lab 2, CRT screen
    bhvLab2     ("Behavioural lab 2", 1, 60, [41.0, 30.5], [1024, 768], 57, "25.04.14-bhvlab2.csv", 114, 115, fullfile('instruction-images', 'instructions-arrow-keys.png'))

    % Rio home right monitor
    rioHome     ("Rio home monitor", 2, 60, [60, 40], [1920, 1200], 60, "", 37, 39, "")

    % Dummy scanner
    dummyScanner("Dummy scanner", 1, 60, [69.7344, 39.2256], [1920, 1080], 134, "", 16, 11, "")

    % Prisma fMRI scanner
    prisma      ("Prisma scanner", 1, 120, [69.84, 39.29], [1920, 1080], 144, "", 16, 11, "")
end
properties
    monitorName 
    screenNumber
    framerate
    screenDimCm
    screenDimPx
    screenDistCm
    calibrationFilepath
    pixPerDeg  % not specified manually
    CLUT  % not specified manually
    anticlockwise
    clockwise
    instructionsFilepath
end
methods
    function obj = Monitors(monitorName, scrNum, fr, dmCm, dmPx, dstCm, calibFP, acKey, cwKey, instructionsFilepath)
        [obj.monitorName, obj.screenNumber, obj.framerate, obj.screenDimCm, obj.screenDimPx, obj.screenDistCm, obj.calibrationFilepath, obj.anticlockwise, obj.clockwise, obj.instructionsFilepath] = deal(monitorName, scrNum, fr, dmCm, dmPx, dstCm, calibFP, acKey, cwKey, instructionsFilepath);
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