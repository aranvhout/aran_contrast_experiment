classdef ResponseHandler()
    % KEYINFO STATES: invalid (0), downThisFrame (1), currentlyPressed (2), upThisFrame (3)
    % Store the properties as a single preallocated array
    % Then just store the headers as a list of strings, and 
    % Have a function to convert it into a table
    % Then also store the final response (probably don't need to store first specially) so that it can be used 

    % Also have a single table that you add rows to inbetween trials, with a custom function. 
    % That way you only need to define one KeyInfo object per run.
    % Remember to take this table 
    properties
        currentKey = NaN; % Key code of the current / most recent key pressed
        currentState = 0; % State of the key (0: invalid, 1: downThisFrame, 2: currentlyPressed, 3: upThisFrame)
        tStart = NaN; % Time when the most recent key was pressed

        keyInfo = [];
    end

    % Define class methods
    methods
    % Define the constructor
    function obj = ResponseHandler()
    end

    function keyInfo = returnKeyInfo(k, keyInfo)
        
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
    end
end

