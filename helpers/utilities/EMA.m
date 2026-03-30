function estimate = EMA(values, beta)
% Implementation of the bias-corrected (closed form) exponential moving average (EMA)
    t = reshape(numel(values):-1:1, size(values));  % reshape in case of column vector
    weights = beta .^ t;
    weights_norm = weights ./ sum(weights);

    estimate = sum(weights_norm .* values);
end
