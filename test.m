handleQuit()

function handleQuit(keys)
    %HANDLEQUIT Check for quit key press and abort experiment. If -1 passed, performs new check.
        if keys == -1; [~, ~, keys] = getKey(); end
        if isscalar(keys) && (keys == 72); error('Experiment aborted by user.'); end
    end

    