function performanceThreshold = calcPerformanceThreshold(pCorrect, behVariance)
    performanceThreshold = behVariance .* norminv((pCorrect+1) / 2);
end