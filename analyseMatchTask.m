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
eyetrackerSuffix = 'ET.edf';
projectName = 'selfTesting';
ppN = 1;


%% TRY NEW METHOD OF ACCESSING TABLES
fileHandler = BIDSFileHandler(rootFolder, baseFolder, projectName, fileSuffix, ppN);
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


%% CONVERT EYETRACKING DATA TO .ASC
eyetrackerFilePaths = BIDSFileHandler(rootFolder, baseFolder, projectName, eyetrackerSuffix, ppN).allPathsInSubject();

for path = eyetrackerFilePaths
    [t1, cmdout] = unix(['edf2asc -p ', 'test', ' ' char(path)]);
end

% Convert to .asc format
% if contains(cmdout, 'Converted successfully')
%     fprintf('Converted sucessfully.');
% else
%     fprintf('\nWarning: edf file maybe corrupt or not properly transferred.\n');
% end


%% MANIPULATE TABLES AND SAVE TO CSVs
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
writetable(T, fullfile(rootFolder, projectName, 'raw', tFilename));
writetable(respTable, fullfile(rootFolder, projectName, 'raw', respFilename));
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