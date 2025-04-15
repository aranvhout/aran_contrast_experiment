function [savepath, subjectN, sessionN, runN] = findUniqueFile(rootFolder, projectName, nSessions, nRuns)
    %TODO update this
% INCREMENTFILENAME Uses the BIDS standard to find the first available filename (used as default settings).
%
%   FILENAME = INCREMENTFILENAME(RUN_NUMBER, SUBJECT_ID, SAVE_PATH) generates a
%   filename based on the current date, subject ID and run number. If a file with 
%   this name already exists, it appends an incrementing number until it finds
%   a unique filename.
%
% Returns:
%   FILENAME - String. The generated unique filename, without extension.
%
%   RR 25.04.13

arguments
    rootFolder (1,1) string
    projectName (1,1) string
    nSessions (1,1) double {mustBeInteger, mustBePositive}
    nRuns (1,1) double {mustBeInteger, mustBePositive}
end

% Initialise starting values for subject, session and run numbers
[subjectN, sessionN, runN] = deal(1);

% Iterate through possible files until a unique one is found
while exist(generateBIDSPath(rootFolder, projectName, subjectN, sessionN, runN), 'file')
    if runN < nRuns; runN = runN + 1;
    elseif sessionN < nSessions; runN = 1; sessionN = sessionN + 1;
    else; runN = 1; sessionN = 1; subjectN = subjectN + 1;
    end
end

% Generate final path to return
savepath = generateBIDSPath(rootFolder, projectName, subjectN, sessionN, runN);
end
