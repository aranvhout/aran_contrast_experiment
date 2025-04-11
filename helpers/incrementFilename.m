function filename = incrementFilename(runNumber, subjectID, savepath)
    rootFilename = ['d', datestr(now,'yy.mm.dd'), '-', subjectID, '-', num2str(runNumber,'%03d')];
    
    % Increment until file does not exist
    filenameIdx = 2;
    filename = rootFilename;
    while exist(fullfile(savepath, strjoin([filename, '.mat'], '')), 'file')
        filename = [rootFilename, '-', str(filenameIdx)];
    end
    filename = strjoin(filename, '');
end