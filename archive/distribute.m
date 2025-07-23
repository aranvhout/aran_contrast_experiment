function trialVals = distribute(values, nTrials)
nVals = numel(values);  % Number of unique values

% Error check: Ensure nTrials is divisible by nContrasts
if mod(nTrials, nVals) ~= 0; error('Number of trials must be divisible by the number of values'); end

% Create a vector with the correct number of repetitions of each contrast index
% Transpose to make it a column vector
trialVals = values(repelem(1:nVals, nTrials / nVals))';

% Shuffle the order randomly
trialVals = trialVals(randperm(nTrials));
end