function [design_matrix] = gen_designMat(contrast_levels, n_trials_pr, ref_orientation)
% Gnerate design matrix for every subject.
% ramdomize levels of: mapping for reference stimuli (2 conditions),
%                      orientation of reference stimuli (2 conditions),
%                      direction of staircase (2 conditions),
%                      contrast level (3 conditions).

% Created on Sat Jun 18 10:40:22 2024

% @author: yuxdai

%% Set up parameters
if nargin < 1
    contrast_levels = [0.01, 0.03, 0.05];
    n_trials_pr = 30;
    ref_orientation = [22.5, 157.5];
elseif nargin < 2
    n_trials_pr = 30;
    ref_orientation = [22.5, 157.5];
elseif nargin < 3
    ref_orientation = [22.5, 157.5];
end

%% define parameters
% define orientation difference
OriDiff = [1, 2, 3, 4, 7, 12];
rep_pc = [5, 10, 30, 30, 10, 5]; % repetitions per orientation difference - 90 trials in total
conds = arrayfun(@(o,r) [o, r], OriDiff, rep_pc, 'UniformOutput', false);
ori_list = cell2mat(cellfun(@(x) repmat(x(1),1,x(2)), conds, 'UniformOutput', false));
ori_list = [ori_list, -ori_list]; % 2 directions

% reparameterize ref_orientation
if length(ref_orientation) == 1
    ref_orientation = repmat(ref_orientation, 1, 2);
end

% reshape ref_orientation
ref_orientation = reshape(ref_orientation, 1, 2);

% Number of trials
total_n_trials = length(ori_list) * length(contrast_levels);

% Number of runs
n_runs = round(total_n_trials / n_trials_pr);

% generate design matrix
design_matrix(1:total_n_trials) = struct('run', [], 'contrast', [], 'OriDiff', [], 'orientation', [], 'ref_map', []);

%% assign conditions

% combine orientation and contrast levels
cond_mat = zeros(total_n_trials, 2);
cond_mat(:,1) = repelem(contrast_levels, 1, length(ori_list));
cond_mat(:,2) = repmat(ori_list, 1, length(contrast_levels));
cond_mat = Shuffle(cond_mat, 2);

% evenly distribute contrast levels across runs
even_cond_mat = [];
contrast_designMat = arrayfun(@(x) cond_mat(cond_mat(:,1)==x,:), contrast_levels, 'UniformOutput', false);
for i = 1:n_runs
    n_cond_trial = n_trials_pr / length(contrast_levels);
    tmp_run_mat = cellfun(@(x) x((i-1)*n_cond_trial+1:i*n_cond_trial,:), contrast_designMat, 'UniformOutput', false);
    tmp_run_mat = cell2mat(tmp_run_mat');
    even_cond_mat = [even_cond_mat; Shuffle(tmp_run_mat,2)];
end

tmp = num2cell(repmat(1:n_runs, n_trials_pr, 1));
tmp = reshape(tmp, total_n_trials, 1);
[design_matrix(1:total_n_trials).run] = tmp{:};
tmp = num2cell(even_cond_mat(:,1));
[design_matrix(1:total_n_trials).contrast] = tmp{:};
tmp = num2cell(even_cond_mat(:,2));
[design_matrix(1:total_n_trials).OriDiff] = tmp{:};
tmp = num2cell(Shuffle(repmat(ref_orientation,1,total_n_trials / 2)'));
[design_matrix(1:total_n_trials).orientation] = tmp{:};
tmp = num2cell(Shuffle(repmat([1, 2], 1, total_n_trials / 2)'));
[design_matrix(1:total_n_trials).ref_map] = tmp{:};
