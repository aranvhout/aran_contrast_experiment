function analyseMatchTask()
%  Plot psychometric curve for a given participant in the 2AFC task
%  using maximum likelihood estimation (MLE) for the cumulative distribution function (CDF).

%% INITAILISE VARIABLES 
addpath(genpath('helpers'))
beep off
close all

% Set participant number and projec name
ppN = 5;
projectName = 'effortPilot1';

% What to save
saveBehData = true;
convertToAsc = false;
writeEyetracking = false;

saveGaborImages = false;  % Whether to regenerate and save Gabor images for each trial (can take a while)
gaborTrials = 1:2;

% Parameters to fetch the data
baseFolder = 'match';
behSuffix = 'practice.mat';
eyetrackerSuffix = "eyetracking.edf";

saveFolder = 'raw';
fullFolder = fullfile(projectName, sprintf('sub-%02d', ppN), saveFolder);

fileHandler = BIDSFilehandler( ...
    projectName=projectName, ...
    sesID="beh01", ...
    subID=ppN ...
);
folder = fileHandler.genFolderpath();

%% IF SAVE GABOR IMAGES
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
        imwrite(img, fullfile(fullFolder, filename));
    end
end


%% TRY NEW METHOD OF ACCESSING TABLES
if saveBehData
    % TODO automate this based on BIDS\
    pf.print("Saving behavioral data...")
    
    % Get cell array of filepaths
    filePaths = dir(folder);
    filePaths = {filePaths(~[filePaths.isdir]).name};

    nFiles = length(filePaths);
    % Initialise objects and get values as a cell array
    tInfo = cell(1, nFiles);
    respInfo = cell(1, nFiles);
    errorInfo = cell(1, nFiles);
    for pathIdx = 1:nFiles
        tmpPath = fullfile(folder, filePaths{pathIdx});
        tmp = load(tmpPath);
        tInfo{pathIdx} = tmp.tInfo;  % Store tInfo from each file
        respInfo{pathIdx} = tmp.responseTable;  % Store responseInfo from each
        errorInfo{pathIdx} = tmp.errors;  % Store errors from each file
    end

    T = joinTables(tInfo);  % Join all tInfo tables into one
    respTable = joinTables(respInfo);  % Join all response tables into one

    % Generate subject fullpath and take just the filename (and extension)
    tFilename = fileHandler.genFilepath(depth=2, suffix='beh.csv');
    respFilename = fileHandler.genFilepath(depth=2, suffix='respTable.csv');

    % Write table to CSV
    if ~exist(fullFolder, 'dir'); mkdir(fullFolder); end
    if exist(fullfile(fullFolder, tFilename), 'file')
        pf.printl("Behavioral data already exists. Refusing to overwrite.", 2); 
    else
        writetable(T, fullfile(fullFolder, tFilename));
        writetable(respTable, fullfile(fullFolder, respFilename));
        pf.printl("Behavioral data saved successfully.", 2)
    end
else
    pf.print("Skipping behavioral data saving as requested.")
end


%% CONVERT EYETRACKING DATA TO .ASC
% Warning - if the file already exists, it seems that this script runs forever
% TODO check if the file exists rather than skipping if the whole folder exists

etFolder = fullfile(fullFolder, 'asc-ET');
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
    parquetwrite(fullfile(fullFolder, filename), etT, VariableCompression='brotli')
    
    filename = fileHandler.genFilepath(depth=2, suffix='eyetrackingMessages.csv');
    writetable(msgT, fullfile(fullFolder, filename));
else
    pf.print("Skipping eyetracking data writing as requested.")
end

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