% GENERAL CLASS TO HANDLE FILES USING BIDS STANDARD
classdef BIDSFilehandler
properties
    projectName (1,1) string
    defaultSuffix (1,1) string
    
    rootFolder (1,1) string
    modalityFolder (1,1) string
    task (1,1) string
    
    subID (1,1) string
    sesID (1,1) string
    runN (1,1) double

    trueRunN (1,1) double {mustBeInteger, mustBePositive} = 1  % Used to track the actual run number across all sessions

end

methods
    % Constructor
    function obj = BIDSFilehandler(v)
        arguments
            v.projectName (1,1) string
            
            v.subID = "test01"
            v.sesID = "test01"
            v.runN = 1
            v.task (1,1) string = ""
            v.rootFolder (1,1) string = "raw"
            v.defaultSuffix (1,1) string = "beh.mat"
            v.modalityFolder (1,1) string = "beh"
        end
        obj.rootFolder = v.rootFolder;
        obj.modalityFolder = v.modalityFolder;
        obj.task = v.task;

        obj.projectName = v.projectName;
        obj.defaultSuffix = v.defaultSuffix;

        % Set subject, session, run numbers
        obj.subID = v.subID;
        obj.sesID = v.sesID;
        obj.runN = v.runN;
    end


    % --- SEARCHING FUNCTIONS ---
    function paths = findPathsInFolder(obj, folder, keywords)
        d = dir(fullfile(folder,'**','*'));  % list all files and folders recursively
        d = d(~[d.isdir]);  % keep only files

        % Only take matches containing all keywords (case insensitive)
        matches = true([1, size(d)]);
        for keyword = keywords
            matches = matches & contains(lower(string({d.name})), lower(keyword));
        end

        % Return all paths and filenames that match
        paths = string(fullfile({d(matches).folder}, {d(matches).name}));
    end

    % Generate unique run id, including information about the participant, session and run
    function id = genID(obj); id = sprintf("%s-%s-%02d", obj.subID, obj.sesID, obj.runN); end


    % --- PATH GENERATION FUNCTIONS ---
    % Generate just a BIDS-compatible filepath, without a folder path
    function path = genFilepath(obj, v)
        arguments
            obj (1,1) BIDSFilehandler
            v.depth (1,1) double {mustBeInteger, mustBePositive} = 4  % depth of the filepath, default is 4 (exp-sub-ses-run)
            
            % Overrides for numbers
            v.subID (1,1) string = obj.subID
            v.sesID (1,1) string = obj.sesID
            v.runN (1,1) double {mustBeInteger, mustBePositive} = obj.runN
            v.suffix (1,1) string = obj.defaultSuffix
            v.task (1,1) string = obj.task
        end

        % Filepath goes sub-ses-task-run, but task/run are really the same level.
        path = "";
        if v.depth >= 2; path = path + sprintf("sub-%s", v.subID); end
        if v.depth >= 3; path = path + sprintf("_ses-%s", v.sesID); end
        if v.depth >= 4 && v.task ~= ""; path = path + sprintf("_task-%s", v.task); end
        if v.depth >= 4; path = path + sprintf("_run-%02d", v.runN); end
        path = path + sprintf("_%s", v.suffix);  % We always add the suffix to the end
    end

    % Generate just a BIDS-compatible folder path, without a file
    function path = genFolderpath(obj, v)
        arguments
            obj (1,1) BIDSFilehandler
            v.depth (1,1) double {mustBeInteger, mustBePositive} = 4  % depth of the folder to return, default is 4 (exp-sub-ses-task)

            % Overrides for content
            v.subID (1,1) string = obj.subID
            v.sesID (1,1) string = obj.sesID
            v.modalityFolder (1,1) string = obj.modalityFolder
        end

        % We can just generate the full folderpath, then crop it to the desired depth
        folderpathTemplate = "%s/%s/sub-%s/ses-%s/%s";
        path = sprintf(folderpathTemplate, obj.rootFolder, obj.projectName, v.subID, v.sesID, v.modalityFolder);
        for idx = 1 : (4-v.depth); path = fileparts(path); end
    end

    % Generate full file and folderpath
    function path = genPath(obj, v)
        arguments
            obj (1,1) BIDSFilehandler
            v.depth (1,1) double = 4  % depth of folder to return, default is 4 (exp-sub-ses-task)
            
            % Overrides for content
            v.subID (1,1) string = obj.subID
            v.sesID (1,1) string = obj.sesID
            v.runN (1,1) double {mustBeInteger, mustBePositive} = obj.runN
            v.suffix (1,1) string = obj.defaultSuffix
        end
        path = fullfile(...
            obj.genFolderpath(depth=v.depth, subID=v.subID, sesID=v.sesID), ...
            obj.genFilepath(depth=v.depth, subID=v.subID, sesID=v.sesID, runN=v.runN, suffix=v.suffix) ...
        );
    end
end
end