fprintf('Option 3 (Sigmoid-like):\n y(1) = %.3f\n y(10) = %.3f\n', sigmoidLike(1), sigmoidLike(10));
function y = sigmoidLike3(x)
    % Hardcode values because that's what we want for this
    k = 0.5;  % controls steepness
    x0 = 4;    % shifts the curve horizontally

    % Calculate values
    y = min((0.85 ./ (1 + exp(k * (x - x0)))) + 0.1, 1);
end
function y = sigmoidLike(x)
    y = 1/x;
end


