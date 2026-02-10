classdef ResponseHandler
    % Store the properties as a single preallocated array
    % Then just store the headers as a list of strings, and 
    % Have a function to convert it into a table
    % Then also store the final response (probably don't need to store first specially) so that it can be used 

    % Also have a single table that you add rows to inbetween trials, with a custom function. 
    % That way you only need to define one KeyInfo object per .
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
    runID;             % Index of the current run
    trialN;               % Index of the current trial
    tOnset;             % Time when the response period started
    startOrientation;   % Starting orientation of the response

    % keyInfo column headers = [trialNum, eventTime, orientation, pressState (0/1)];
    responseTable;
    currentRow = 1;     % Current row in the keyInfo array
end

% DEFINE CLASS METHODS
methods
    % --- MAIN METHODS, CALLED BY EXPERIMENT ---
    % Constructor
    function obj = ResponseHandler(runID, nRows, k, acKey, cwKey)
        arguments
            runID (1,1) {mustBeText};  % Index of the current run
            nRows (1,1) double {mustBePositive};  % Number of rows to preallocate for keyInfo FOR ONE RUN
            k (1,1) struct;  % Key codes for left and right keys
            acKey (1,1) double;
            cwKey (1,1) double;
        end

        % Preallocate the keyInfo table
        obj.responseTable = table( ...
            Size = [nRows 5], ...
            VariableTypes = {'string','int8','double', 'double', 'int8'}, ...
            VariableNames = {'runN', 'trialN', 'time', 'orientation', 'pressState'} ...
        );

        obj.runID = runID;  % Store the run index
        obj.k = k;                          % Store key codes
        obj.acKey = acKey;
        obj.cwKey = cwKey;
    end
    
    % Called at the start of each response period
    function obj = startResponse(obj, tIdx, tOnset, startOrientation)
        % Resign values to starting
        obj = obj.resetCurrent();

        % Assign values
        obj.tOnset = tOnset;
        obj.startOrientation = startOrientation;  % starting orientation before a move was made
        obj.trialN = tIdx;
    end

    function [validKeys, time] = getValidKeysPressed(obj)
        % Return the valid keys which are CURRENTLY BEING PRESSED and the current time
        [~, time, keys] = getKey();

        validKeys = [];
        if ismember(obj.acKey, keys); validKeys(end+1) = obj.acKey; end
        if ismember(obj.cwKey, keys); validKeys(end+1) = obj.cwKey; end
    end

    % Main function, called each frame a response is occurring
    % Returns the current orientation
    function [obj, orientation] = updateResponse(obj)
        orientation = obj.startOrientation;  % Initialise default orientation
        [vkeys, time] = obj.getValidKeysPressed();

        % Check for quit
        handleQuit(obj.k.quit, vkeys);  % Check for quit key press

        % If a new repsonse key was pressed down this frame...
        if (obj.currentState == States.invalid) && isscalar(vkeys)            
            % Log current states
            obj.currentState = States.currentlyPressed;
            obj.currentKey = vkeys;
            obj.currentStartT = time;

        % If the same key is still pressed down...
        elseif (obj.currentState == States.currentlyPressed) && ismember(obj.currentKey, vkeys)
            obj.currentState = States.currentlyPressed;
            orientation = obj.calcOrientation(time, obj.currentKey);

        % Finally, if the active key was released this frame....
        elseif ~ismember(obj.currentKey, vkeys) && ismember(obj.currentState, States.currentlyPressed)
            % Calculate final orientation value of movement, assign to new startOrientation, and update info
            obj.startOrientation = obj.calcOrientation(time, obj.currentKey);
            orientation = obj.startOrientation;  % update orientation because it's read out by the trial

            % Reset the current information (setting the state to invalid again and the key to NaN so that it can be triggered again by either key)
            obj = obj.resetCurrent();
        end

        % Add to the keyInfo table (even if no change, to record the current state for this frame)
        relTime = time - obj.tOnset;  % Calculate relative event time
        if obj.currentKey == obj.acKey; pressState = 0; elseif obj.currentKey == obj.cwKey; pressState = 1; else; pressState = -1; end  % Calculate press state (0 for ac, 1 for cw, -1 for no key)
        obj.responseTable(obj.currentRow, :) = {obj.runID, obj.trialN, relTime, orientation, pressState};
        obj.currentRow = obj.currentRow + 1;  % Increment the current row for the next response
    end

    % --- HELPER METHODS, INTERNAL ONLY ---
    % Reset current values
    function obj = resetCurrent(obj)
        obj.currentKey = NaN;
        obj.currentState = States.invalid;
        obj.currentOrientation = NaN;
        obj.currentStartT = NaN;
    end

    % Calculate the current orientation
    function [orientation] = calcOrientation(obj, currTime, key)
        relTime = currTime - obj.currentStartT;  % Calculate relative time since response started
        if (relTime < 0); relTime = 0; end  % prevent clock inaccuracies from affecting
        
        % Calculate modifiers
        isRight = 2*(key == obj.cwKey) -1;  % Left key = -1, right key = +1
        modValue = 180;  % 180 degrees for response, 360 degrees for confidence
    
        % Comprised of constant scaling of exponential speed increase... really weird...
        dtAngle = 218 * relTime^(2.13);
        orientation = mod(obj.startOrientation + isRight*dtAngle, modValue);
    end
end
end