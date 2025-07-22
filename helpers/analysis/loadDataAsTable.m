function T = loadDataAsTable(rootFolder, baseFolder, projectName, fileSuffix, ppN)
    % Initialise the BIDSFileHandler and get all file paths for a current subject
    filePaths = BIDSFileHandler(rootFolder, baseFolder, projectName, fileSuffix, ppN).allPathsInSubject();
    nFiles = length(filePaths);
    if nFiles == 0; error('No files found for the specified participant.'); end

    T = table();
    for pathIdx = 1:nFiles
        % TODO check equality of config structs across files
        c = load(filePaths{pathIdx});

        if pathIdx == 1
            % If first path, intialise config variables and table structure
            T1 = c.tInfo;
            nRows = height(T1);

            % Preallocate table using columns
            T = table(size=[nRows*nFiles, width(T1)], VariableTypes=T1.Properties.VariableTypes, VariableNames=T1.Properties.VariableNames);
            T(1:nRows, :) = T1;
        else
            startIdx = nRows*(pathIdx-1)+1;
            T(startIdx:startIdx+nRows-1, :) = c.tInfo;
        end
    end
end