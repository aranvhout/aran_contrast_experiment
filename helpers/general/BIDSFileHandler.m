% GENERAL CLASS TO HANDLE FILES USING BIDS STANDARD
classdef BIDSFileHandler
properties
    rootFolder (1,1) string
    projectName (1,1) string
    suffix (1,1) string

    subjectN (1,1) double {mustBeInteger, mustBePositive} = 1
    sessionN (1,1) double {mustBeInteger, mustBePositive} = 1
    runN (1,1) double {mustBeInteger, mustBePositive} = 1

    folderpathTemplate (1,1) string = "%s/%s/sub-%02d/ses-%02d/beh"
    filepathTemplate (1,1) string = "sub-%02d_ses-%02d_task-%s_run-%02d_"
end

methods
    % Constructor
    function obj = BIDSFileHandler(rootFolder, projectName, nSessions, nRuns, suffix, findNext)
        arguments
            rootFolder (1,1) string
            projectName (1,1) string
            nSessions (1,1) double {mustBeInteger, mustBePositive}
            nRuns (1,1) double {mustBeInteger, mustBePositive}
            suffix (1,1) string = 'beh.mat'
            findNext (1,1) logical = true
        end
        obj.rootFolder = rootFolder;
        obj.projectName = projectName;
        obj.suffix = suffix;

        % Get next available runN, sessionN, and subjectN
        if findNext; obj = obj.findNextFile(nSessions, nRuns); end
    end

    % Iterate through possible files until a unique one is found
    function [obj] = findNextFile(obj, nSessions, nRuns)
        while exist(obj.genPath(obj.suffix, obj.subjectN, obj.sessionN, obj.runN), 'file')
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
            path = obj.genPath('beh.mat', obj.subjectN, obj.sessionN, i);
            if ~exist(path, 'file'); warning('Data for previous run %.1f not found', i); continue; end
            paths(i) = path;
        end
        paths = paths(~cellfun('isempty', paths));
    end

    
    function [path] = genPath(obj, suffix, subjectN, sessionN, runN)
        arguments
            obj (1,1) BIDSFileHandler
            suffix (1,1) string = obj.suffix
            subjectN (1,1) double {mustBeInteger, mustBePositive} = obj.subjectN
            sessionN (1,1) double {mustBeInteger, mustBePositive} = obj.sessionN
            runN (1,1) double {mustBeInteger, mustBePositive} = obj.runN
        end

        folderpath = sprintf(obj.folderpathTemplate, obj.rootFolder, obj.projectName, subjectN, sessionN);
        filename = sprintf(obj.filepathTemplate, subjectN, sessionN, obj.projectName, runN) + suffix;
        path = fullfile(folderpath, filename);
    end
end
end