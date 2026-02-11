function convertToAsc(filepath)
    arguments
        filepath (1, :) {mustBeTextScalar}
    end
    % Filepath must be a char array for the eyetracker function to work so we convert it if it is a string
    filepath = char(filepath);

    % Get the new 'asc' file path
    % Strictly speaking, if we want the .asc file to be in the same place as the .edf file, we could just pass a single argument to our converter
    % But this lets us check if everything is okay by seeing if the file exists and means we can save somewhere else later if we want
    [folder, name, ~] = fileparts(filepath);
    ascfile = fullfile(folder, [name, '.asc']);

    % Check if file already exists and if so, skip conversion
    if exist(ascfile, 'file')
        fprintf('ASC file already exists, skipping conversion.\n');
        return;
    end

    % Start converting to .asc
    fprintf('\nStart transferring EDF file to ASCII...');
    [~, cmdout] = unix(['edf2asc -p ', ascfile, ' ', filepath]);

    % Base our outputs on whether the file now exists
    if ~exist(ascfile, 'file')
        fprintf('\nError: ASC file was not created. Printing output:\n');
        fprintf(cmdout);
        return;
    else
        fprintf('\nConversion successful, ASC file created at: %s\n', ascfile);
    end
end