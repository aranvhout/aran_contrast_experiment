function analyseMatchTask()
%  Plot psychometric curve for a given participant in the 2AFC task
%  using maximum likelihood estimation (MLE) for the cumulative distribution function (CDF).

%% INITAILISE VARIABLES 
addpath(genpath('helpers'))
beep off
close all

% Folder to analyse within
rootFolder = "P:\3019009.02\pilot-raw\";
subIDs = ["p04", "p05", "p06"];


% Options
% Behavioral data
saveBehData = true;

% Gabor images
saveGaborImages = false;  % Whether to regenerate and save Gabor images for each trial (can take a while)
gaborTrials = 1:2;

% Eyetracking conversion parameters
writeEyetracking = false;
convertToAsc = false;
baseFolder = 'match';
behSuffix = 'practice.mat';
eyetrackerSuffix = "eyetracking.edf";

saveFolder = 'preprocessing';


%% Loop through participants
for subID = subIDs

% Construct the folders
inFolder = fullfile(rootFolder, sprintf('sub-%s', subID));
outFolder = fullfile(saveFolder, sprintf('sub-%s', subID), 'beh'); % output folder


%% SAVE GABOR IMAGES
% Haven't fixed this code since updating the file structure
if saveGaborImages
    pf.print("Saving Gabor images for trials '%s'", mat2str(gaborTrials))
    filePaths = fileHandler.allPathsInSubject();
    for pathIdx = 1:length(filePaths); tmpPath = load(filePaths{pathIdx}); end

    for trialIdx = gaborTrials
        orientation = tmpPath.tInfo.stimOrientation(trialIdx);
        img = regenerateGaborImageFromData(tmpPath.tInfo(trialIdx, :), tmpPath.pix);
        filename = fullfile(...
            'gaborImages', ...
            fileHandler.genFilepath(depth=2, suffix=sprintf('gabor_orientation-%02d_trial-%02d.png', orientation, trialIdx)) ...
        );
        imwrite(img, fullfile(outFolder, filename));
    end
end


%% PREPROCESS BEHAVIORAL DATA
if saveBehData
    % TODO automate this based on BIDS\
    pf.print("Saving behavioral data...")
    
    % Get cell array of filepaths
    folders = dir(inFolder);
    folderNames = {folders([folders.isdir] & ~ismember({folders.name},{'.','..'})).name};

    % Get session folderpaths and check user is happy with it
    sprintf('Saving data from sub-%s: {%s}: Do you want to continue? Y/n: ', subID, strjoin(folderNames, ', ')) 
    answer = input("",'s');
    if lower(answer) == 'n'; return; end

    % Loop through each session folder and grab the filepaths
    filePaths = cell(1, length(folderNames));
    for folderIdx = 1:length(folderNames)
        path = fullfile(inFolder, folderNames{folderIdx}, "beh");  % Assuming BIDS format, beh. data is in "beh" folder
        files = dir(path);
        names = {files(~[files.isdir]).name};
        filePaths{1, folderIdx} = fullfile(path, names);  % Add all filepaths excluding directories
    end
    filePaths = [filePaths{:}];  % Flatten cell array

    % Loop through each file and concatenate the data
    nFiles = length(filePaths);
    tInfo = cell(1, nFiles);
    % respInfo = cell(1, nFiles);
    % errorInfo = cell(1, nFiles);

    for pathIdx = 1:nFiles
        tmp = load(filePaths{pathIdx});
        tInfo{pathIdx} = tmp.tInfo;  % Store tInfo from each file
        % respInfo{pathIdx} = tmp.responseTable;  % Store responseInfo from each
        % errorInfo{pathIdx} = tmp.errors;  % Store errors from each file
    end

    T = joinTables(tInfo);  % Join all tInfo tables into one
    tFilename = "sub-" + subID + "_desc-01_beh.csv";

    % respTable = joinTables(respInfo);  % Join all response tables into one
    % respFilename = "sub-" + subID + "_raw_respTable.csv";

    % errorTable = joinTables(errorInfo);  % Join all error tables into one

    % Generate subject fullpath and take just the filename (and extension)

    % Write table to CSV
    if ~exist(outFolder, 'dir'); mkdir(outFolder); end
    if exist(fullfile(outFolder, tFilename), 'file')
        pf.printl("Behavioral data already exists. Refusing to overwrite.", 2); 
    else
        writetable(T, fullfile(outFolder, tFilename));
        % writetable(respTable, fullfile(outFolder, respFilename));
        pf.printl("Behavioral data saved successfully.", 2)
    end
