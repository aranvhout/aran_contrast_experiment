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
    end

    function obj = update(obj)
        arguments
            obj (1,1) KeyHandler
        end

        % Get current keys and handle quit
        [~, ~, currKeys] = getKey();
        handleQuit(obj.quitKey, currKeys);

        % Initialise new map for this frame
        newKeys = containers.Map('KeyType','double','ValueType','any');

        % Iterate through keys down and populate new map
        for i = 1:numel(currKeys)
            k = currKeys(i);
            newKeys(k) = struct('thisFrame', ~isKey(obj.keys, k));
        end

        % Update map
        obj.keys = newKeys;
    end
end
end