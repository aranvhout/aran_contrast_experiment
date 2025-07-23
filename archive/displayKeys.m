function displayKeys()
    prevKeys = [];
    while true
        [keyIsDown, ~, keys] = getKey();
        if ~keyIsDown; continue; end
        if prevKeys ~= keys; disp(keys); end
        prevKeys = keys;
    end
end

function [keyIsDown, currTime, key] = getKey()
    %GETKEY Modification to KbCheck(-3) that returns the key instead of keyCode
    %
    %   [keyIsDown, currTime, key] = GETKEY() returns the key that was pressed
    %   along with the time of the key press.
    %
    %   RR 2025.04.13
    
    [keyIsDown, currTime, keyCode] = KbCheck(-3); % Check for button presses
    key = find(keyCode); % Identify pressed key
    
    end