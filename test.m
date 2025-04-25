classdef Monitors
    %RESPONSESTATE Enumeration for monitor information
        properties
           framerate
           screenDimCm
           screenDimPx
           screenDistCm
           calibrationFilepath
        end
        enumeration
            % DCCN office right monitor
            officeRight(60, [52.5, 29.5], [1920, 1080], 70, "")
            bhvLab2    (60, [52.5, 29.5], [], 70, "25.04.14-Frida-bhvlab2.mat")
        end
    end