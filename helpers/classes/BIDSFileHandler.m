% GENERAL CLASS TO HANDLE FILES USING BIDS STANDARD
classdef BIDSFileHandler
properties
    rootFolder (1,1) string
    taskName (1,1) string
    projectName (1,1) string
    defaultSuffix (1,1) string
    
    subN (1,1) double {mustBeInteger, mustBePositive} = 1
    sesN (1,1) double {mustBeInteger, mustBePositive} = 1
    runN (1,1) double {mustBeInteger, mustBePositive} = 1
    trueRunN (1,1) double {mustBeInteger, mustBePositive} = 1  % Used to track the actual run number across all sessions
end

methods
    % Constructor
    function obj = BIDSFileHandler(rootFolder, projectName, taskName, defaultSuffix, subN)
        arguments
            rootFolder (1,1) string
            projectName (1,1) string
            taskName (1,1) string = ""
            defaultSuffix (1,1) string = ""
            subN = []
        end
        obj.rootFolder = rootFolder;
        obj.taskName = taskName;
        obj.projectName = projectName;
        obj.defaultSuffix = defaultSuffix;

        % Default to a new subject if subN is not provided to prevent overwriting
        if isempty(subN); obj = obj.newSubject;
        else; obj.subN = subN; end
    end

    function obj = initialiseSession(obj)
        defaultsubN = max(1, obj.subN -1);  % default to previous subject if exists
        p = displayDialogue( ...
            "Experiment info", ...
            {"New subject?", "newSub", false}, ...
            {"Subject number:", "subN", defaultsubN}, ...
            {"New session?", "newSes", false} ...
        );

        if p.newSub; obj = obj.newSubject();
        else; obj.subN = p.subN; obj = obj.newSession(); end
        if ~p.newSes; obj.sesN = max(1, obj.sesN - 1); end
    end

    % --- FUNCTIONS RELATED TO FINDING THE NEXT AVAILABLE FILE --- 
    % Create a new subject by incrementing the subject number
    function obj = newSubject(obj)
        obj.subN = 1; obj.sesN = 1; obj.runN = 1; obj.trueRunN = 1;
        while exist(obj.genFolderpath(depth=2), 'dir'); obj.subN = obj.subN + 1; end
    end
    % Create a new session by incrementing the session number
    function obj = newSession(obj)
        obj.sesN = obj.sesN + 1; obj.runN = 1; obj.trueRunN = 1;
        while exist(obj.genFolderpath(depth=3), 'dir'); obj.sesN = obj.sesN + 1; end
    end
    % Iterate through files in the current folder until a new run number is found
    function obj = findNextAvailableRun(obj)
        while exist(obj.genPath(), 'file'); obj.runN = obj.runN + 1; end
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
    function [paths] = allPathsInSubject(obj, subN, suffix)
        arguments
            obj (1,1) BIDSFileHandler
            subN (1,1) double {mustBeInteger, mustBePositive} = obj.subN
            suffix (1,1) string = obj.defaultSuffix
        end
        
        % Get list of all subfolders in the subject's folder
        contents = dir(obj.genFolderpath(depth=2, subN=subN));

        % Because contents is a struct, you can't index with it so you have to use a shitty combination of wrapping things in arrays and cell arrays to output something very basic
        % In any other language this would look like contents.name[contents.isdir] !!! MATLAB sucks !
        subFolders = string({contents([contents.isdir]).name});
        subFolders = subFolders(startsWith(subFolders, 'ses-'));  % we only care about session folders
        sesNumbers = str2double(regexp(subFolders, '\d+', 'match', 'once'));  % extract session numbers using regex

        paths = string.empty;
        for sesN = sesNumbers
            path = obj.genFolderpath(subN=subN, sesN=sesN);
            
            c = dir(path);
            pathsInSession = fullfile(path, string({c(~ismember({c.name}, {'.', '..'})).name}));
            pathsInSession = pathsInSession(endsWith(pathsInSession, suffix));
            paths = horzcat(paths, pathsInSession);
        end
    end

    function [subN, sesN, runN] = extract(obj, filepath)
        arguments
            obj (1,1) BIDSFileHandler
            filepath (1,1) string
        end

        [~, name, ~] = fileparts(filepath);
        tokens = regexp(name, 'sub-(\d+)|_ses-(\d+)|_run-(\d+)', 'tokens');
        codes = str2double([tokens{:}]);
        subN = codes(1); sesN = codes(2); runN = codes(3);
    end


    % --- PATH GENERATION FUNCTIONS ---
    % Generate just a BIDS-compatible filepath, without a folder path
    function path = genFilepath(obj, v)
        arguments
            obj (1,1) BIDSFileHandler
            v.depth (1,1) double {mustBeInteger, mustBePositive} = 4  % depth of the filepath, default is 4 (exp-sub-ses-task/run)
            
            % Overrides for numbers
            v.subN (1,1) double {mustBeInteger, mustBePositive} = obj.subN
            v.sesN (1,1) double {mustBeInteger, mustBePositive} = obj.sesN
            v.taskName (1,1) string  = obj.taskName
            v.runN (1,1) double {mustBeInteger, mustBePositive} = obj.runN
            v.suffix (1,1) string = obj.defaultSuffix
        end

        % Filepath goes sub-ses-task-run, but task/run are really the same level.
        path = "";
        if v.depth >= 2; path = path + sprintf("sub-%02d", v.subN); end
        if v.depth >= 3; path = path + sprintf("_ses-%02d", v.sesN); end
        if v.depth >= 2; path = path + sprintf("_task-%s", v.taskName); end
        if v.depth >= 4; path = path + sprintf("_run-%02d", v.runN); end
        path = path + sprintf("_%s", v.suffix);  % We always add the suffix to the end
    end

    % Generate just a BIDS-compatible folder path, without a file
    function path = genFolderpath(obj, v)
        arguments
            obj (1,1) BIDSFileHandler
            v.depth (1,1) double {mustBeInteger, mustBePositive} = 4  % depth of the folder to return, default is 4 (exp-sub-ses-task)

            % Overrides for content
            v.subN (1,1) double {mustBeInteger, mustBePositive} = obj.subN
            v.sesN (1,1) double {mustBeInteger, mustBePositive} = obj.sesN
            v.taskName (1,1) string = obj.taskName
        end

        % We can just generate the full folderpath, then crop it to the desired depth
        folderpathTemplate = "%s/%s/sub-%02d/ses-%02d/%s";
        path = sprintf(folderpathTemplate, obj.rootFolder, obj.projectName, v.subN, v.sesN, v.taskName);
        for idx = 1 : (4-v.depth); path = fileparts(path); end
    end

    % Generate full file and folderpath
    function path = genPath(obj, v)
        arguments
            obj (1,1) BIDSFileHandler
            v.depth (1,1) double = 4  % depth of folder to return, default is 4 (exp-sub-ses-task)
            
            % Overrides for content
            v.subN (1,1) double {mustBeInteger, mustBePositive} = obj.subN
            v.sesN (1,1) double {mustBeInteger, mustBePositive} = obj.sesN
            v.taskName (1,1) string = obj.taskName
            v.runN (1,1) double {mustBeInteger, mustBePositive} = obj.runN
            v.suffix (1,1) string = obj.defaultSuffix
        end
        path = fullfile(...
            obj.genFolderpath(depth=v.depth, subN=v.subN, sesN=v.sesN, taskName=v.taskName), ...
            obj.genFilepath(depth=v.depth, subN=v.subN, sesN=v.sesN, taskName=v.taskName, runN=v.runN, suffix=v.suffix) ...
        );
    end
end
end