% GENERAL CLASS TO HANDLE FILES USING BIDS STANDARD
classdef jsonStruct
properties
    filename (1,1) string
    data struct
end

methods
    % Constructor
    function obj = jsonStruct(filename)
        arguments
            filename (1,1) string
        end
        obj.filename = filename;

        % Read in the filename to self if exists, otherwise create empty
        if isfile(obj.filename)
            fid = fopen(obj.filename,'r');
            raw = fread(fid, inf, '*char')';
            fclose(fid);
            obj.data = jsondecode(raw);
        else
            obj.data = struct();
        end
    end

    % 'Setter' for data that automatically writes to the file when updated
    function obj = write(obj)
        arguments
            obj (1,1) jsonStruct

        end
        % Create folder if not exist
        [folder, ~, ~] = fileparts(obj.filename);
        if ~isempty(folder) && ~exist(folder, 'dir'); mkdir(folder); end

        % Write to file
        % jsonText = jsonencode(obj.data, PrettyPrint=true);
        jsonText = jsonencode(obj.data);
        jsonText = regexprep(jsonText, '"([^"]+)":', sprintf('\r"%s":\t', '$1'));
        jsonText = [jsonText(1:end-1) sprintf('\r') jsonText(end)];

        fid = fopen(obj.filename, 'w');
        fwrite(fid, jsonText, 'char');
        fclose(fid);
    end
end
end