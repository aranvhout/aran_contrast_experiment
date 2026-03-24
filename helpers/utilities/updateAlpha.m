function newEstimate = updateAlpha(prevEstimate, currValue, alpha)
    newEstimate = (1-alpha) * prevEstimate + alpha * currValue;
end