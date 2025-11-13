% GENERAL CLASS TO HANDLE FILES USING BIDS STANDARD
classdef KeyHandler
properties
    keys
    quitKey
end

methods
    % Constructor
    function obj = KeyHandler(quitKey)
        obj.quitKey = quitKey;
        obj.keys = containers.Map('KeyType','double','ValueType','any');
        obj.update(true);  % initial update to see which keys are currently down, and not allow holding down keys to count as new
    end

    function obj = update(obj, reset)
        arguments
            obj (1,1) KeyHandler
            reset (1,1) logical = false
        end

        % Get current keys and handle quit
        [~, ~, currKeys] = getKey();
        handleQuit(obj.quitKey, currKeys);

        % Initialise new map for this frame
        newKeys = containers.Map('KeyType','double','ValueType','any');

        % Iterate through keys down and populate new map
        for i = 1:numel(currKeys)
            k = currKeys(i);
            downThisFrame = (~reset && ~isKey(obj.keys, k));
            newKeys(k) = struct('thisFrame', downThisFrame);
        end

        % Update map
        obj.keys = newKeys;
    end
end
end