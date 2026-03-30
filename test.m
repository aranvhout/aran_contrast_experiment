function performanceThreshold = c1(pCorrect, behVariance, behBias)
f  = @(b) normcdf((b + behBias)/behVariance) + normcdf((b - behBias)/behVariance) - 1 - pCorrect;
b0 = behVariance * norminv((pCorrect + 1) / 2);  % zero-bias closed form as starting point

% Use FZERO to find the root
performanceThreshold = fzero(f, b0);
end

function performanceThreshold = c2(pCorrect, behVariance, behBias, beta)
f  = @(b) ...
    (1-beta) * (normcdf((b + behBias)/behVariance) + normcdf((b - behBias)/behVariance) - 1 - pCorrect) ...
    + beta * ((b * 2) / 180);
b0 = behVariance * norminv((pCorrect + 1) / 2);  % zero-bias and zero guess rate closed form as starting point

% Use FZERO to find the root
performanceThreshold = fzero(f, b0);
end

p = 0.8;
v = 8;
b = -1;
beta = 0.2;
c1(p, v, b)
c2(p, v, b, beta)