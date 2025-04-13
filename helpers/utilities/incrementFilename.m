function filename = incrementFilename(runNumber, subjectID, savepath)
% INCREMENTFILENAME  Generate a unique, incremented filename for saving data
%
%   FILENAME = INCREMENTFILENAME(RUN_NUMBER, SUBJECT_ID, SAVE_PATH) generates a
%   filename based on the current date, subject ID and run number. If a file with 
%   this name already exists, it appends an incrementing number until it finds
%   a unique filename.
%
% Returns:
%   FILENAME - String. The generated unique filename, without extension.
%
%   RR 25.04.13

arguments
    runNumber (1,1) double {mustBeInteger, mustBePositive}
    subjectID (1,:) char
    savepath (1,:) char
end

rootFilename = ['d', datestr(now,'yy.mm.dd'), '-', subjectID, '-', num2str(runNumber,'%03d')];

% Increment until file does not exist
filenameIdx = 2;
filename = rootFilename;
while exist(fullfile(savepath, strjoin([filename, '.mat'], '')), 'file')
    filename = [rootFilename, '-', str(filenameIdx)];
end
filename = strjoin(filename, '');

end