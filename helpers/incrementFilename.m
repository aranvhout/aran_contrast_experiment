function filename = incrementFilename(runNumber, subjectID, savepath)
    rootFilename = ['d', datestr(now,'yy.mm.dd'), '-', subjectID, '-', num2str(runNumber,'%03d')];
    filenameIdx = 2;
    while exist(fullfile(savepath, strjoin([filename, '.mat'], '')), 'file')
        filename = [rootFilename, '-', str(filenameIdx)];
    end
    filename = strjoin(filename, '');
end