% GENERAL CLASS TO HANDLE FILES USING BIDS STANDARD
classdef BIDSFileHandler
properties
    rootFolder (1,1) string
    baseFolder (1,1) string
    projectName (1,1) string
    defaultSuffix (1,1) string

    subjectN (1,1) double {mustBeInteger, mustBePositive} = 1
    sessionN (1,1) double {mustBeInteger, mustBePositive} = 1
    runN (1,1) double {mustBeInteger, mustBePositive} = 1
    trueRunN (1,1) double {mustBeInteger, mustBePositive} = 1  % Used to track the actual run number across all sessions

    folderpathTemplate (1,1) string = "%s/%s/sub-%02d/ses-%02d/%s"
    filepathTemplate (1,1) string = "sub-%02d_ses-%02d_task-%s_run-%02d_"
    subjectTemplate (1,1) string = "%s/%s/sub-%02d/sub-%02d_task-%s_"
end

methods
    % Constructor
    function obj = BIDSFileHandler(rootFolder, baseFolder, projectName, defaultSuffix, subjectN)
        arguments
            rootFolder (1,1) string
            baseFolder (1,1) string
            projectName (1,1) string
            defaultSuffix (1,1) string
            subjectN = []
        end
        obj.rootFolder = rootFolder;
        obj.baseFolder = baseFolder;
        obj.projectName = projectName;
        obj.defaultSuffix = defaultSuffix;

        % Default to a new subject if subjectN is not provided to prevent overwriting
        if isempty(subjectN); obj = obj.newSubject;
        else; obj.subjectN = subjectN; end
    end

    function obj = initialiseSession(obj)
        defaultSubjectN = max(1, obj.subjectN -1);  % default to previous subject if exists
        p = displayDialogue( ...
            "Experiment info", ...
            {"New subject?", "newSub", false}, ...
            {"Subject number:", "subN", defaultSubjectN}, ...
            {"New session?", "newSes", true} ...
        );

        if p.newSub; obj = obj.newSubject();
        else; obj.subjectN = p.subN; obj = obj.newSession(); end
        if ~p.newSes; obj.sessionN = max(1, obj.sessionN - 1); end
    end

    function obj = newSubject(obj)
        % Create a new subject by incrementing the subject number
        obj.subjectN = 1; obj.sessionN = 1; obj.runN = 1; obj.trueRunN = 1;
        while exist(fileparts(fileparts(fileparts(obj.genPath()))), 'dir')
            obj.subjectN = obj.subjectN + 1;
        end
    end

    function obj = newSession(obj)
        % Create a new session by incrementing the session number
        obj.sessionN = obj.sessionN + 1; obj.runN = 1; obj.trueRunN = 1;
        while exist(fileparts(fileparts(obj.genPath())), 'dir')
            obj.sessionN = obj.sessionN + 1;
        end
    end

    % Iterate through files in the current folder until a new run number is found
    function obj = findNextAvailableRun(obj)
        while exist(obj.genPath(), 'file')
            obj.runN = obj.runN + 1;
        end
        % Update true run number based on number of existing run files
        obj.trueRunN = length(obj.allPathsInSubject()) + 1;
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

    % Generate all paths for the current subject across all sessions and runs
    function [paths] = allPathsInSubject(obj, subjectN, suffix)
        arguments
            obj (1,1) BIDSFileHandler
            subjectN (1,1) double {mustBeInteger, mustBePositive} = obj.subjectN
            suffix (1,1) string = obj.defaultSuffix
        end
        
        % Get list of all subfolders in the subject's folder
        contents = dir(fileparts(obj.genSubjectPath(subjectN=subjectN)));

        % Because contents is a struct, you can't index with it so you have to use a shitty combination of wrapping things in arrays and cell arrays to output something very basic
        % In any other language this would look like contents.name[contents.isdir] !!! MATLAB sucks !
        subFolders = string({contents([contents.isdir]).name});
        subFolders = subFolders(startsWith(subFolders, 'ses-'));  % we only care about session folders
        sessionNumbers = str2double(regexp(subFolders, '\d+', 'match', 'once'));  % extract session numbers using regex

        paths = string.empty;
        for sesN = sessionNumbers
            path = fileparts(obj.genPath(subjectN=subjectN, sessionN=sesN));
            
            c = dir(path);
            pathsInSession = fullfile(path, string({c(~ismember({c.name}, {'.', '..'})).name}));
            pathsInSession = pathsInSession(endsWith(pathsInSession, suffix));
            paths = horzcat(paths, pathsInSession);
        end
    end

    function [subN, sesN, runN] = infoFromFilepath(obj, filepath)
        arguments
            obj (1,1) BIDSFileHandler
            filepath (1,1) string
        end

        [~, name, ~] = fileparts(filepath);
        tokens = regexp(name, 'sub-(\d+)|_ses-(\d+)|_run-(\d+)', 'tokens');
        codes = str2double([tokens{:}]);
        subN = codes(1); sesN = codes(2); runN = codes(3);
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

        folderpath = sprintf(obj.folderpathTemplate, obj.rootFolder, obj.projectName, v.subjectN, v.sessionN, obj.baseFolder);
        filename = sprintf(obj.filepathTemplate, v.subjectN, v.sessionN, obj.projectName, v.runN) + v.suffix;
        path = fullfile(folderpath, filename);
    end

    function [path] = genSubjectPath(obj, v)
        arguments
            obj (1,1) BIDSFileHandler
            v.justFolder (1,1) logical = false  % if true, returns only the folder path without the file name
            v.suffix (1,1) string = obj.defaultSuffix
            v.subjectN (1,1) double {mustBeInteger, mustBePositive} = obj.subjectN
        end

        path = sprintf(obj.subjectTemplate, obj.rootFolder, obj.projectName, v.subjectN, v.subjectN, obj.projectName) + v.suffix;
        if v.justFolder; path = fileparts(path); end
    end
end
end