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

%% SEE IF NEW MLERESULTS IS DIFFERENT
% Initialise file handler, generate the table of data
fileHandler = BIDSFileHandler(rootFolder, baseFolder, projectName, fileSuffix, ppN);
T = loadDataAsTable(rootFolder, baseFolder, projectName, fileSuffix, ppN);



%% CHECK IF WE CAN RECREATE THE IMAGE FILES
paths = fileHandler.allPathsInSubject();

% For the first run
tmp = load(paths(1));


[stimOuterRad, stimInnerRad, stimFadeRange] = matsplit(deg2pix([tmp.s.stimOuterRad, tmp.s.stimInnerRad, tmp.s.stimFadeRange], tmp.d.pixPerDeg));
opacityMask = createGaborOpacityMask(stimOuterRad, stimInnerRad, stimFadeRange);
stimSpatialFrequency = tmp.s.stimSpatialFrequency / tmp.d.pixPerDeg;
image = createGaborImage(stimSpatialFrequency, tr.stimOrientation, tr.stimPhase, 0, opacityMask);

a = 2;



%% 




end
