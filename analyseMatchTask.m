function analyseMatchTask()
%  Plot psychometric curve for a given participant in the 2AFC task
%  using maximum likelihood estimation (MLE) for the cumulative distribution function (CDF).

%% INITAILISE VARIABLES 
addpath(genpath('helpers'))
beep off
close all

% Parameters to fetch the data
rootFolder = 'data';
baseFolder = 'match';
fileSuffix = 'match.mat';
eyetrackerSuffix = 'ET-match.edf';
projectName = 'selfTesting';
ppN = 2;

saveFolder = 'raw';

% What to save
saveBehData = false;
convertToAsc = false;
writeEyetracking = true;


%% TRY NEW METHOD OF ACCESSING TABLES
fileHandler = BIDSFileHandler(rootFolder, baseFolder, projectName, fileSuffix, ppN);

if saveBehData
    filePaths = fileHandler.allPathsInSubject();
    nFiles = length(filePaths);
    % Initialise objects and get values as a cell array
    tInfo = cell(1, nFiles);
    respInfo = cell(1, nFiles);
    errorInfo = cell(1, nFiles);
    for pathIdx = 1:nFiles
        tmp = load(filePaths{pathIdx});
        tInfo{pathIdx} = tmp.tInfo;  % Store tInfo from each file
        respInfo{pathIdx} = tmp.responseTable;  % Store responseInfo from each
        errorInfo{pathIdx} = tmp.errors;  % Store errors from each file
    end

    T = joinTables(tInfo);  % Join all tInfo tables into one
    respTable = joinTables(respInfo);  % Join all response tables into one


    % Manipulate tables and save to .csv
    % TODO REMOVE THIS: MANIPULTATE TABLE to add in stuff you've changed in the generation script
    T.stimImage = [];
    % Need to add in trial numbers and run numbers - 32 runs, 18 trials 
    T.runN = repelem(1:32, 18)';  % 32 runs, each with 18 trials
    T.trialN = repmat(1:18, 1, 32)';  % 18 trials per run
    T = T(:, [{'runN', 'trialN'}, setdiff(T.Properties.VariableNames, {'runN', 'trialN'}, 'stable')]);

    % Generate subject fullpath and take just the filename (and extension)
    [~,tFilename,ext] = fileparts(fileHandler.genSubjectPath(suffix='raw.csv')); tFilename = tFilename + ext;
    [~,respFilename,ext] = fileparts(fileHandler.genSubjectPath(suffix='respTable.csv')); respFilename = respFilename + ext;
    % Generate the path using the raw folder and filename

    % Write table to CSV
    writetable(T, fullfile(rootFolder, projectName, saveFolder, tFilename));
    writetable(respTable, fullfile(rootFolder, projectName, saveFolder, respFilename));

end


%% CONVERT EYETRACKING DATA TO .ASC
% Warning - if the file already exists, it seems that this script runs forever

outFolder = fullfile(rootFolder, projectName, sprintf('sub-%02d', ppN), saveFolder, 'asc-ET');
% Only continue if the output folder does not exist, because if it does & contains files the script will run forever
if ~exist(outFolder, 'dir') && convertToAsc
    mkdir(outFolder)

    eyetrackerHandler = BIDSFileHandler(rootFolder, baseFolder, projectName, eyetrackerSuffix, ppN);
    eyetrackerFilePaths = eyetrackerHandler.allPathsInSubject();
    
    % Iterate through each eyetracker file path and write to .asc file
    for path = eyetrackerFilePaths
        % Get the subject, sesion and run number from the file path
        [~, name, ~] = fileparts(path);
        tokens = regexp(name, 'sub-(\d+)|_ses-(\d+)|_run-(\d+)', 'tokens');
        codes = [tokens{:}];
        idStr = sprintf('sub-%s, ses-%s, run-%s', codes(1), codes(2), codes(3));  % Assuming single session and run for simplicity
        
        % Run the conversion command (must have edf2asc.exe installed and in PATH)
        [~, cmdout] = unix(['edf2asc -p ', outFolder, ' ', char(path)]);
    
        if contains(cmdout, 'Converted successfully')
            fprintf([idStr, ' converted sucessfully.\n']);
        else
            fprintf(['\nWarning: ', idStr, ' edf file not properly transferred.\n']);
        end
    end
end

% Get filepaths in outfolder
if writeEyetracking
    files = dir(fullfile(outFolder, '**', '*'));
    files = files(~[files.isdir]);
    paths = string(fullfile({files.folder}, {files.name}));

    etT = table();  % Initialise empty table to store all eyetracking data from all files (might be a bit crazy)
    msgT = table();
    % TrueRunN is the max of each run number per session added together
    runsPerSession = [];
    for path = paths
        [~, sesN, runN] = fileHandler.infoFromFilepath(path);

        % Update trueRunN
        if sesN > length(runsPerSession); runsPerSession = [runsPerSession, runN]; end
        runsPerSession(sesN) = max(runsPerSession(sesN), runN);  % Update the maximum run number for this session
        trueRunN = sum(runsPerSession);

        [newTable, newMsgTble, ~] = eyetrackerAscToTable(path, trueRunN);

        etT = [etT; newTable];  % Append the table from each file
        msgT = [msgT; newMsgTble];  % Append the table from each file
        continue;
    end

    % Save as parquet file with the brotli compression (~20mb file sizes, smaller even than .mat!)
    [~,tFilename,ext] = fileparts(fileHandler.genSubjectPath(suffix='eyetracking.parquet')); tFilename = tFilename + ext;
    fullpath = fullfile(rootFolder, projectName, saveFolder, tFilename);
    parquetwrite(fullpath, etT, VariableCompression='brotli')

    [~,tFilename,ext] = fileparts(fileHandler.genSubjectPath(suffix='eyetrackingMessages.csv')); tFilename = tFilename + ext;
    writetable(msgT, fullfile(rootFolder, projectName, saveFolder, tFilename));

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