function filename = incrementFilename(runNumber, subjectID, savepath)
    filename = ['d', datestr(now,'yyyymmdd'), '_', subjectID, '_run', num2str(runNumber,'%03d')];
    filenameIdx = 2;
    while exist(fullfile(savepath, strjoin([filename, '.mat'], '')), 'file')
        filename = [filename, '_', str(filenameIdx)];
    end
    filename = strjoin(filename, '');
end