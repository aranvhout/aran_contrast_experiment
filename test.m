CLUT = ones(256, 3);  % Need one more value than number of colours
temptrial = linspace(0, 1, 255)';  % gen column vector of colour levels
CLUT(1:end-1, :) = repmat(temptrial, [1 3]);