function handleQuit(escCode)
    [keyIsDown, ~, keyCode] = KbCheck(-3);  % Check for button presses
    key = find(keyCode);  % Find which key was pressed

    % If escape key pressed, abort experiment
    if (keyIsDown) && (length(key) == 1) && (key == escCode)
        error('Experiment aborted by user.');
    end