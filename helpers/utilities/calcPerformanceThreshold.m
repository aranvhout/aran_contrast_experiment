function performanceThreshold = calcPerformanceThreshold(pCorrect, behVariance)
    performanceThreshold = behVariance .* norminv((pCorrect) / 2);
end