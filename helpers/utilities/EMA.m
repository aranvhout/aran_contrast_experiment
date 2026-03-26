function estimate = EMA(values, alpha)
    gamma = 1 / (1 - alpha);
    t = reshape(1:numel(values), size(values));
    weights = gamma .^ t;
    estimate = sum(weights .* values) / sum(weights);
end