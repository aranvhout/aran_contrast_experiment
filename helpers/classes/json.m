% Class containing read and write functions for json
classdef json
methods (Static)

function data = read(filename)
    arguments
        filename (1,1) string
    end

    % Read in the filename to self if exists, otherwise create empty
    if isfile(filename)
        fid = fopen(filename,'r');
        raw = fread(fid, inf, '*char')';
        fclose(fid);
        data = jsondecode(raw);
    else
        data = struct();
    end
end

function write(filename, ppStruct)
    arguments
        filename (1,1) string
        ppStruct (1,1) struct
    end

    % Create folder if not exist
    [folder, ~, ~] = fileparts(filename);
    if ~isempty(folder) && ~exist(folder, 'dir'); mkdir(folder); end

    % Write to file
    jsonText = jsonencode(ppStruct);
    jsonText = regexprep(jsonText, '"([^"]+)":', sprintf('\r"%s":\t', '$1'));
    jsonText = [jsonText(1:end-1) sprintf('\r') jsonText(end)];

    fid = fopen(filename, 'w');
    fwrite(fid, jsonText, 'char');
    fclose(fid);
end

end
end