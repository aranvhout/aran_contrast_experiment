% CLASS CONTAINING FUNCTIONS RELATED TO THE PARTICIPANT .JSON FILE. 
% USE ppJson.createMRI(subN) or ppJson.createBeh(SubN) TO CREATE A NEW FILE FOR A PARTICIPANT.
% Relies on config file and BIDSFilehandler class.
% USE ppJson.update(subN, sigmaResponse) to update the sigmaResponse field (after the first behavioral session).

classdef ppJson
methods (Static)

function path = getPath(subN)
    % Get the filepath to the current participant file
    g = config(true).g;

    % Generate the BIDS-compliant filepath using the BIDSFilehandler class
    addpath(genpath('helpers'))
    path = BIDSFilehandler( ...
        projectName = g.projectName, ...
        subN = subN, ...
        defaultSuffix = "beh.mat" ...
    ).genPath(depth=2, suffix="participant.json");
end

function create(subN, func)
    path = ppJson.getPath(subN);

    % If file exists, give prompt to either update or overwrite
    if isfile(path)
        fprintf("Participant file already exists. Overwrite? Y/N [N]:\n");
        str = input('', 's');
        if isempty(str) || ~ismember(upper(str), 'Y')
            disp('Aborting participant file creation.');
            return;
        end
    end

    % Set up the file and write it
    % Because we are creating it for the first time, we write it, read it, and write it again to ensure proper formatting
    ppStruct = func(subN); ppJson.write(path, ppStruct); ppStruct = ppJson.read(path); ppJson.write(path, ppStruct);
    disp("Participant file created successfully.");
end

% Wrappers to create MRI and behavioral participant files
function createMRI(subN); ppJson.create(subN, @setupMriPp); end
function createBeh(subN); ppJson.create(subN, @setupBehPp); end

% Update participant file with sigmaResponse and thresholds
function update(subN, sigmaResponse)
    g = config(true).g;
    path = ppJson.getPath(subN);
    ppStruct = ppJson.read(path);  % read existing file (ensures that it exists)

    % Add sigma response field
    ppStruct.sigmaResponse = sigmaResponse;
    ppStruct.thresholds = struct( ...
        "narrowThreshold", sigmaResponse * g.PTMultipliers.("narrowThreshold"), ...
        "wideThreshold", sigmaResponse * g.PTMultipliers.("wideThreshold") ...
    );

    % Set up the file and write it
    ppJson.write(path, ppStruct);
    disp("Participant file updated successfully with sigmaResponse and thresholds.");
end

function data = read(filename)
    arguments
        filename (1,1) string
    end

    % Ensure file exists
    if ~isfile(filename); error('File %s does not exist.', filename); end

    % Read it and return
    fid = fopen(filename,'r');
    raw = fread(fid, inf, '*char')';
    fclose(fid);
    data = jsondecode(raw);
end

function write(filename, ppStruct)
    arguments
        filename (1,1) string
        ppStruct (1,1) struct
    end

    % Create folder if not exist
    [folder, ~, ~] = fileparts(filename);
    if ~isempty(folder) && ~exist(folder, 'dir'); mkdir(folder); end

    % Write to file
    jsonText = jsonencode(ppStruct);
    jsonText = regexprep(jsonText, '"([^"]+)":', sprintf('\r"%s":\t', '$1'));
    jsonText = [jsonText(1:end-1) sprintf('\r') jsonText(end)];

    fid = fopen(filename, 'w');
    fwrite(fid, jsonText, 'char');
    fclose(fid);
end

end
end