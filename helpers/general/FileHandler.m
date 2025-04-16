% GENERAL CLASS TO HANDLE FILES USING BIDS STANDARD
classdef FileHandler
properties
    rootFolder (1,1) string
    projectName (1,1) string

    subjectN (1,1) double {mustBeInteger, mustBePositive} = 1
    sessionN (1,1) double {mustBeInteger, mustBePositive} = 1
    runN (1,1) double {mustBeInteger, mustBePositive} = 1

    folderpathTemplate (1,1) string = '%s/%s/sub-%02d/ses-%02d/beh'
    matPathTemplate (1,1) string = 'sub-%02d_ses-%02d_task-%s_run-%02d_beh.mat'
    eyetrackerPathTemplate (1,1) string = 'sub-%02d_ses-%02d_task-%s_run-%02d_eyetracker.edf'
    debugPathTemplate (1,1) string = '!sub-%02d_ses-%02d_task-%s_run-%02d_debug.mat'
    feedbackPathTemplate (1,1) string = 'sub-%02d_ses-%02d_task-%s_run-%02d_feedback.mat'
end

methods
    % Constructor
    function obj = FileHandler(rootFolder, projectName, nSessions, nRuns)
        arguments
            rootFolder (1,1) string
            projectName (1,1) string
            nSessions (1,1) double {mustBeInteger, mustBePositive}
            nRuns (1,1) double {mustBeInteger, mustBePositive}
        end
        obj.rootFolder = rootFolder;
        obj.projectName = projectName;

        % Get next available runN, sessionN, and subjectN
        obj = obj.findNextFile(nSessions, nRuns);

    end

    % Iterate through possible files until a unique one is found
    function [obj] = findNextFile(obj, nSessions, nRuns)
        while exist(obj.genPath(obj.matPathTemplate, obj.subjectN, obj.sessionN, obj.runN), 'file')
            if obj.runN < nRuns; obj.runN = obj.runN + 1;
            elseif obj.sessionN < nSessions; obj.runN = 1; obj.sessionN = obj.sessionN + 1;
            else; obj.runN = 1; obj.sessionN = 1; obj.subjectN = obj.subjectN + 1;
            end
        end
    end

    % Find all behavioural paths in the current session
    function [paths] = allPathsInSession(obj)
        paths = strings(1, obj.runN);
        for i = 1:obj.runN
            path = obj.genPath(obj.matPathTemplate, obj.subjectN, obj.sessionN, i);
            if ~exist(path, 'file'); warning('Data for previous run %.1f not found', i); continue; end
            paths(i) = path;
        end
        paths = paths(~cellfun('isempty', paths));
    end

    
    function [path] = genPath(obj, fileTemplate, subjectN, sessionN, runN)
        arguments
            obj (1,1) FileHandler
            fileTemplate (1,1) string = obj.matPathTemplate
            subjectN (1,1) double {mustBeInteger, mustBePositive} = obj.subjectN
            sessionN (1,1) double {mustBeInteger, mustBePositive} = obj.sessionN
            runN (1,1) double {mustBeInteger, mustBePositive} = obj.runN
        end

        folderpath = sprintf(obj.folderpathTemplate, obj.rootFolder, obj.projectName, subjectN, sessionN);
        filename = sprintf(fileTemplate, subjectN, sessionN, obj.projectName, runN);
        path = fullfile(folderpath, filename);
    end
end
end