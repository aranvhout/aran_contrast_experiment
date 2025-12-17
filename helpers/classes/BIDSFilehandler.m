% GENERAL CLASS TO HANDLE FILES USING BIDS STANDARD
classdef BIDSFilehandler
properties
    projectName (1,1) string
    defaultSuffix (1,1) string
    
    rootFolder (1,1) string
    modalityFolder (1,1) string
    acq (1,1) string
    
    subN (1,1) double
    sesID (1,1) string
    runN (1,1) double

    trueRunN (1,1) double {mustBeInteger, mustBePositive} = 1  % Used to track the actual run number across all sessions

end

methods
    % Constructor
    function obj = BIDSFilehandler(v)
        arguments
            v.projectName (1,1) string
            
            v.subN = 1
            v.sesID = "test001"
            v.runN = 1
            v.acq (1,1) string = ""
            v.rootFolder (1,1) string = "raw"
            v.defaultSuffix (1,1) string = "beh.mat"
            v.modalityFolder (1,1) string = "beh"
        end
        obj.rootFolder = v.rootFolder;
        obj.modalityFolder = v.modalityFolder;
        obj.acq = v.acq;

        obj.projectName = v.projectName;
        obj.defaultSuffix = v.defaultSuffix;

        % Set subject, session, run numbers
        obj.subN = v.subN;
        obj.sesID = v.sesID;
        obj.runN = v.runN;
    end


    % --- SEARCHING FUNCTIONS ---
    function paths = findPathsInFolder(obj, folder, keyword)
        d = dir(fullfile(folder,'**','*'));  % list all files and folders recursively
        d = d(~[d.isdir]);  % keep only files

        matches = contains(lower(string({d.name})), lower(keyword));
        paths = string(fullfile({d(matches).folder}, {d(matches).name}));
    end

    % Generate unique run id, including information about the participant, session and run
    function id = genID(obj); id = sprintf("%03d-%s-%03d", obj.subN, obj.sesID, obj.runN); end


    % --- PATH GENERATION FUNCTIONS ---
    % Generate just a BIDS-compatible filepath, without a folder path
    function path = genFilepath(obj, v)
        arguments
            obj (1,1) BIDSFilehandler
            v.depth (1,1) double {mustBeInteger, mustBePositive} = 4  % depth of the filepath, default is 4 (exp-sub-ses-task/run)
            
            % Overrides for numbers
            v.subN (1,1) double {mustBeInteger, mustBePositive} = obj.subN
            v.sesID (1,1) string = obj.sesID
            v.runN (1,1) double {mustBeInteger, mustBePositive} = obj.runN
            v.suffix (1,1) string = obj.defaultSuffix
            v.acq (1,1) string = obj.acq
        end

        % Filepath goes sub-ses-task-run, but task/run are really the same level.
        path = "";
        if v.depth >= 2; path = path + sprintf("sub-%03d", v.subN); end
        if v.depth >= 3; path = path + sprintf("_ses-%s", v.sesID); end
        if v.depth >= 4; path = path + sprintf("_run-%03d", v.runN); end
        if v.depth >= 4 && v.acq ~= ""; path = path + sprintf("_acq-%s", v.acq); end
        path = path + sprintf("_%s", v.suffix);  % We always add the suffix to the end
    end

    % Generate just a BIDS-compatible folder path, without a file
    function path = genFolderpath(obj, v)
        arguments
            obj (1,1) BIDSFilehandler
            v.depth (1,1) double {mustBeInteger, mustBePositive} = 4  % depth of the folder to return, default is 4 (exp-sub-ses-task)

            % Overrides for content
            v.subN (1,1) double {mustBeInteger, mustBePositive} = obj.subN
            v.sesID (1,1) string = obj.sesID
            v.modalityFolder (1,1) string = obj.modalityFolder
        end

        % We can just generate the full folderpath, then crop it to the desired depth
        folderpathTemplate = "%s/%s/sub-%03d/ses-%s/%s";
        path = sprintf(folderpathTemplate, obj.rootFolder, obj.projectName, v.subN, v.sesID, v.modalityFolder);
        for idx = 1 : (4-v.depth); path = fileparts(path); end
    end

    % Generate full file and folderpath
    function path = genPath(obj, v)
        arguments
            obj (1,1) BIDSFilehandler
            v.depth (1,1) double = 4  % depth of folder to return, default is 4 (exp-sub-ses-task)
            
            % Overrides for content
            v.subN (1,1) double {mustBeInteger, mustBePositive} = obj.subN
            v.sesID (1,1) string = obj.sesID
            v.runN (1,1) double {mustBeInteger, mustBePositive} = obj.runN
            v.suffix (1,1) string = obj.defaultSuffix
        end
        path = fullfile(...
            obj.genFolderpath(depth=v.depth, subN=v.subN, sesID=v.sesID), ...
            obj.genFilepath(depth=v.depth, subN=v.subN, sesID=v.sesID, runN=v.runN, suffix=v.suffix) ...
        );
    end
end
end