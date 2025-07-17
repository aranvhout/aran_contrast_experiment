function sub_behav_ana(iSubj)
% Preview for behavior data of each participant. Visualize RT histogram and fit cumulative gaussian function
% for psychometric curve.

% Created on Wed 5 June 13:27:31 2024

% @author: yuxdai

%% Load data

% iSubj = '20';

% addpath /home/viscomp/matlab_toolboxes/stats

% close all;
% root_dir = "/home/viscomp/yuxdai/ExtNoi/Exp_Data"; % change this to corresponding directory
% root_dir = "D:\VisCompLab\ExtNoi\Exp_Data";
root_dir = "P:\3019900.01\raw";
% fprintf('directory: %s\n', root_dir);
savepath = fullfile(pwd, 'sub_beh_result/');
fix_mu = input('Fix mu to 0?(y/n)', "s");
% fix_mu = 'y';
fit_method = input('Fit method? (1: least sqaure error, 2: maximum likelihood):', "s");
fit_method = str2double(fit_method);
fitting_methods = {'OLS','MLE'};
% if ~ismember(fit_method, [1, 2])
%     error('fit method not recognized');
% end
% fix_mu = 'y';
% fit_method = 2;
% fit_method = 1;

% MLE
fit_method = 2;

tic;
% data_dir = fullfile(root_dir, sprintf('Subj%s', iSubj));
data_dir = fullfile(root_dir, sprintf('sub-b%s', iSubj), 'ses-1', 'beh');
files = dir(data_dir);
filenames = {files.name};
idx = cellfun('isempty',regexp(filenames,'\w*_\d\d_run0\d\d.mat'));
filenames = filenames(~idx);
sub_trial_info = cell(size(filenames));
% contrast_level = zeros(size(filenames));
for i = 1:size(filenames,2)
    load(fullfile(data_dir,filenames{i}), 'trial_info');
    sub_trial_info{i} = trial_info;
end
toc

%% investigate different contrast level
OrisDiff = [];
Resp = [];
RefMap = [];
Contrast = [];
for i = 1: numel(sub_trial_info)
    OrisDiff = [OrisDiff, sub_trial_info{i}.OrisDiff];
    Resp = [Resp, sub_trial_info{i}.Resp];
    RefMap = [RefMap, sub_trial_info{i}.RefMap];
    Contrast = [Contrast, sub_trial_info{i}.Contrast];
end

total_miss_rate = length(Resp(isnan(Resp)))/length(Resp);
fprintf('total miss rate = %.3f\n', total_miss_rate);

