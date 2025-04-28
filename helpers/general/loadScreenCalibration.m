function [CLUT, originalCLUT] = loadScreenCalibration(calibrationFilepath, windowID)    
    % Return if no calibration file is provided
    if strtrim(calibrationFilepath) == ""; warning('No calibration file provided.'); [originalCLUT, CLUT] = deal(nan); return; end
        
    % Load calibration file and calculate lookup
    originalCLUT = Screen('LoadCLUT', windowID);
    load(calibrationFilepath, 'gamInverse');
    CLUT = [gray(255); ones(1, 3)];  % concatenate a final row of 1s (for the white value?)
    CLUT = round(map2map(CLUT, gamInverse));  % map gamma table on somehow

    % Load CLUT onto the screen
    Screen('LoadCLUT', windowID, CLUT);
end