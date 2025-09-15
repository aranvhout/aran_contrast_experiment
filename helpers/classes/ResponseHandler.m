classdef ResponseHandler
    % Store the properties as a single preallocated array
    % Then just store the headers as a list of strings, and 
    % Have a function to convert it into a table
    % Then also store the final response (probably don't need to store first specially) so that it can be used 

    % Also have a single table that you add rows to inbetween trials, with a custom function. 
    % That way you only need to define one KeyInfo object per run.
    % Remember to take this table 
properties
    acKey;
    cwKey;
    k;                  % Key codes for keys to be used

    % Current information
    currentKey = NaN;               % Key code of the current / most recent key pressed
    currentState = States.invalid;  % State of the key (see class docstring for list)
    currentOrientation = NaN;       % Orientation of the response
    currentStartT = NaN;            % Time when the current KEY PRESS started

    % Response information (updated once per response period)
    runN;             % Index of the current run
    trialN;               % Index of the current trial
    tOnset;             % Time when the response period started
    startOrientation;   % Starting orientation of the response

    % keyInfo column headers = [trialNum, eventTime, orientation, pressState (0/1)];
    keyInfo;
    currentRow = 1;     % Current row in the keyInfo array
    isConfidence;       % Flag to indicate if this is a confidence response handler
end

% DEFINE CLASS METHODS
methods
    % --- MAIN METHODS, CALLED BY EXPERIMENT ---
    % Constructor
    function obj = ResponseHandler(runIdx, nRows, k, acKey, cwKey, isConfidence)
        arguments
            runIdx (1,1) double {mustBeInteger, mustBePositive};  % Index of the current run
            nRows (1,1) double {mustBePositive};  % Number of rows to preallocate for keyInfo
            k (1,1) struct;  % Key codes for left and right keys
            acKey (1,1) double;
            cwKey (1,1) double;
            isConfidence (1,1) logical = false;  % Flag to indicate if this is a confidence response handler
        end

        obj.runN = runIdx;  % Store the run index
        obj.keyInfo = nan(nRows, 5);        % Preallocate keyInfo array
        obj.k = k;                          % Store key codes
        obj.acKey = acKey;
        obj.cwKey = cwKey;
        obj.isConfidence = isConfidence;    % Store confidence flag
    end
    
    % Called at the start of each response period
    function obj = startResponse(obj, tIdx, tOnset, startOrientation)
        % Assign values
        obj.tOnset = tOnset;
        obj.startOrientation = startOrientation;
        obj.trialN = tIdx;
    end

    % Main function, called each frame a response is occurring
    function [obj, orientation] = updateResponse(obj)
        orientation = obj.startOrientation;  % Initialise default orientation
        [keyIsDown, currTime, keys] = getKey();

        % Check for quit
        obj.handleQuit(keys);  % Check for quit key press

        % If key was pressed down this frame...
        if  keyIsDown && ...
            ismember(obj.currentState, [States.invalid]) && ...
            isscalar(keys) && ...
            ismember(keys, [obj.acKey, obj.cwKey])
            
            disp(keys)
            
            % Log current states
            obj.currentState = States.downThisFrame;
            obj.currentKey = keys;
            obj.currentStartT = currTime;

            % Add press information to keyInfo
            obj = obj.updateKeyInfo(currTime, orientation, 1);  % 1 = key pressed
        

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
            obj = obj.updateKeyInfo(currTime, orientation, 0);  % 0 = key released

            % Reset the current information
            obj = obj.resetCurrent();
        end
        
    end

    % Called at the end of each trial; generates response data table
    function [obj, keyInfoTable] = endTrial(obj)
        % Reset current values for next trial
        obj = obj.resetCurrent();

        % Convert keyInfo into a table to return data
        % Only need to send non-NaN rows to the table so we filter first
        data = obj.keyInfo(~isnan(obj.keyInfo(:, 1)), :);
        keyInfoTable = array2table(data, 'VariableNames', {'runN', 'trialN', 'eventTime', 'orientation', 'pressState'});

        % Clear keyInfo and reset the current row for the next trial
        obj.keyInfo = nan(size(obj.keyInfo));  % Clear keyInfo array
        obj.currentRow = 1;
    end

    function handleQuit(obj, keys)
        %HANDLEQUIT Check for quit key press and abort experiment. If nothing passed, performs new check.
        arguments
            obj;                     % ResponseHandler object
            keys (1,:) double = -1;  % Key code to check for quit key press
        end

        % Call external function to handle quit key press
        handleQuit(obj.k.quitKeyCode, keys);
    end

    % --- HELPER METHODS, INTERNAL ONLY ---
    % Reset current values
    function obj = resetCurrent(obj)
        obj.currentKey = NaN;
        obj.currentState = States.invalid;
        obj.currentOrientation = NaN;
        obj.currentStartT = NaN;
    end

    % Update keyInfo array
    function obj = updateKeyInfo(obj, eventTime, responseOrientation, pressState)
        relTime = eventTime - obj.tOnset;  % Calculate relative event time
        obj.keyInfo(obj.currentRow, :) = [obj.runN, obj.trialN, relTime, responseOrientation, pressState];
        obj.currentRow = obj.currentRow + 1;  % Increment the current row for the next response
    end

    % Calculate the current orientation
    function [orientation] = calcOrientation(obj, currTime, key)
        relTime = currTime - obj.currentStartT;  % Calculate relative time since response started
        if (relTime < 0); relTime = 0; end  % prevent clock inaccuracies from affecting
        
        % Calculate modifiers
        isRight = 2*(key == obj.cwKey) -1;  % Left key = -1, right key = +1
        modValue = (obj.isConfidence + 1) * 180;  % 180 degrres for response, 360 degrees for confidence
    
        % Comprised of constant scaling of exponential speed increase... really weird...
        dtAngle = 218 * relTime^(2.13);
        orientation = mod(obj.startOrientation + isRight*dtAngle, modValue);
    end
end
end

function handleQuit(quitKeyCode, keys)
    %HANDLEQUIT Check for quit key press and abort experiment. If nothing passed, performs new check.
    arguments
        quitKeyCode (1,1) double;
        keys (1,:) double = -1;  % Key code to check for quit key press
    end
    if keys == -1; [~, ~, keys] = getKey(); end
    if isscalar(keys) && (keys == quitKeyCode); error('exp:userabort', 'Experiment aborted by user.'); end
end