c_level = unique(Contrast);
psy_mu = zeros(size(c_level));
psy_sigma = zeros(size(c_level));
sigma_confint= zeros(2,length(c_level));
figure('Position', [100, 100, 1600, 400]);
tiledlayout(1,3,'Padding', 'compact', 'TileSpacing', 'compact');
for c_idx = c_level
    tmp_ori_diff = OrisDiff(Contrast == c_idx);
    tmp_resp = Resp(Contrast == c_idx);
    tmp_ref_map = RefMap(Contrast == c_idx);

    % calculate target grating report rate
    miss_idx = isnan(tmp_resp);
    miss_rate = sum(miss_idx)/size(miss_idx,2);
    fprintf('for contrast = %.3f, miss rate = %.3f\n',c_idx,miss_rate);
    tmp_ref_map = tmp_ref_map(~miss_idx);
    tmp_resp = tmp_resp(~miss_idx);
    tmp_ori_diff = tmp_ori_diff(~miss_idx);

    % psychometric curve
    target_report = tmp_ref_map ~= tmp_resp;
    fitting_pts = unique(tmp_ori_diff);
    p_crt = zeros(size(fitting_pts));
    for i = 1:length(fitting_pts)
        p_crt(i) = mean(target_report(tmp_ori_diff == fitting_pts(i)));
    end

    % generate data for maximum likelihood estimation
    levels = unique(tmp_ori_diff);
    rep_list = arrayfun(@(x) numel(find(tmp_ori_diff == x)), levels);
    clk_list = arrayfun(@(x) numel(find(tmp_ori_diff == x & target_report == 1)), levels);
    fit_data = [clk_list; rep_list];

    % fit
    if fit_method == 1
        if fix_mu == 'y'
            ft = fittype('normcdf(x, 0, sigma)');
            f = fit(fitting_pts', p_crt', ft, 'StartPoint', 1);
            sigma = f.sigma/sqrt(2);
            fprintf('fitted sigma = %.3f\n', sigma);
            psy_sigma(c_idx == c_level) = sigma;
            sigma_confint(:,c_idx == c_level) = confint(f)/sqrt(2);
            fprintf('95%% CI for sigma: [%.3f, %.3f]\n', sigma_confint(1,c_idx == c_level), sigma_confint(2,c_idx == c_level));
        else
            ft = fittype('normcdf(x, mu, sigma)');
            f = fit(fitting_pts', p_crt', ft, ...
                'StartPoint', [0, 1], ...
                'Lower', [-1, 0]);
            sigma = f.sigma/sqrt(2);
            fprintf('fitted sigma = %.3f, fitted mu = %.3f\n', sigma, f.mu);
            psy_mu(c_idx == c_level) = f.mu;
            psy_sigma(c_idx == c_level) = sigma;
            sigma_confint(:,c_idx == c_level) = confint(f)/sqrt(2);
            fprintf('95%% CI for sigma: [%.3f, %.3f]\n', sigma_confint(1,c_idx == c_level), sigma_confint(2,c_idx == c_level));
        end
        
    elseif fit_method == 2
        if fix_mu == 'y'
            [psych_params, CI, maxloglikelihood] = mle_cdf(levels, fit_data, [0,2], 1);
        else
            [psych_params, CI, maxloglikelihood] = mle_cdf(levels, fit_data, [0,2], 0);
        end
        sigma = psych_params(2)/sqrt(2);
        sigma_CI = CI/sqrt(2);
        sigma_confint(:,c_idx == c_level) = sigma_CI;
        % fit_sigmas(sig_list == sig_m) = sigma;
        % fit_mu = psych_params(1);
        psy_sigma(c_idx == c_level) = sigma;
        if fix_mu == 'n'
            psy_mu(c_idx == c_level) = psych_params(1);
        end
        fprintf('mle fitted sigma = %.3f, fitted mu = %.3f\n', sigma, psy_mu(c_idx == c_level));
        fprintf('95%% CI for sigma: [%.3f, %.3f]\n', sigma_CI(1), sigma_CI(2));
    else
        error('fit method not recognized');
    end

    % plot
    nexttile;
    tmp_x = -12:0.1:12;
    if fit_method == 1
        plot(tmp_x, f(tmp_x));
    else
        plot(tmp_x, normcdf(tmp_x, psy_mu(c_idx == c_level), sigma));
    end
    hold on
    scatter(fitting_pts, p_crt, 3*fit_data(2,:), 'filled');
    xlim([tmp_x(1),tmp_x(end)]);
    xlabel('Orientation difference');
    ylabel('Proportion of report target stimulus more clockwise');
    if fix_mu == 'y'
        title(sprintf('Contrast level: %.2f, \\sigma_{fitted} = %.3f', ...
            c_idx, sigma));
    else
        title(sprintf('Contrast level: %.2f, \\sigma_{fitted} = %.3f, \\mu_{fitted} = %.3f', ...
            c_idx, sigma, psy_mu(c_idx == c_level)));
    end

end
sgtitle(['Subject ' iSubj]);
saveas(gcf, fullfile(savepath, sprintf('sub%s_fitting_%s.png', iSubj, cell2mat(fitting_methods(fit_method)))));

% plot change of sigma and mu
figure;
plot(c_level, psy_sigma, 'bo-');
hold on;
% plot confidence interval as shaded area
x = [c_level, fliplr(c_level)];
y = [sigma_confint(1,:), fliplr(sigma_confint(2,:))];
fill(x, y, 'b', 'FaceAlpha', 0.2, 'LineStyle', 'none');
xlabel('Contrast level');
xlim([0.01,0.1]);
sub_sig_max = max([psy_sigma;sigma_confint], [],'all');
sub_sig_min = min([psy_sigma;sigma_confint], [],'all');
ylim([min(1.5, sub_sig_min), max(7, sub_sig_max)]);
title(['Subject ', iSubj, ' Fitted \sigma ', cell2mat(fitting_methods(fit_method))]);
ylabel('\sigma');
saveas(gcf, fullfile(savepath, sprintf('sub%s_sigma_%s.png', iSubj, cell2mat(fitting_methods(fit_method)))));

