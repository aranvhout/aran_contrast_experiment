function convertToAsc(filepath)
    arguments
        filepath (1, :) {mustBeTextScalar}
    end
    % Filepath must be a char array for the eyetracker function to work so we convert it if it is a string
    filepath = char(filepath);

    % Start converting to .asc
    fprintf('\nStart transferring EDF file to ASCII...');
    % [folder, name, ~] = fileparts(filepath);
    [~, cmdout] = unix(['edf2asc ', filepath]);

    fprintf(cmdout);

    % if contains(cmdout, 'Converted successfully')
    %     fprintf('Converted sucessfully.');
    % else
    %     fprintf('\nWarning: edf file maybe corrupt or not properly transferred.\n');
    % end
end