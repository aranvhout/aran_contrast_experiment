% CLASS CONTAINING FUNCTIONS RELATED TO THE PARTICIPANT .JSON FILE. 
% USE ppJson.createMRI(subN) or ppJson.createBeh(SubN) TO CREATE A NEW FILE FOR A PARTICIPANT.
% Relies on config file and BIDSFilehandler class.
% USE ppJson.genThresholds(subN, sesID) to generate the points thresholds from a session of behavioral data.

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

% Generate the points thresholds using a sessionID
function genThresholds(subN, sesID)
    addpath(genpath('helpers'))
    g = config(true).g;

    % Get session path
    sesPath = BIDSFilehandler( ...
        projectName = g.projectName, ...
        subN = subN, ...
        sesID = sesID ...
    ).genFolderpath();

    % Get filepaths in session folder as cell array
    d = dir(sesPath); filePaths = {d(~[d.isdir]).name};

    % Extract behavioral error on each trial from each run file
    bError = cell(1, length(filePaths));
    for pathIdx = 1:length(filePaths)
        tmpPath = fullfile(sesPath, filePaths{pathIdx});

        % Add behavioral error for non-timeout trials
        tInfo = load(tmpPath).tInfo;
        bError{pathIdx} = tInfo.behavioralError(tInfo.respTimeout == 0);
    end

    % Remove trials with more than 3std of error
    bError = vertcat(bError{:});
    outlierThreshold = 3*std(bError);
    legalErrors = bError(abs(bError) <= outlierThreshold);

    % Read in the ppStruct file 
    path = ppJson.getPath(subN);
    ppStruct = ppJson.read(path);  % read existing file (ensures that it exists)

    % If value already exists, give prompt to either update or overwrite
    if isfield(ppStruct, 'thresholds')
        fprintf("Participant thresholds already exist. Overwrite? y/N:\n");
        str = input('', 's');
        if isempty(str) || ~ismember(upper(str), 'Y')
            disp('Aborting participant threshold creation.');
            return;
        end
    end

    % Calculate the point thresholds based on the desired probability correct values
    % We do this by calculating the percentiles of the absolute legal errors
    % Essentially this is the same as reading off of a cumulative distribution function
    % We directly update the ppStruct file with our calculated thresholds
    absError = abs(legalErrors);
    ppStruct.thresholds = struct( ...
        "narrowThreshold", prctile(absError, g.pCorrect.("narrowThreshold")), ...
        "wideThreshold", prctile(absError, g.pCorrect.("wideThreshold")) ...
    );

    % Write to ppStruct  file
    ppJson.write(path, ppStruct);
    fprintf("\nCalculated thresholds:\n");
    disp(ppStruct.thresholds);
    fprintf("Points thresholds successfully updated in participant's file.");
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