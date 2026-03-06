function newEstimate = updateBehVariance(prevEstimate, currValue, alpha)
    newEstimate = (1-alpha) * prevEstimate + alpha * currValue;
end