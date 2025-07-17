function [psych_params, CI, maxloglikelihood] = mle_cdf(levels, raw_data, guess, fix_mu)
% use maximum likelihood estimation to fit the cumulative Gaussian function
% levels: the levels of the stimuli (e.g. orientation offset)
% raw_data: 2D matrix, each row is the data for one condition
%           the first column is the count of correct trials, the second column is total trials of each condition
% guess: initial guess for the parameters [mu, sigma]
% fix_mu: whether to fix mu to 0 (true/false)

% Created on Wen Apr 03 11:16:24 2024

% @author: yuxdai

%% set up parameters

if nargin < 3
    guess = [0, 1];
    fix_mu = false;
elseif nargin < 4
    fix_mu = false;
end


options = optimset('fminsearch');
[psych_params, minus_maxloglikelihood] = fminsearch('cdf_loglike', guess, options, levels, raw_data, fix_mu);
maxloglikelihood = -minus_maxloglikelihood;

%% calculate CI 95%
% Extract MLEs
mu_hat = psych_params(1);
sigma_hat = psych_params(2);

% Define confidence threshold (95% CI)
threshold = maxloglikelihood - 1.92;

% Define parameter ranges
mu_range = linspace(mu_hat - 3 * sigma_hat, mu_hat + 3 * sigma_hat, 100);
sigma_range = linspace(sigma_hat / 2, sigma_hat * 2, 100);

% Compute profile likelihoods
mu_profile_loglike = zeros(size(mu_range));
sigma_profile_loglike = zeros(size(sigma_range));
for i = 1:length(mu_range)
    mu_profile_loglike(i) = -cdf_loglike([mu_range(i), sigma_hat], levels, raw_data, fix_mu);
    sigma_profile_loglike(i) = -cdf_loglike([mu_hat, sigma_range(i)], levels, raw_data, fix_mu);
end

% Find bounds for mu
% mu_lower = mu_range(find(mu_profile_loglike <= threshold, 1, 'first'));
% mu_upper = mu_range(find(mu_profile_loglike <= threshold, 1, 'last'));

% Find bounds for sigma
sigma_lower = sigma_range(find(sigma_profile_loglike >= threshold, 1, 'first'));
sigma_upper = sigma_range(find(sigma_profile_loglike >= threshold, 1, 'last'));

CI = [sigma_lower, sigma_upper];

% disp(['95% CI for mu: [', num2str(mu_lower), ', ', num2str(mu_upper), ']']);
% disp(['95% CI for sigma: [', num2str(sigma_lower), ', ', num2str(sigma_upper), ']']);


end

