function estimate = EMA(values, alpha)
    gamma = 1 / (1 - alpha);
    t = 1:length(values);
    weights = gamma .^ t;
    estimate = sum(weights .* values) / sum(weights);
end