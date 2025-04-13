function secs = waitTrigger(inScanner, escCode)
%WAITTRIGGER Wait for a trigger from the scanner or a keypress
%
%   RR 25.04.13

arguments
    inScanner (1,1) logical = true
    escCode (1,1) double = nan; % Default escape key code
end

while true
    handleQuit(escCode);
    [keyIsDown, secs, key] = getKey();
    if (~inScanner && keyIsDown) || (inScanner && any(strcmpi(key, '5%'))); break; end
end

end

