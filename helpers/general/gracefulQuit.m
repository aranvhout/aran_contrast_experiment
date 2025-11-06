function gracefulQuit(d, eyetracker, expError)
    arguments
        d struct
        eyetracker = []
        expError = []
    end

    % Reload the original lookup table
    try
        if ~isnan(d.hardwareCLUT); Screen('LoadCLUT', d.windowID, d.hardwareCLUT); end
    catch lookupError; disp('Error when reloading original CLUT!')
    end

    % Abort eyetracking session if running
    if ~isempty(eyetracker); eyetracker.shutdown(); end

    % Reset settings
    ShowCursor;
    Screen('Close'); Screen('CloseAll');
    ListenChar; ListenChar(0);

    % Rethrow any error that occurred
    hasError = exist('expError', 'var') && ~isempty(expError);
    if ~hasError; return; end

    % Special case for user abort errors
    if strcmp(expError.identifier, 'exp:userabort'); fprintf('\nExperimented aborted by user.\n'); return; end
    
    % Handle errors passed as arguments differently
    if isempty(expError.stack); throw(expError)
    else; rethrow(expError); end
end