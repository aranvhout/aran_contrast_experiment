function [design_matrix] = gen_designMat()
% Gnerate design matrix for every subject.
% ramdomize levels of: mapping for reference stimuli (2 conditions),
%                      orientation of reference stimuli (2 conditions),
%                      direction of staircase (2 conditions),
%                      contrast level (3 conditions).

% Created on Sat Jun 18 10:40:22 2024

% @author: yuxdai
refOrientations = [22.5, 157.5];
nTrialsPerRun = 30; % number of trials per run


% Define differences in orienation and the number of trials for each difference
orientationDifferences = [1, 2, 3, 4, 7, 12];
% Must all be even numbers
nTrialsPerDif = [4, 10, 30, 30, 10, 4];
nTrialsPerDif = [2, 2, 2, 2, 2, 2];

% Double both arrays to account for positive and negative values
orientationDifferences = [orientationDifferences -orientationDifferences];
nTrialsPerDif = [nTrialsPerDif nTrialsPerDif];

refOrientations = reshape(refOrientations, 1, 2);

nRefs = length(refOrientations);
nTrialsPerRef = sum(nTrialsPerDif);
% nRuns = round(nTrialsPerRef / nTrialsPerRun); % number of runs

output = zeros(nTrialsPerRef, 2, length(refOrientations));
for ref_idx = 1:nRefs
    ref = refOrientations(ref_idx);

    idx = 1;
    refOutput = zeros(nTrialsPerRef, 2);
    for dif_idx = 1:length(orientationDifferences)
        dif = orientationDifferences(dif_idx); nRepeats = nTrialsPerDif(dif_idx)/2;

        refOutput(idx:idx+nRepeats-1, :) = [ref, dif];
        idx = idx + nRepeats;
    end
    refOutput(nTrialsPerRef/2+1:end, :) = refOutput(1:nTrialsPerRef/2, [2 1]);
    output(:, :, ref_idx) = refOutput;
end


% Define array of differences in orientation the specific number of times
relProbeOris = cell2mat(arrayfun( ...
    @(dif, n) repmat(dif, 1, n), ...
    orientationDifferences, nTrialsPerDif, ...
    UniformOutput=false ...
));
relProbeOris = [relProbeOris, -relProbeOris];  % improve for 2 directions


% generate design matrix
design_matrix(1:nTrials) = struct('run', [], 'contrast', [], 'OriDiff', [], 'orientation', [], 'ref_map', []);
designMat = table();



% combine orientation and contrast levels
cond_mat = zeros(nTrials, 2);
cond_mat(:,1) = repelem(contrast_levels, 1, length(ori_list));
cond_mat(:,2) = repmat(ori_list, 1, length(contrast_levels));
cond_mat = Shuffle(cond_mat, 2);

% evenly distribute contrast levels across runs
tmp = num2cell(repmat(1:nRuns, nTrialsPerRun, 1));
tmp = reshape(tmp, nTrials, 1);
[design_matrix(1:nTrials).run] = tmp{:};
tmp = num2cell(even_cond_mat(:,1));

[design_matrix(1:nTrials).contrast] = tmp{:};
tmp = num2cell(even_cond_mat(:,2));

[design_matrix(1:nTrials).OriDiff] = tmp{:};
tmp = num2cell(Shuffle(repmat(refOrientations,1,nTrials / 2)'));
[design_matrix(1:nTrials).orientation] = tmp{:};
tmp = num2cell(Shuffle(repmat([1, 2], 1, nTrials / 2)'));
[design_matrix(1:nTrials).ref_map] = tmp{:};
