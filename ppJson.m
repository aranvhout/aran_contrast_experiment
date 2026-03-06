% CLASS CONTAINING FUNCTIONS RELATED TO THE PARTICIPANT .JSON FILE. 
% USE ppJson.createMRI(subID) or ppJson.createBeh(SubN) TO CREATE A NEW FILE FOR A PARTICIPANT.
% Relies on config file and BIDSFilehandler class.
% USE ppJson.genThresholds(subID, sesID) to generate the points thresholds from a session of behavioral data.

classdef ppJson
methods (Static)

function path = getPath(subID)
    % Get the filepath to the current participant file
    g = config(true).g;

    % Generate the BIDS-compliant filepath using the BIDSFilehandler class
    addpath(genpath('helpers'))
    path = BIDSFilehandler( ...
        projectName = g.projectName, ...
        subID = subID, ...
        defaultSuffix = "beh.mat" ...
    ).genPath(depth=2, suffix="participant.json");
end

% Helper function called by createMRI and createBeh to create the participant file
function create(subID, func)
    path = ppJson.getPath(subID);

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
    ppStruct = func(subID); ppJson.write(path, ppStruct); ppStruct = ppJson.read(path); ppJson.write(path, ppStruct);
    disp("Participant file created successfully.");
end

% Wrappers to create MRI and behavioral participant files
function createMRI(subID); ppJson.create(subID, @setupMriPp); end
function createBeh(subID); ppJson.create(subID, @setupBehPp); end

% Generate the points thresholds using a sessionID
% function genThresholds(subID, sesID)
%     % Get references from config file
%     addpath(genpath('helpers'))
%     g = config(true).g;

%     % Read in the ppStruct file 
%     path = ppJson.getPath(subID);
%     ppStruct = ppJson.read(path);  % read existing file (ensures that it exists)

%     % If value already exists, give prompt to either update or overwrite
%     if isfield(ppStruct, 'thresholds')
%         fprintf("Participant thresholds already exist. Overwrite? y/N:\n");
%         str = input('', 's');
%         if isempty(str) || ~ismember(upper(str), 'Y')
%             disp('Aborting participant threshold creation.');
%             return;
%         end
%     end

%     % Get session path
%     sesPath = BIDSFilehandler( ...
%         projectName = g.projectName, ...
%         subID = subID, ...
%         sesID = sesID ...
%     ).genFolderpath();

%     % Get filepaths in session folder as cell array
%     d = dir(sesPath); filePaths = {d(~[d.isdir]).name};

%     % Extract behavioral error on each trial from each run file
%     bErrorCell = cell(1, length(filePaths));
%     for pathIdx = 1:length(filePaths)
%         tmpPath = fullfile(sesPath, filePaths{pathIdx});

%         % Add behavioral error for non-timeout trials
%         tInfo = load(tmpPath).tInfo;
%         bErrorCell{pathIdx} = tInfo.behavioralError(tInfo.respTimeout == 0);
%     end

%     % Remove trials with more than 3std of error by computing z-score
%     bError = vertcat(bErrorCell{:});
%     z = (bError - mean(bError)) / std(bError);
%     legalErrors = bError(abs(z)<3);

%     % Calculate the point thresholds based on the desired probability correct values
%     % We do this by calculating the percentiles of the absolute legal errors
%     % Essentially this is the same as reading off of a cumulative distribution function
%     % We directly update the ppStruct file with our calculated thresholds
%     absError = abs(legalErrors);
%     ppStruct.thresholds = struct( ...
%         "narrowThreshold", prctile(absError, g.pCorrect.("narrowThreshold")), ...
%         "wideThreshold", prctile(absError, g.pCorrect.("wideThreshold")) ...
%     );

%     % Write to ppStruct  file
%     ppJson.write(path, ppStruct);
%     fprintf("\nCalculated thresholds:\n");
%     disp(ppStruct.thresholds);
%     fprintf("Points thresholds successfully updated in participant's file.");
% end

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


