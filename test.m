% Define threshold performance and x-range for task difficulty (in degrees)
threshold = 0.4;
x = linspace(0, 30, 1000);

% Define the prior
mu = 10;
sigma = 5;
prior = normpdf(x, mu, sigma);

% Initialise RunQuest class with these variables
rq = RunQuest(threshold, x, prior);

% --- SIMULATE A TRIAL ---
% First we get the current estimate
estimate = rq.currentEstimate();

% Let's assume we can use this estimate for the difficulty (i.e. if we're starting a new block)
% We also assume our participant gets it right
rq.posterior = rq.calculatePosterior(rq.calculateLikelihood(estimate, true));
