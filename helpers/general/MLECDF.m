function [psych_params, CI, maxloglikelihood] = MLECDF(levels, k, n, f0)
%MLE_CDF Maximum likelihood estimation for cumulative distribution function (CDF)
% This function fits a cumulative Gaussian function to the provided data
% using maximum likelihood estimation (MLE).
% It returns the estimated parameters, confidence intervals, and maximum log likelihood.
%
% Inputs:
%   levels: vector of stimulus levels (e.g., orientation offsets)
%   raw_data: 2D matrix where each row corresponds to a condition
%             the first column is the count of correct trials, the second column is total trials of each condition
%   f0: initial guess for the parameters [mu, sigma] or [sigma]. If only sigma is provided, MU IS FIXED TO 0.
%
% Outputs:
%   psych_params: estimated parameters [mu, sigma]
%   CI: confidence intervals for the estimated parameters
%   maxloglikelihood: maximum log likelihood value
%
% Created on Wen Apr 03 11:16:24 2024
% @author: yuxdai
arguments
    levels (:,1) double
    k (:,1) double
    n (:,1) double
    f0 (1,:) double = [0, 1]        % Default initial guess for [mu, sigma]
end

%  Run the fminsearch optimization to find the maximum likelihood estimates
options = optimset('fminsearch');
[psych_params, minus_maxloglikelihood] = fminsearch(@NLLCDF, f0, options, levels, k, n);
maxloglikelihood = -minus_maxloglikelihood;


% Calculate 95% CIs
% Extract MLEs
muHat = psych_params(1); sigmaHat = psych_params(2);
% Define confidence threshold (95% CI)
threshold = maxloglikelihood - 1.92;

% Define parameter ranges around which to search
sigmaRange = linspace(sigmaHat / 2, sigmaHat * 2, 100);

% Compute profile likelihoods for sigma
sigmaProfileLoglike = zeros(size(sigmaRange));
for i = 1:length(sigmaRange); sigmaProfileLoglike(i) = -NLLCDF([muHat, sigmaRange(i)], levels, k, n); end

% Find bounds for sigma
sigmaLower = sigmaRange(find(sigmaProfileLoglike >= threshold, 1, 'first'));
sigmaUpper = sigmaRange(find(sigmaProfileLoglike >= threshold, 1, 'last'));
CI = [sigmaLower, sigmaUpper];

% Calculate for mu
% muRange = linspace(muHat - 3 * sigmaHat, muHat + 3 * sigmaHat, 100);
% muProfileLoglike = zeros(size(muRange));
% for i = 1:length(sigmaRange)
%     muProfileLoglike(i) = -NLLCDF([muRange(i), sigmaHat], levels, k, n);
% end

end

function NLL = NLLCDF(parameters, levels, k, n)
% NLLCDF Calculates the negative log likelihood for a cumulative distribution function (CDF)
%   Calculates the maximum log likelihood for a cumulative distribution function (CDF)
%   given the levels of the stimuli and the raw data.
%
% Inputs:
%   parameters: vector containing [mu, sigma] or [sigma]. If only sigma is provided, mu is assumed to be 0.
%   levels: vector of stimulus levels (e.g., orientation offsets)
%   k: vector containing the number of correct responses for each level
%   n: vector containing the total number of trials for each level

% Assume mu is 0 if only sigma is provided
if isscalar(parameters); mu = 0; sigma = parameters(1);
else; mu = parameters(1); sigma = parameters(2); end

% Calculate the negative log likelihood
cdf = normcdf(levels, mu, sigma);
cdf = min(max(cdf, 0.001), 0.999);  % ensure probabilities are within (0, 1) to avoid log(0)
NLL = -sum(k.*log(cdf) + (n-k).*log(1-cdf));
end