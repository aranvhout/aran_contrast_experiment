
while true
    oldKey = 0;  % Initialize oldKey to 0
    [keyIsDown, ~, keyCode] = KbCheck(-3);  % Check for button presses
    key = find(keyCode);  % Find which key was pressed
    if key ~= oldKey
        oldKey = key;  % Update oldKey to the current key
        disp(key)
    end
    
    Flipsecs = 0.01;  % Set the flip interval in seconds
    WaitSecs(Flipsecs);  % Wait for the specified flip interval
end