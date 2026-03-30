function performanceThreshold = calcPerformanceThreshold(pCorrect, behVariance, behBias, guessRate)
% T2 Compute performance threshold from proportion correct and behavioral parameters.
%
%   performanceThreshold = T2(pCorrect, behVariance, behBias) inverts the
%   psychometric success probability model:
%
%       p = (1-guessRate) * Phi((b + mu) / sigma) + Phi((b - mu) / sigma) - 1
%           + (guessRate) * (b / 90)
%
%   where Phi is the standard normal CDF, returning the threshold b that
%   corresponds to a given proportion correct p.
%
%   When behBias and guessRate are zero this reduces to the closed-form solution
%   b = behVariance * norminv((pCorrect + 1) / 2).
%   For nonzero bias or guessRate the root is found numerically via FZERO, seeded with
%   the zero-bias solution as an initial estimate.
%
%   Inputs:
%       pCorrect    - Proportion correct (scalar, 0 < pCorrect < 1)
%       behVariance - Behavioral variance / sigma (scalar, > 0)
%       behBias     - Behavioral bias / mu (scalar)
%       guessRate        - Guess rate parameter (scalar, 0 < guessRate < 1)
%
%   Output:
%       performanceThreshold - Threshold b satisfying the model equation
%
%   See also NORMCDF, NORMINV, FZERO.

f  = @(b) ...
    (1-guessRate) * (normcdf((b + behBias)/behVariance) + normcdf((b - behBias)/behVariance) - 1 - pCorrect) ...
    + guessRate * (b / 90);
b0 = behVariance * norminv((pCorrect + 1) / 2);  % zero-bias and zero guess rate closed form as starting point

% Use FZERO to find the root
performanceThreshold = fzero(f, b0);
end