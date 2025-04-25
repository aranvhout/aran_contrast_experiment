function [CLUT, hardwareCLUT] = loadScreenCalibration(calibrationFilepath, windowID)
    if strtrim(calibrationFilepath) == ""; warning('No calibration file provided.'); return; end
    load(calibrationFilepath, 'gamInverse');

    % We assume that we want to generate values for the full range of colour values - that is, 0 to 1
    nColors = 255;
    temptrial = linspace(0, 1, nColors)';  % gen column vector of colour levels
    CLUT = ones(256, 3);
    CLUT(1:nColors, :) = repmat(temptrial, [1 3]);
    CLUT = round(map2map(CLUT, gamInverse));  % map gamma table on somehow

    % Load table (not sure why we do it twice)
    hardwareCLUT = Screen('LoadCLUT', windowID);
    Screen('LoadCLUT', windowID, CLUT);