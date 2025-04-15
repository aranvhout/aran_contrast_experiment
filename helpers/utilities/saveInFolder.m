function saveInFolder(data, path, filename)
    % SAVETOFILE Saves data to a file, creating the folder if it does not exist.
    %   SAVETOFILE(DATA, FULLPATH) saves at the path provided, using the final segment as the filename.
    %   SAVETOFILE(DATA, FOLDERPATH, FILENAME) saves in the folder provided, with the given filename.
    %
    % Inputs:
    %   data - The directory where the file should be saved. Pass ("") to save all variables.
    %   path - The full path of the file, or the folderpath (if filename given).
    %   filename - The desired filename of the file, if path is folderpath.
    %
    % Example:
    %   saveToFile(exampleData, 'output/data', 'datafile.mat');

    arguments
        data
        path (1,1) string {mustBeText}
        filename (1,1) string {mustBeText} = ""
    end

    % Split if path given as one variable
    if filename ~= ""
        folderpath = path;
        path = fullfile(path, filename);
    else
        folderpath = fileparts(path);
    end

    % Check if the folder exists, and create it if it doesn't
    if ~exist(folderpath, 'dir')
        mkdir(folderpath);
    end

    % Save the data to the file
    % If no data passed, evaluate the caller's workspace to save all data
    if data == ""; evalin('caller', "save('" + path + "')");
    else; save(path, data{:}); end
end