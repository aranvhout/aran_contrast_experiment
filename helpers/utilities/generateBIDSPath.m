% Helper function to generate the full path for the filename
function [path, folderpath] = generateBIDSPath(rootFolder, projectName, subjectN, sessionN, runN)
    folderpathTemplate = '%s/%s/sub-%02d/ses-%02d/beh';
    filepathTemplate = 'sub-%02d_ses-%02d_task-%s_run-%02d_beh.mat';
    folderpath = sprintf(folderpathTemplate, rootFolder, projectName, subjectN, sessionN);
    filename = sprintf(filepathTemplate, subjectN, sessionN, projectName, runN);
    path = fullfile(folderpath, filename);
end