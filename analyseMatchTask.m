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
filePaths = fileHandler.allPathsInSubject();
T = loadDataAsTable(filePaths);

% TODO REMOVE THIS: MANIPULTATE TABLE to add in stuff you've changed in the generation script
T.stimImage = [];
% Need to add in trial numbers and run numbers - 32 runs, 18 trials 
T.runN = repelem(1:32, 18)';  % 32 runs, each with 18 trials
T.trialN = repmat(1:18, 1, 32)';  % 18 trials per run
T = T(:, [{'runN', 'trialN'}, setdiff(T.Properties.VariableNames, {'runN', 'trialN'}, 'stable')]);

% Generate subject fullpath and take just the filename (and extension)
[~,filename,ext] = fileparts(fileHandler.genSubjectPath(suffix='raw.csv')); filename = filename + ext;
% Generate the path using the raw folder and filename
rawFolder = fullfile(rootFolder, projectName, 'raw', filename);

% Write table to CSV
writetable(T, rawFolder);


%% CONVERT SETTINGS TO LONGFORM .CSV SO WE CAN COMPARE IF THEY ARE THE SAME
for path = filePaths
    tmp = load(path);
    a = 2

end