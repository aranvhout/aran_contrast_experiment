fileHandler = BIDSFileHandler(rootFolder, baseFolder, projectName, fileSuffix, ppN);
paths = fileHandler.allPathsInSubject();
for path = paths
    tmp = load(path);
    tmp.d = rmfield(tmp.d, 'monitor');
    tmp.d.monitorName = "Behavioural lab 2";
    save(path, '-struct', 'tmp');  % save fields of struct individually
end