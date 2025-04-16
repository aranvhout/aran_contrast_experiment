function saveInFolder(fullpath, data)
%SAVEINFOLDER Saves data to a file, creating the folder if it does not exist.
%
%   SAVETOFILE(FULLPATH, DATA) saves data in the path provided.
%
%   Example:
%   saveInFolder('output/data/datafile.mat', {var1, var2});

arguments
    fullpath (1,1) string {mustBeText}  % Full path to save the file, including filename and extension
    data {mustBeCellArray} = {}         % Variables to save. If empty, all variables are saved.
end

% Check if the folder exists, and create it if it doesn't
folderpath = fileparts(fullpath);
if ~exist(fullfile(pwd, folderpath), 'dir'); mkdir(folderpath); end

% Save the data to the file
% If no data passed, evaluate the caller's workspace to save all data
command = sprintf("save('%s', '%s')", fullpath, strjoin(data, "', '"));
evalin('caller', command);
end

% Custom validation function
function mustBeCellArray(x); if ~iscell(x); error("Value must be a cell array"); end; end