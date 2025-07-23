function p = displayDialogue(dialogueName, varargin)
%DISPLAYDIALOGUE Creates and displays a modal dialogue box with various controls.
% Syntax: p = DISPLAYDIALOGUE(DIALOGUENAME, control1, control2, ...)
%
% Inputs:
%   dialogueName - The text to display in the dialogue's title bar.
%   varargin     - A variable number of cell arrays, each defining one UI control.
%                  Each cell array must be in the format:
%                  {prompt, fieldName, defaultValue}
%
%                  - prompt [string]: Text label displayed to the left of the control.
%                  - fieldName [string]: A valid MATLAB variable name used as the field
%                                        name in the output struct.
%                  - defaultValue: The initial value of the control. Its data type
%                                  determines the type of control created:
%                                  - logical -> checkbox
%                                  - numeric -> numeric edit field
%                                  - string/char -> text edit field
%
% Outputs:
%   p - A struct where each field corresponds to a 'fieldName' from the input.
%       The value of each field is the value set by the user in the dialogue.
%       If the user cancels, the struct contains the original default values.

    arguments
        dialogueName (1, :) {mustBeText}
    end
    arguments (Repeating)
        varargin (1,3) cell
    end
    
    % --- Initialisation ---
    wasCancelled = false;  % Flag to check if the user cancelled the dialogue
    nFields = numel(varargin);
    width = 300;  % default width of window
    
    % Initialise the output struct with default values.
    % This ensures that if the user cancels, the defaults are returned.
    p = struct();
    for i = 1:nFields
        fieldName = varargin{i}{2}; defaultValue = varargin{i}{3};
        
        % Check that the provided fieldName is a valid variable name.
        if ~isvarname(fieldName)
            error('displayDialogue:InvalidFieldName', ...
                'The fieldName "%s" is not a valid MATLAB variable name.', fieldName);
        end
        
        p.(fieldName) = defaultValue;
    end
    
    % --- UI Figure Setup ---
    % Define the height of the figure based on the number of fields.
    figHeight = ((nFields+1) * 35);
    fig = uifigure(Name = dialogueName, ...
                   Position = [-500 -500 width figHeight], ...
                   WindowStyle ='alwaysontop', ...
                   CloseRequestFcn = @cancelCallback, ...
                   Resize = 'off', ...
                   KeyPressFcn = @keyPressCallback);
    drawnow; fig.Visible = 'off'; drawnow;
    movegui(fig, 'center');
                   
    % Use a grid layout manager for robust and automatic alignment.
    gl = uigridlayout(fig, [nFields + 1, 2]);
    gl.RowHeight = [repmat({'fit'}, 1, nFields), {'fit'}];
    gl.ColumnWidth = {'fit', '1x'};
    gl.Padding = [10 10 10 10];
    gl.RowSpacing = 10;

    % --- Create UI Controls ---
    % Loop through each input argument and create a label and a control.
    for i = 1:nFields
        prompt = varargin{i}{1}; fieldName = varargin{i}{2}; defaultValue = varargin{i}{3};
        
        % Create the prompt label on the left column.
        uilabel(gl, 'Text', prompt, 'HorizontalAlignment', 'right');
        
        % Create the appropriate input control based on the default value's type.
        % boolean -> checkbox, numeric -> numeric edit field, otherwise text edit field.
        if islogical(defaultValue); control = uicheckbox(gl, 'Text', '', 'Value', defaultValue); 
        elseif isnumeric(defaultValue); control = uieditfield(gl, 'numeric', 'Value', defaultValue);
        else; control = uieditfield(gl, 'text', 'Value', string(defaultValue)); 
        end

        % Assign the fieldName to the Tag property for easy retrieval later.
        control.Tag = fieldName;
    end

    % Create an OK button
    buttonGL = uigridlayout(gl, [1, 3], 'Padding', [0 0 0 0]);
    buttonGL.Layout.Column = 2; % Place it in the right-hand column.
    buttonGL.ColumnWidth = {'1x', 'fit', '1x'};
    uibutton(buttonGL, 'Text', 'OK', 'ButtonPushedFcn', @okCallback);

    % This weird double flicker is NECESSARY to ensure the focus works
    drawnow;
    fig.Visible = 'on';  % make it visible again, will now be focused!
    uiwait(fig);  % wait for the user to interact with the dialogue

    % After the user has interacted with the dialogue, we handle a cancel
    if wasCancelled == true
        error('displayDialogue:Cancelled', 'User cancelled the dialogue operation.')
    end

    % --- Callback Functions (Nested for Scope Access) ---
    function keyPressCallback(~, event)
        % Treat enter as ok press
        if strcmp(event.Key, 'return'); okCallback(); end

        % Treat escape as cancel press
        if strcmp(event.Key, 'escape'); cancelCallback(); end
    end
    
    function okCallback(~, ~)
        % User clicked OK, so process each field to update the struct.
        for idx = 1:nFields
            fName = varargin{idx}{2};
            % Find the control using the Tag we assigned it.
            hControl = findobj(fig, 'Tag', fName);
            % Update the struct with the control's current value.
            p.(fName) = hControl.Value;
        end
        % Resume execution and close the dialogue figure.
        uiresume(fig);
        delete(fig);
    end

    function cancelCallback(~, ~)
        wasCancelled = true;  % Set the cancellation flag
        uiresume(fig);  % Resume execution to exit the wait state
        delete(fig);  % Close the dialogue without saving changes
    end
end