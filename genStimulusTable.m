function stim = genStimulusTable(nRuns, nTrialsPerRun, nOriBins, opts)
%GENSTIMULUSTABLE Predetermines orientation and contrast for every trial of a set of runs.
%
%   STIM = GENSTIMULUSTABLE(NRUNS, NTRIALSPERRUN, NORIBINS) returns a table with
%   one row per trial for all NRUNS runs at once, so the distribution and the
%   combinations of orientation and contrast can be controlled across runs.
%
%   Design:
%     1. Orientation (0-180 deg) is divided into NORIBINS equal bins and contrast
%        into NCONBINS = NTRIALSPERRUN / NORIBINS equal bins. Every orientation bin
%        x contrast bin combination is a 'cell'. There are NTRIALSPERRUN cells.
%     2. Every run contains exactly one trial from every cell, so all runs cover
%        the same orientation x contrast space (and are comparable).
%     3. For each cell, the NRUNS values (one per run) are drawn with Latin
%        hypercube sampling inside the cell (hand-written, no toolbox needed), so no two
%        runs share a similar value and the values are spread evenly within the cell,
%        in both dimensions.
%     4. The order of the trials within each run is shuffled.
%
%   Inputs:
%       NRUNS (scalar):          Number of runs to generate stimuli for (e.g. the runs in one session).
%       NTRIALSPERRUN (scalar):  Trials per run. Must equal NORIBINS * NCONBINS.
%       NORIBINS (scalar):       Number of orientation bins. Must divide NTRIALSPERRUN.
%
%   Name-value options:
%       ContrastRange      [min max] contrast, 0-1. Default [0.05 0.8].
%       Spacing            "linear" or "log" contrast bins. Default "linear".
%       RoundOrientation   Round orientations to whole degrees (a value may then
%                          move up to 0.5 deg across a bin edge). Default false.
%       Seed               Seed for the random generator. Default NaN (use the
%                          current global RNG state). The previous RNG state is
%                          restored afterwards.
%
%   Output (table, sorted by runN then trialN):
%       runN             run index 1..NRUNS (within this set; map to your real run numbers)
%       trialN           trial order within the run (shuffled)
%       stimOrientation  orientation in degrees, 0 to <180, clockwise from vertical
%       stimContrast     contrast (0-1)
%       oriBin, conBin   bin indices of the cell the trial was drawn from
%       cell             cell index 1..NTRIALSPERRUN
%
%   Example:
%       stim = genStimulusTable(16, 20, 5, Seed=1);   % 16 runs, 20 trials, 5 x 4 cells
arguments
    nRuns (1,1) double {mustBeInteger, mustBePositive}
    nTrialsPerRun (1,1) double {mustBeInteger, mustBePositive}
    nOriBins (1,1) double {mustBeInteger, mustBePositive}
    opts.ContrastRange (1,2) double = [0.05 0.8]
    opts.Spacing (1,1) string {mustBeMember(opts.Spacing, ["linear", "log"])} = "linear"
    opts.RoundOrientation (1,1) logical = false
    opts.Seed (1,1) double = NaN
end

% Work out the number of contrast bins and check the design is legal
nConBins = nTrialsPerRun / nOriBins;
if nConBins ~= round(nConBins)
    error('nOriBins (%d) must divide nTrialsPerRun (%d) evenly, so that nOriBins * nConBins = nTrialsPerRun.', nOriBins, nTrialsPerRun);
end
if any(opts.ContrastRange <= 0) || any(opts.ContrastRange > 1) || opts.ContrastRange(1) >= opts.ContrastRange(2)
    error('ContrastRange must be [min max] with 0 < min < max <= 1.');
end

% Optionally seed the RNG, restoring the previous state when the function ends
if ~isnan(opts.Seed)
    prevRng = rng(opts.Seed, 'twister');
    restoreRng = onCleanup(@() rng(prevRng));
end

nCells = nTrialsPerRun;
R = nRuns;

% Bin edges (contrast edges are in linear or log contrast units)
if opts.Spacing == "log"; conLims = log(opts.ContrastRange); else; conLims = opts.ContrastRange; end
oriEdges = linspace(0, 180, nOriBins + 1);
conEdges = linspace(conLims(1), conLims(2), nConBins + 1);

% List every cell: orientation bin varies fastest
[oriIdx, conIdx] = ndgrid(1:nOriBins, 1:nConBins);
oriIdx = oriIdx(:);
conIdx = conIdx(:);

% Latin hypercube sampling inside each cell (hand-written, no toolbox needed). For R runs, each
% dimension of the cell is split into R equal strata, one point is drawn in every stratum, and the
% strata are randomly paired across the two dimensions. Point k of a cell is used for run k.
ori = zeros(nCells, R);
con = zeros(nCells, R);
for c = 1:nCells
       
    
    u1 = (randperm(R)' - rand(R, 1)) / R;   % R values in (0,1), one per stratum, random order
    u2 = (randperm(R)' - rand(R, 1)) / R;

    oLo = oriEdges(oriIdx(c)); oHi = oriEdges(oriIdx(c) + 1);
    cLo = conEdges(conIdx(c)); cHi = conEdges(conIdx(c) + 1);

    ori(c, :) = (oLo + u1 * (oHi - oLo))';
    con(c, :) = (cLo + u2 * (cHi - cLo))';
end

% Back to contrast units, and optionally round orientations to whole degrees
if opts.Spacing == "log"; con = exp(con); end
if opts.RoundOrientation; ori = mod(round(ori), 180); end
% Reduce the orientation-contrast correlation both within every cell (across runs) and within every
% run (across cells): swap the contrast values of two runs in one cell, keep the swap if it helps.
% The set of values per cell is unchanged, so the Latin hypercube strata stay filled.
if R > 1
    cost = @(o, c) sum(rowCorr(o, c).^2) + sum(rowCorr(o.', c.').^2);
    current = cost(ori, con);
    for it = 1:20000
        c = randi(nCells);
        k = randperm(R, 2);
        con(c, k) = con(c, fliplr(k));
        new = cost(ori, con);
        if new < current
            current = new;
        else
            con(c, k) = con(c, fliplr(k));   % undo the swap
        end
    end
end
% Assemble one row per trial (cells vary fastest within a run)
runN = repelem((1:R)', nCells, 1);   % explicit (nCells, 1): with a single run repelem would otherwise return a row
cellN = repmat((1:nCells)', R, 1);
trialN = zeros(R * nCells, 1);
for r = 1:R
    rows = (r - 1) * nCells + (1:nCells);
    trialN(rows) = randperm(nCells)';   % shuffled trial order within the run
end

stim = table(runN, trialN, ori(:), con(:), oriIdx(cellN), conIdx(cellN), cellN, ...
    VariableNames = ["runN", "trialN", "stimOrientation", "stimContrast", "oriBin", "conBin", "cell"]);
stim = sortrows(stim, ["runN", "trialN"]);
end

function r = rowCorr(a, b)
% Pearson correlation of every row of a with the same row of b
a = a - mean(a, 2);
b = b - mean(b, 2);
r = sum(a .* b, 2) ./ sqrt(sum(a.^2, 2) .* sum(b.^2, 2));
end