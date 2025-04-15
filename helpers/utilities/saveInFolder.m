function saveInFolder(fullpath, data)
% SAVETOFILE Saves data to a file, creating the folder if it does not exist.
%   SAVETOFILE(DATA, FULLPATH) saves at the path provided, using the final segment as the filename.
%
% Inputs:
%   data - The directory where the file should be saved. Pass ({}) to save all variables.
%   fullpath - The full path of the file.
%
% Example:
%   saveToFile({var1, var2}, 'output/data/datafile.mat');

arguments
    fullpath (1,1) string {mustBeText}
    data {mustBeCellArray} = {}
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