else
    pf.print("Skipping behavioral data saving as requested.")
end


%% CONVERT EYETRACKING DATA TO .ASC
% Warning - if the file already exists, it seems that this script runs forever
% TODO check if the file exists rather than skipping if the whole folder exists

etFolder = fullfile(outFolder, 'asc-ET');
% Only continue if the output folder does not exist, because if it does & contains files the script will run forever
if convertToAsc
    pf.print("Converting eyetracking data to .asc files...")
    if ~exist(etFolder, 'dir')
        mkdir(etFolder)

        eyetrackerHandler = BIDSFilehandler(projectName, baseFolder, eyetrackerSuffix, ppN);
        eyetrackerFilePaths = eyetrackerHandler.allPathsInSubject();
        
        % Iterate through each eyetracker file path and write to .asc file
        for path = eyetrackerFilePaths
            % Get the subject, sesion and run number from the file path
            [~, name, ~] = fileparts(path);
            tokens = regexp(name, 'sub-(\d+)|_ses-(\d+)|_run-(\d+)', 'tokens');
            codes = [tokens{:}];
            idStr = sprintf('sub-%s, ses-%s, run-%s', codes(1), codes(2), codes(3));  % Assuming single session and run for simplicity
            
            % Run the conversion command (must have edf2asc.exe installed and in PATH)
            [~, cmdout] = unix(['edf2asc -p ', etFolder, ' ', char(path)]);
        
            if contains(cmdout, 'Converted successfully'); pf.printl("%s converted successfully.", 2, idStr);
            else; pf.printl("%s conversion failed.", 2, idStr); end
        end
    else
        pf.printl(".asc folder already found. Delete or rename to regenerate files.", 2);
    end
else
    pf.print("Skipping conversion to .asc files as requested.")
end

% Get filepaths in outfolder
if writeEyetracking
    pf.print("Writing eyetracking data to .parquet and .csv files...")
    files = dir(fullfile(etFolder, '**', '*'));
    files = files(~[files.isdir]);
    paths = string(fullfile({files.folder}, {files.name}));

    etT = table();  % Initialise empty table to store all eyetracking data from all files (might be a bit crazy)
    msgT = table();
    % TrueRunN is the max of each run number per session added together
    % runsPerSession = [];
    for path = paths
        % [~, sesN, runN] = fileHandler.extract(path);

        % Update trueRunN
        % if sesN > length(runsPerSession); runsPerSession = [runsPerSession, runN]; end
        % runsPerSession(sesN) = max(runsPerSession(sesN), runN);  % Update the maximum run number for this session
        % trueRunN = sum(runsPerSession);

        [newTable, newMsgTble, ~] = eyetrackerAscToTable(path);

        etT = [etT; newTable];  % Append the table from each file
        msgT = [msgT; newMsgTble];  % Append the table from each file
        continue;
    end

    % Save as parquet file with the brotli compression (~20mb file sizes, smaller even than .mat!)
    filename = fileHandler.genFilepath(depth=2, suffix='eyetracking.parquet');
    parquetwrite(fullfile(outFolder, filename), etT, VariableCompression='brotli')
    
    filename = fileHandler.genFilepath(depth=2, suffix='eyetrackingMessages.csv');
    writetable(msgT, fullfile(outFolder, filename));
else
    pf.print("Skipping eyetracking data writing as requested.")
end

end % End of participant loop

end

function T = joinTables(data)
%JOINTABLES joins a set of tables given as a cell array into a single table.
    arguments
        data (1, :) cell;  % Cell array of tables to concatenate
    end
    n = length(data);
    totalHeight = sum(cellfun(@height, data));  % Total number of rows across all tables

    % Initialise our table using the structure from the first cell array
    T1 = data{1};
    T = table(size=[totalHeight, width(T1)], VariableTypes=T1.Properties.VariableTypes, VariableNames=T1.Properties.VariableNames);
    
    % Populate the table
    currIdx = 1;
    for idx = 1:n
        nRows = height(data{idx});  % Number of rows in the current table
        T(currIdx:currIdx+nRows-1, :) = data{idx};
        currIdx = currIdx + nRows;
    end
end