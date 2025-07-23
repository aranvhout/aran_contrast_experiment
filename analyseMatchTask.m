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
projectName = 'selfTesting';
ppN = 1;


%% LOAD DATA AND WRITE TO CSV
% Initialise file handler, generate the table of data
fileHandler = BIDSFileHandler(rootFolder, baseFolder, projectName, fileSuffix, ppN);
T = loadDataAsTable(rootFolder, baseFolder, projectName, fileSuffix, ppN);

% MANIPULTATE TABLE to add in stuff you've changed in the generation script
% TODO remove this when you have new data
T.stimImage = [];

% Generate subject fullpath and take just the filename (and extension)
[~,filename,ext] = fileparts(fileHandler.genSubjectPath(suffix='raw.csv')); filename = filename + ext;
% Generate the path using the raw folder and filename
rawFolder = fullfile(rootFolder, projectName, 'raw', filename);

% Write table to CSV
writetable(T, rawFolder);


%% CONVERT SETTINGS TO LONGFORM .CSV SO WE CAN COMPARE IF THEY ARE THE SAME