function loglike = cdf_loglike(guess, levels, raw_data, fix_mu)
% cdf log likelihood function
% levels: the levels of the stimuli (e.g. orientation offset)
% raw_data: 2D matrix, each row is the data for one condition
%           the first column is the count of correct trials, the second column is total trials of each condition
% guess: initial guess for the parameters [mu, sigma]
% fix_mu: whether to fix mu to 0 (true/false)

% Created on Wen Apr 03 11:44:24 2024

% @author: yuxdai

%% set the initial guess
if fix_mu
    mu = 0;
    if length(guess) == 1
        sigma = guess;
    else
        sigma = guess(2);
    end
else
    mu = guess(1);
    sigma = guess(2);
end

Nconditions = length(levels);

% calculate the probability of each condition
loglike = 0;
for i = 1: Nconditions
    p = normcdf(levels(i), mu, sigma);
    if p == 0
        % p = 1/2/raw_data(2, i);
        p = 0.01;
    elseif p == 1
        % p = 1 - 1/2/raw_data(2, i);
        p = 0.99;
    end
    loglike = loglike - (raw_data(1, i) * log(p) + (raw_data(2, i) - raw_data(1, i)) * log(1 - p));
end

end
