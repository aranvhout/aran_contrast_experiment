function contrasts = calcStimContrasts(n, contrastRange, spacing)
%CALCSTIMCONTRASTS Calculates a set of n 'balanced' stimulus contrasts.
%
%   CONTRASTS = CALCSTIMCONTRASTS(N, CONTRASTRANGE, SPACING) calculates a set
%   of n stimulus contrasts that are evenly distributed across the given
%   range. The function divides the range into n equal-width bins and selects
%   one value randomly from within each bin, then shuffles the order.
%   This mirrors CALCSTIMANGLES, except that contrast is continuous (not integer).
%
%   Inputs:
%       N (scalar):              Number of trials in the run.
%       CONTRASTRANGE (1x2):     [min max] contrast, each between 0 and 1.
%                                Default [0.05 0.2] (PLACEHOLDER, set this to your own range).
%       SPACING (string):        "linear" (equal-width bins in contrast) or
%                                "log" (equal-width bins in log contrast, so low
%                                contrasts are sampled more densely). Default "linear".
%
%   Outputs:
%       CONTRASTS (nx1 array): Stimulus contrasts (0-1), in random order.
%
%   Example:
%       C = CALCSTIMCONTRASTS(18, [0.05 0.3], "log");
%
%   Uses MATLAB's global RNG, so it is reproducible when called after rng(seed),
%   as in runMatch.
arguments
    n (1,1) double {mustBeInteger, mustBePositive} = 2
    contrastRange (1,2) double {mustBeGreaterThan(contrastRange, 0), mustBeLessThanOrEqual(contrastRange, 1)} = [0.05 0.2]
    spacing (1,1) string {mustBeMember(spacing, ["linear", "log"])} = "linear"
end
if contrastRange(1) >= contrastRange(2)
    error('contrastRange must be [min max] with min < max.');
end

% Work in linear or log contrast units, so binning is equal-width in that space
if spacing == "log"
    lims = log(contrastRange);
else
    lims = contrastRange;
end

edges = linspace(lims(1), lims(2), n + 1)';   % bin edges (n+1 x 1)
binWidth = diff(edges);                       % width of each bin (n x 1)

% One uniformly random value inside each bin
vals = edges(1:end-1) + rand(n, 1) .* binWidth;

% Back to contrast units
if spacing == "log"; vals = exp(vals); end

% Shuffle so the order across trials is random
contrasts = vals(randperm(n));
end