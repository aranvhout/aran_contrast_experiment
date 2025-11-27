%  Plot psychometric curve for a given participant in the 2AFC task
%  using maximum likelihood estimation (MLE) for the cumulative distribution function (CDF).

%% INITAILISE VARIABLES 
addpath(genpath('helpers'))
beep off
close all

% Set participant number and projec name
ppN = 2;
projectName = 'effortExp1';
nRuns = 12;
sesN = 1;

% Parameters to fetch the data
rootFolder = 'data';
baseFolder = 'match';
behSuffix = 'practice.mat';
eyetrackerSuffix = "eyetracking.edf";

saveFolder = 'raw';
fullFolder = fullfile(rootFolder, projectName, sprintf('sub-%02d', ppN), saveFolder);

fileHandler = BIDSFilehandler( ...
    rootFolder=rootFolder, ...
    projectName=projectName, ...
    taskName=baseFolder, ...
    defaultSuffix=behSuffix, ...
    subN=ppN ...
);


%% TRY NEW METHOD OF ACCESSING TABLES
% TODO automate this based on BIDS\
filePaths = fileHandler.allPathsInSession();
fileHandler.runN = nRuns;
fileHandler.sesN = sesN;
nFiles = length(filePaths);
% Initialise objects and get values as a cell array
tInfo = cell(1, nFiles);
for pathIdx = 1:nFiles
    tmp = load(filePaths{pathIdx});
    tInfo{pathIdx} = tmp.tInfo;  % Store tInfo from each filePath
end

T = joinTables(tInfo);  % Join all tInfo tables into one


a= 2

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