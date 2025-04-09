function p = showDialogue(dialogueName, fieldNames, prompts, defaults, skipDialogue)
    arguments
        dialogueName (1, :) {mustBeText}
        fieldNames (1,:) cell
        prompts (1,:) cell
        defaults (1,:) cell
        skipDialogue (1,1) logical = false
    end
    
% Check that all arguments are the same size
n = numel(fieldNames);
if n ~= numel(prompts) || n ~= numel(defaults); error('fieldNames, prompts, and defaults must have the same number of elements.'); end

% Initialise struct with default values; return struct if skip is set to true
p = struct();
for i = 1:n; p.(fieldNames{i}) = defaults{i}; end
if skipDialogue == true; return; end

% Iterate through each element (column) of paramConfig and assign types
[types, defaultDisplays] = deal(cell(1, n));
for i = 1:n
    if isnumeric(defaults{i})
        defaultDisplays{i} = num2str(defaults{i});
        types{i} = "double";
    elseif islogical(defaults{i})
        types{i} = "logical";
        if defaults{i}; defaultDisplays{i} = 'y';
        else; defaultDisplays{i} = 'n'; end
    else
        types{i} = "string";
        defaultDisplays{i} = char(defaults{i});
    end
end

% --- Open Initial Settings Dialogue ---
% Have to pass the struct fields explicitly as cell arrays or each value is passed as distinct argument
rsp = inputdlg(prompts, dialogueName, 1, defaultDisplays);

% Return defaults if user quit out
if isempty(rsp); return; end  
    
% User clicked OK, process each field
for i = 1:n
    responseStr = string(strtrim(rsp{i})); % Trim whitespace
    if isempty(responseStr) || (responseStr == defaultDisplays{i}); continue; end

    % Convert back to correct format
    if types{i} == "logical"
        if ismember(lower(responseStr), ["true", "y"])
            p.(fieldNames{i}) = true;
        elseif ismember(lower(responseStr), ["false", "n"])
            p.(fieldNames{i}) = false;
        else
            % Handle invalid input (e.g., throw an error or use a default value)
            error('Invalid logical input string: %s', responseStr);
        end
    elseif types{i} == "double"
        p.(fieldNames{i}) = str2double(responseStr);
    else
        p.(fieldNames{i}) = responseStr;
    end
end

    % Return the parameters
    disp('Parameter update complete.');
end