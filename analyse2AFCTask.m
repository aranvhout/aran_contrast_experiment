% Load in helper packages from folders
addpath(genpath('helpers'))
beep off
close all

fileHandler = BIDSFileHandler('data', '2AFC', 'effortPilot', '2afc.mat');
filePaths = fileHandler.allPathsInSubject(4);

data = filePaths(1);

load(data);

a =2 
n = 3