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

    % Checks if a key was pressed down this frame. Should be called AFTER update in the frame queue
    % If no keycode given, checks if ANY keys down this frame
    function isDownThisFrame = downThisFrame(obj, keycode)
        arguments
            obj (1,1) KeyHandler
            keycode (1,1) = nan
        end
        isDownThisFrame = false;

        % If no keycode provided, check if any keys are down this frame
        if isnan(keycode)
            if isempty(obj.keys); return; end
            klist = keys(obj.keys);  % get reference to all keys in container map as cell array
            for i = 1:numel(klist)
                k = obj.keys(klist{i});
                if k.thisFrame; isDownThisFrame = true; return; end
            end
        
        % Otherwise search for specific key
        else
            if ~isKey(obj.keys, keycode); return; end
            isDownThisFrame = obj.keys(keycode).thisFrame;
        end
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