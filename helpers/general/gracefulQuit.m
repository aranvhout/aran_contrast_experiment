function gracefulQuit(d, eyetracker, error)
    arguments
        d struct
        eyetracker = []
        error = []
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
    hasError = exist('expError', 'var') && ~isempty(error);
    if ~hasError; return; end

    % Special case for user abort errors
    if strcmp(error.identifier, 'exp:userabort'); fprintf('\nExperimented aborted by user.\n'); return; end
    
    % Handle errors passed as arguments differently
    if isempty(error.stack); throw(error)
    else; rethrow(error); end
end