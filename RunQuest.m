% GENERAL CLASS TO HANDLE FILES USING BIDS STANDARD
classdef RunQuest < handle  % Handle classes aren't copied when you pass them into functions
properties
    threshold (1, 1) double     % Desired threshold for the psychometric curve, from 0-1
    x         (1, :) double     % X-axis values for the psychometric curve
    prior     (1, :) double     % Prior y-values for the psychometric curve 
    
    % Automated values
    idx (1, 1) double = 1               % which idx of the row history we have reached
    stepSize (1, 1) double              % Step size for the x-axis
    posteriorHistory (:, :) double      % Posterior y-values for the psychometric curve FOR ALL HISTORY OF THE CURVE

    % CDF values
    cdfSigma (1, 1) double = 5          % for now 
    guessRate (1, 1) double = 0.01      % for now
    lapseRate (1, 1) double = 0.01      % for now
end

methods
    % Constructor
    function obj = RunQuest(threshold, x, prior, nTrials)
        obj.threshold = threshold;
        obj.x = x;
        obj.stepSize = x(2) - x(1);

        % Initialise the posterior 
        % Each row of the posterior will be a distribution
        obj.posteriorHistory = zeros(nTrials, length(obj.x));
        obj.posteriorHistory(1, :) = prior / (sum(prior) * obj.stepSize);  % store the first posterior as a normalised prior
    end

    function p = posterior(obj); p = obj.posteriorHistory(obj.idx, :); end

    function updatePosterior(obj, intensity, response)
        % THIS IS THE MAIN FUNCTION THAT WILL BE USED EXTERNALLY
        % Update the idx and fill it in with the new posterior
        obj.posteriorHistory(obj.idx+1, :) = obj.calculatePosterior(intensity, response);
        obj.idx = obj.idx + 1;
    end

    function estimate = currentEstimate(obj)
        % Uses the posterior mean to generate the estimate
        estimate = sum(obj.x .* obj.posterior) * obj.stepSize;
    end

    function posterior = calculatePosterior(obj, intensity, response)
        % Calculate the likelihood function
        likelihood = obj.calculateLikelihood(intensity, response);

        % Compute the posterior and normalise
        posterior = likelihood .* obj.posterior;
        posterior = posterior / (sum(posterior) * obj.stepSize);  % Always normalise the posterior
    end

    function likelihood = calculateLikelihood(obj, intensity, response)
        arguments
            obj
            intensity (1,1) double
            response (1,1) logical
        end
        % This function calculates the likelihood of the participant's response given the intensity, threshold, and cdf_sigma
        % We can think of the function as defined this way: "If I am at threshold performance at the current x-value, and I presented a stimulus with the current stimulus intensity, what is the probabilty I would get the response I received"

        % We want our CDF function to have a prob of threshold at the given intensity value
        % To work this out we use the inverse of a CDF with mean at 0 to get the x-distance. Then we subtract this from the estimate to get our mean for the CDF
        offset = norminv(obj.threshold, 0, obj.cdfSigma);
        cdf = normcdf(obj.x, intensity + offset, obj.cdfSigma);
        
        % If the participant was correct, we use an inverse CDf because the probability of getting a correct response is highest when the desired difficulty is lower
        if response; likelihood = 1 - cdf;
            
        % If participant is wrong, we use a flipped CDF, meaning there's a higher probability that the threshold for 40% is bigger than we think it is
        else; likelihood = cdf;
        end

        % Adjust for guess and lapse rates by compressing it in the y-axis
        likelihood = likelihood * (1 - obj.guessRate - obj.lapseRate) + obj.guessRate;
    end

    function plot(obj)
        plot(obj.x, obj.posterior);
    end
end
end
