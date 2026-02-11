function convertToAsc(filepath)
    arguments
        filepath (1, :) {mustBeTextScalar}
    end
    % Filepath must be a char array for the eyetracker function to work so we convert it if it is a string
    filepath = char(filepath);

    % Pregenerate the 'asc' file path so we can check if it exists
    [folder, name, ~] = fileparts(filepath);
    ascfile = fullfile(folder, name + '.asc');

    % Check if file already exists and if so, skip conversion
    if exist(ascfile, 'file')
        fprintf('ASC file already exists, skipping conversion.\n');
        return;
    end

    % Start converting to .asc
    fprintf('\nStart transferring EDF file to ASCII...');
    [~, cmdout] = unix(['edf2asc ', filepath]);

    % Base our outputs on whether the file now exists
    if contains(cmdout, 'Converted successfully')
        fprintf('\nError: ASC file was not created. Printing output:\n');
        fprintf(cmdout);
        return;
    else
        fprintf('\nConversion successful, ASC file created at: %s\n', ascfile);
    end
end