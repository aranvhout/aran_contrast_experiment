% GENERAL CLASS TO HANDLE FILES USING BIDS STANDARD
classdef BIDSFileHandler
properties
    rootFolder (1,1) string
    projectName (1,1) string
    defaultSuffix (1,1) string

    subjectN (1,1) double {mustBeInteger, mustBePositive} = 1
    sessionN (1,1) double {mustBeInteger, mustBePositive} = 1
    runN (1,1) double {mustBeInteger, mustBePositive} = 1

    folderpathTemplate (1,1) string = "%s/%s/sub-%02d/ses-%02d/beh"
    filepathTemplate (1,1) string = "sub-%02d_ses-%02d_task-%s_run-%02d_"
end

methods
    % Constructor
    function obj = BIDSFileHandler(rootFolder, projectName, defaultSuffix)
        arguments
            rootFolder (1,1) string
            projectName (1,1) string
            defaultSuffix (1,1) string = 'beh.mat'
        end
        obj.rootFolder = rootFolder;
        obj.projectName = projectName;
        obj.defaultSuffix = defaultSuffix;
    end

    % Iterate through possible files until a unique one is found
    function obj = findNextAvailableFilepath(obj, nSessions, nRuns)
        while exist(obj.genPath(), 'file')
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
            path = obj.genPath(runN=i);
            if ~exist(path, 'file'); warning('Data for previous run %.1f not found', i); continue; end
            paths(i) = path;
        end
        paths = paths(~cellfun('isempty', paths));
    end

    % Generate the bids path for a specific file suffix, with optional subject, session, and run numbers
    % If not explcitly provided, uses the object's current subjectN, sessionN, and runN
    function [path] = genPath(obj, v)
        arguments
            obj (1,1) BIDSFileHandler
            v.suffix (1,1) string = obj.defaultSuffix
            v.subjectN (1,1) double {mustBeInteger, mustBePositive} = obj.subjectN
            v.sessionN (1,1) double {mustBeInteger, mustBePositive} = obj.sessionN
            v.runN (1,1) double {mustBeInteger, mustBePositive} = obj.runN
        end

        folderpath = sprintf(obj.folderpathTemplate, obj.rootFolder, obj.projectName, v.subjectN, v.sessionN);
        filename = sprintf(obj.filepathTemplate, v.subjectN, v.sessionN, obj.projectName, v.runN) + v.suffix;
        path = fullfile(folderpath, filename);
    end
end
end