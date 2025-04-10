function keyInfo = returnKeyInfo(k, keyInfo)

    % KEYINFO STATES: invalid (0), downThisFrame (1), currentlyPressed (2), upThisFrame (3)
    arguments
        k struct
        keyInfo struct = null;
    end
    
    % Define basic key structure
    baseStruct = struct('key', NaN, 'state', 0, 'tStart', NaN);
    if isempty(fieldnames(keyInfo)); keyInfo = baseStruct; end
        
    % Check if key was pressed for the first time this frame
    [keyIsDown, currTime, keys] = getKey();
    if (ismember(keyInfo.state, [0, 3])) && (keyIsDown) && (length(keys) == 1) && (ismember(keys, [k.leftKeyCode, k.rightKeyCode]))
        keyInfo.state = 1;
        keyInfo.key = keys;
        keyInfo.tStart = currTime;
    
    % If key was already pressed, see if it has been released
    elseif (~keyIsDown) && (ismember(keyInfo.state, [1,2])) && (~ismember(keyInfo.key, keys))
        keyInfo.state = 3;
    
    % If key is STILL pressed, handle logic
    elseif (keyIsDown) && (ismember(keyInfo.key, keys))
        keyInfo.state = 2;
    
    % Otherwise we reset the key
    else
        keyInfo = baseStruct;
    end
    
    end