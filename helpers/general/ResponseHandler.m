classdef ResponseHandler
    % Store the properties as a single preallocated array
    % Then just store the headers as a list of strings, and 
    % Have a function to convert it into a table
    % Then also store the final response (probably don't need to store first specially) so that it can be used 

    % Also have a single table that you add rows to inbetween trials, with a custom function. 
    % That way you only need to define one KeyInfo object per run.
    % Remember to take this table 
    properties
        k;                  % Key codes for keys to be used

        % Current information
        currentKey;         % Key code of the current / most recent key pressed
        currentState;       % State of the key (see class docstring for list)
        currentOrientation; % Orientation of the response
        currentStartT;      % Time when the current KEY PRESS started

        % Response information (updated once per response period)
        tOnset;             % Time when the response period started
        startOrientation;   % Starting orientation of the response

        % Column headers = {'eventTime', 'responseOrientation', 'pressState' (0/1)};
        keyInfo;
        currentRow = 1;     % Current row in the keyInfo array
    end

    % Define class methods
    methods
    % Define the constructor
    function obj = ResponseHandler(nRows, k)
        obj.keyInfo = nan(nRows, 3);  % Preallocate keyInfo array
        obj.k = k;                    % Store key codes
    end

    % Define a function to start a response
    function obj = startResponse(obj, tOnset, startOrientation)
        % Reset values
        obj.currentKey = NaN;
        obj.currentState = States.invalid;

        % Assign values
        obj.tOnset = tOnset;
        obj.startOrientation = startOrientation;
    end

    % Update keyInfo array
    function obj = updateKeyInfo(obj, eventTime, responseOrientation, pressState)
        relTime = eventTime - obj.tOnset;  % Calculate relative event time
        obj.keyInfo(obj.currentRow, :) = [relTime, responseOrientation, pressState];
        obj.currentRow = obj.currentRow + 1;  % Increment the current row for the next response
    end

    % Calculate the current orientation
    function [orientation] = calcOrientation(obj, currTime, key)
        relTime = currTime - obj.currentStartT;  % Calculate relative time since response started
        if (relTime < 0); relTime = 0; end  % prevent clock inaccuracies from affecting
    
        % Comprised of constant scaling of exponential speed increase... really weird...
        dtAngle = 218 * relTime^(2.13);
    
        % Adjust orientation based on time of held down key
        if key == obj.k.leftKeyCode; orientation = obj.startOrientation - dtAngle;
        elseif key == obj.k.rightKeyCode; orientation = obj.startOrientation + dtAngle; end
    end

    % Function to update the repsonse
    function [obj, orientation] = updateResponse(obj)
        orientation = obj.startOrientation;  % Initialise default orientation
        [keyIsDown, currTime, keys] = getKey();

        % If key was pressed down this frame...
        if  keyIsDown && ...
            ismember(obj.currentState, [States.invalid]) && ...
            isscalar(keys) && ...
            ismember(keys, [obj.k.leftKeyCode, obj.k.rightKeyCode])
            
            % Log current states
            obj.currentState = States.downThisFrame;
            obj.currentKey = keys;
            obj.currentStartT = currTime;

            % Add press information to keyInfo
            obj.updateKeyInfo(currTime, orientation, 1);  % 1 = key pressed
        

        % If same key is still pressed down...
        elseif  keyIsDown && ... 
                ismember(obj.currentState, [States.downThisFrame, States.currentlyPressed]) && ...
                ismember(obj.currentKey, keys)
                
            obj.currentState = States.currentlyPressed;
            orientation = obj.calcOrientation(currTime, obj.currentKey);

        % If key was released this frame....
        elseif  ismember(obj.currentState, [States.downThisFrame, States.currentlyPressed]) && ...
                (~keyIsDown || ~ismember(obj.currentKey, keys))
            
            % Calculate final orientation value of movement, assign to new startOrientation, and update info
            [orientation, obj.startOrientation] = deal(obj.calcOrientation(currTime, obj.currentKey));
            obj.updateKeyInfo(currTime, orientation, 0);  % 0 = key released

            % Reset the key information
            obj.currentKey = NaN;
            obj.currentState = States.invalid;
            obj.currentStartT = NaN;
            obj.currentOrientation = NaN;
        end
        
    end
    end
end

