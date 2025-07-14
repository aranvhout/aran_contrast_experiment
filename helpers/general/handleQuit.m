function handleQuit(quitCode, keys)
    %HANDLEQUIT Check for quit key press and abort experiment. If nothing passed, performs new check.
    arguments
        quitCode (1,1) double;  % Default quit key code
        keys (1,:) double = -1;  % Key code to check for quit key press
    end
    if keys == -1; [~, ~, keys] = getKey(); end
    if isscalar(keys) && (keys == quitCode); error('Experiment aborted by user.'); end
end