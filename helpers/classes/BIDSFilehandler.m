% GENERAL CLASS TO HANDLE FILES USING BIDS STANDARD
classdef BIDSFilehandler
properties
    rootFolder (1,1) string
    projectName (1,1) string
    taskName (1,1) string
    defaultSuffix (1,1) string
    
    subN (1,1) double {mustBeInteger, mustBePositive} = 1
    sesN (1,1) double {mustBeInteger, mustBePositive} = 1
    runN (1,1) double {mustBeInteger, mustBePositive} = 1
    trueRunN (1,1) double {mustBeInteger, mustBePositive} = 1  % Used to track the actual run number across all sessions
end

methods
    % Constructor
    function obj = BIDSFilehandler(v)
        arguments
            v.rootFolder (1,1) string
            v.projectName (1,1) string
            v.taskName (1,1) string = ""
            v.defaultSuffix (1,1) string = ""

            v.subN = 1
            v.sesN = 1
            v.runN = 1
        end
        obj.rootFolder = v.rootFolder;
        obj.taskName = v.taskName;
        obj.projectName = v.projectName;
        obj.defaultSuffix = v.defaultSuffix;

        % Set subject, session, run numbers
        obj.subN = v.subN;
        obj.sesN = v.sesN;
        obj.runN = v.runN;
    end


    % --- SEARCHING FUNCTIONS ---
    function [paths] = allPathsInSession(obj)
        paths = strings(1, obj.runN);
        for i = 1:obj.runN
            path = obj.genPath(runN=i);
            if ~exist(path, 'file'); continue; end  % UNUSED: warning('Data for previous run %.1f not found', i);
            paths(i) = path;
        end
        paths = paths(~cellfun('isempty', paths));
    end
    
    % Extract all paths for the current subject for a given task and suffix
    function [paths] = allPathsInSubject(obj, subN, suffix)
        arguments
            obj (1,1) BIDSFilehandler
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

        % Iteratte through each session and find all paths with the specified suffix
        paths = string.empty;
        for tmpSesN = sesNumbers
            path = obj.genFolderpath(subN=subN, sesN=tmpSesN);
            
            c = dir(path);
            pathsInSession = fullfile(path, string({c(~ismember({c.name}, {'.', '..'})).name}));

            % Find all paths ending with the specified suffix
            pathsInSession = pathsInSession(endsWith(pathsInSession, suffix));
            paths = horzcat(paths, pathsInSession);
        end
    end

    % Extract information from a filepath and return them
    function [subN, sesN, runN] = extract(obj, filepath)
        arguments
            obj (1,1) BIDSFilehandler
            filepath (1,1) string
        end

        [~, name, ~] = fileparts(filepath);
        tokens = regexp(name, 'sub-(\d+)|_ses-(\d+)|_run-(\d+)', 'tokens');
        codes = str2double([tokens{:}]);
        subN = codes(1); sesN = codes(2); runN = codes(3);
    end

    % Generate unique run id, including information about the participant, session and run
    function id = genID(obj)
        arguments
            obj (1,1) BIDSFilehandler
        end
        id = sprintf("%02d-%02d-%02d", obj.subN, obj.sesN, obj.runN);
    end


    % --- PATH GENERATION FUNCTIONS ---
    % Generate just a BIDS-compatible filepath, without a folder path
    function path = genFilepath(obj, v)
        arguments
            obj (1,1) BIDSFilehandler
            v.depth (1,1) double {mustBeInteger, mustBePositive} = 4  % depth of the filepath, default is 4 (exp-sub-ses-task/run)
            
            % Overrides for numbers
            v.subN (1,1) double {mustBeInteger, mustBePositive} = obj.subN
            v.sesN (1,1) double {mustBeInteger, mustBePositive} = obj.sesN
            v.taskName (1,1) string  = obj.taskName
            v.runN (1,1) double {mustBeInteger, mustBePositive} = obj.runN
            v.suffix (1,1) string = obj.defaultSuffix
            v.includeTask (1,1) logical = true  % Whether to include the task part of the filename
        end

        % Filepath goes sub-ses-task-run, but task/run are really the same level.
        path = "";
        if v.depth >= 2; path = path + sprintf("sub-%02d", v.subN); end
        if v.depth >= 3; path = path + sprintf("_ses-%02d", v.sesN); end
        if (v.depth >= 4) || (v.includeTask); path = path + sprintf("_task-%s", v.taskName); end
        if v.depth >= 4; path = path + sprintf("_run-%02d", v.runN); end
        path = path + sprintf("_%s", v.suffix);  % We always add the suffix to the end
    end

    % Generate just a BIDS-compatible folder path, without a file
    function path = genFolderpath(obj, v)
        arguments
            obj (1,1) BIDSFilehandler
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
            obj (1,1) BIDSFilehandler
            v.depth (1,1) double = 4  % depth of folder to return, default is 4 (exp-sub-ses-task)
            
            % Overrides for content
            v.subN (1,1) double {mustBeInteger, mustBePositive} = obj.subN
            v.sesN (1,1) double {mustBeInteger, mustBePositive} = obj.sesN
            v.taskName (1,1) string = obj.taskName
            v.runN (1,1) double {mustBeInteger, mustBePositive} = obj.runN
            v.suffix (1,1) string = obj.defaultSuffix
            v.includeTask (1,1) logical = true  % Whether to include the task part of the filename
        end
        path = fullfile(...
            obj.genFolderpath(depth=v.depth, subN=v.subN, sesN=v.sesN, taskName=v.taskName), ...
            obj.genFilepath(depth=v.depth, subN=v.subN, sesN=v.sesN, taskName=v.taskName, runN=v.runN, suffix=v.suffix, includeTask=v.includeTask) ...
        );
    end
end
end