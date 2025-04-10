function [keyIsDown, currTime, key] = getKey()
% Override to KbCheck(-3) that returns key instead of keyCode

[keyIsDown, currTime, keyCode] = KbCheck(-3); % Check for button presses
key = find(keyCode); % Identify pressed key

end
