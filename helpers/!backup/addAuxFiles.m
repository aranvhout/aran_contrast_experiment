function addAuxFiles(rootFolder)
%  Plot psychometric curve for a given participant in the 2AFC task
%  using maximum likelihood estimation (MLE) for the cumulative distribution function (CDF).
%  rootFolder is NOT relative, so use fullfile(pwd, rootFolder) if the files are stored locally.

% INITIALISE VARIABLES 
addpath(genpath('helpers'))
beep off
close all

% Get filenames
files = dir(fullfile(rootFolder,'*.mat'));
files = files(~[files.isdir]);
filenames = fullfile({files.folder}, {files.name});

lookahead = '(?!.*_).*$';

for n = filenames
    name = n{1};
    tmp = load(name);

    % Generate new filenames
    savenames.parameters = regexprep(name, lookahead, 'parameters.json');
    savenames.trialInfo = regexprep(name, lookahead, 'trialInfo.csv');
    savenames.errors = regexprep(name, lookahead, 'errors.csv');
    savenames.responseTable = regexprep(name, lookahead, 'responseTable.csv');

    % Save the individual structures in the same folder
    params = struct('g', tmp.g, 's', tmp.s, 't', tmp.t, 'd', tmp.d, 'k', tmp.k, 'pix', tmp.pix);
    writelines(jsonencode(params, 'PrettyPrint',true), savenames.parameters);
    writetable(tmp.tInfo, savenames.trialInfo);
    writetable(tmp.responseTable, savenames.responseTable);
    writetable(tmp.errors, savenames.errors);
end


end