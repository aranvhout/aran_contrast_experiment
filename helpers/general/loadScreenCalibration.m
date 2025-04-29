function hardwareCLUT = loadScreenCalibration(CLUT, windowID)
    % Return if no calibration file provided
    if isnan(CLUT); warning('No calibration file provided.'); hardwareCLUT = nan; return; end
        
    % Get original CLUT and then load new one
    hardwareCLUT = Screen('LoadCLUT', windowID);
    Screen('LoadCLUT', windowID, CLUT);
end