%%% --- HELPER FUNCTIONS --- %%%
% SETUP A PARTICIPANT FOR THE BEHAVIORAL STUDY
function pp = setupBehPp(subID)
    % First we define a new random stream for rng
    % We will use this to generate all the numbers for the session setup
    s = RandStream('twister', Seed=floor(posixtime(datetime('now'))));
    pp.parentSeed = s.Seed;
    pp.subID = subID;

	% Define the initial bv as 10 for both
	pp.behVariance.narrowThreshold = 10;
	pp.behVariance.wideThreshold = 10;

    % Now we define the parameters for each session
    % Initialise protocol for all 3 behavioral sessions with placeholders for main (threshold) runs (16 in total)
    behProtocol = ["", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""];

    sessions.beh01.name = "ses-beh01";
    sessions.beh01.runN = 1;
    sessions.beh01.protocol = behProtocol;
    sessions.beh01.seeds = randi(s, 1e6, 1, length(behProtocol));

    sessions.beh02.name = "ses-beh02";
    sessions.beh02.runN = 1;
    sessions.beh02.protocol = behProtocol;
    sessions.beh02.seeds = randi(s, 1e6, 1, length(behProtocol));

    sessions.beh03.name = "ses-beh03";
    sessions.beh03.runN = 1;
    sessions.beh03.protocol = behProtocol;
    sessions.beh03.seeds = randi(s, 1e6, 1, length(behProtocol));

    % Generate all 48 runs randomly and populate all 3 sessions with them
    runTypes = genPTConds(48, subID);
    sessions.beh01.protocol = runTypes(1:16);
    sessions.beh02.protocol = runTypes(17:32);
    sessions.beh03.protocol = runTypes(33:48);

    % Add to main pp struct
    pp.sessions = sessions;
end


% SETUP A PARTICIPANT FOR THE MRI STUDY
function pp = setupMriPp(subID)

    % First we define a new random stream for rng
    % We will use this to generate all the numbers for the session setup
    s = RandStream('twister', Seed=floor(posixtime(datetime('now'))));
    pp.parentSeed = s.Seed;
    pp.subID = subID;

    % Now we define the parameters for each session
    % Starting with the initial behavioral session of 12 practice runs with the task (no thresholds)
    sessions.beh01.name = "ses-beh01";
    sessions.beh01.runN = 1;
    sessions.beh01.protocol = repmat("practice", 1, 12);
    sessions.beh01.seeds = randi(s, 1e6, 1, length(sessions.beh01.protocol));

    % 6-8 runs in the retinotopy session, but we generate all 8 runs to be safe
    sessions.ret01.name = "ses-ret01";
    sessions.ret01.runN = 1;
    sessions.ret01.protocol = ["retPolar+", "retPolar-", "retEccentric+", "retPolar+", "retPolar-", "retEccentric-", "retPolar+", "retPolar-"];
    sessions.ret01.seeds = randi(s, 1e6, 1, length(sessions.ret01.protocol));

    % Initialise protocol for MRI sessions with placeholders for main (threshold) runs (12 in total)
    mriProtocol = ["practice", "functionalLocaliser", "", "", "", "", "", "", "", "", "functionalLocaliser", "", "", "", ""];

    % Define all mri runs
    sessions.mri01.name = "ses-mri01";
    sessions.mri01.runN = 1;
    sessions.mri01.protocol = mriProtocol;
    sessions.mri01.seeds = randi(s, 1e6, 1, length(mriProtocol));

    sessions.mri02.name = "ses-mri02";
    sessions.mri02.runN = 1;
    sessions.mri02.protocol = mriProtocol;
    sessions.mri02.seeds = randi(s, 1e6, 1, length(mriProtocol));

    sessions.mri03.name = "ses-mri03";
    sessions.mri03.runN = 1;
    sessions.mri03.protocol = mriProtocol;
    sessions.mri03.seeds = randi(s, 1e6, 1, length(mriProtocol));

    % Generate all 36 runs randomly and populate with them
    runTypes = genPTConds(36, subID);
    sessions.mri01.protocol(sessions.mri01.protocol == "") = runTypes(1:12);
    sessions.mri02.protocol(sessions.mri02.protocol == "") = runTypes(13:24);
    sessions.mri03.protocol(sessions.mri03.protocol == "") = runTypes(25:36);

    % Add to main pp struct
    pp.sessions = sessions;
end

function PTConds = genPTConds(nRuns, subID)
    if (nRuns/4) ~= round(nRuns/4); error('Number of main runs in protocol must be divisible by four!'); end

    % Create a matrix where each column contains two of each performance threshold, to shuffle
    % Note nRuns must be divisible by 4
    PTConds = repmat(["narrowThreshold"; "wideThreshold"], 2, nRuns/4);
    
    % First block of 4 runs always alternates, with starting difficulty counterbalanced by last digit of subID
    % If last char is not a digit, we randomly assign starting condition
    charID = char(subID);
    isDigit = isstrprop(charID(end),'digit');

    % Determine starting condition based on last digit of subID, or randomly generate
    if isDigit; subIDNum = str2double(charID(end));
    else; subIDNum = randi(10)-1;  % random digit 0-9
    end

    startingRTIdx = mod(subIDNum-1, 2) + 1;
    if startingRTIdx == 2; PTConds(:, 1) = flip(PTConds(:, 1)); end

    % Randomise every other column by shuffling (block of 4 runs)
    for i = 2:size(PTConds, 2); PTConds(:, i) = PTConds(randperm(size(PTConds, 1)), i); end  % shuffle each column

    % Append to participant data struct and write back to file
    PTConds = PTConds(:);  % concat columns into longform and add to struct
end