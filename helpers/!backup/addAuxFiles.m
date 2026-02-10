function analyseMatchTask()
%  Plot psychometric curve for a given participant in the 2AFC task
%  using maximum likelihood estimation (MLE) for the cumulative distribution function (CDF).

% INITIALISE VARIABLES 
addpath(genpath('helpers'))
beep off
close all

% Folder to analyse within
rootFolder = "P:\3019009.02\pilot-raw\sub-p06\ses-beh03\beh";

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