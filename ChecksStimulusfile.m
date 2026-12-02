%% CHECKSTIMULIFILE  Checks and plots for a participant's saved stimuli.csv
% Reads the stimulus table that participants.create saved, checks its structure and balance
% (per session and run type, since each of those is generated as its own balanced set), compares it
% with the run table, and plots one session / run type. It errors if a check fails.
% Run it from the project root. There is no seed check: the file is the record of the stimuli.

%% Settings
subID = 'sub75';
plotSes = "beh01";            % session to plot
plotType = "match";           % run type to plot ("match" or "practice")

addpath(genpath('helpers'));
cfg = config();               % design settings (no session, so no office-laptop overrides)
cRange = cfg.s.stimContrastRange;
spacing = string(cfg.s.stimContrastSpacing);
% If the participant was created with other settings, override cRange and spacing here.

nonMatchTypes = ["functionalLocaliser", "retinotopyPolar+", "retinotopyPolar-", "retinotopyEccentric+", "retinotopyEccentric-"];


%% Load
S = participants.readStim(subID);
T = participants.read(subID);          % run table, to check that every run has stimuli
if ~ismember("runType", string(S.Properties.VariableNames))
    warning('stimuli.csv has no runType column (older version): treating all runs as "match".');
    S.runType = repmat("match", height(S), 1);
end
S.sesID = string(S.sesID);
S.runType = string(S.runType);

% Design stored in the file
nOri = max(S.oriBin);
nCon = max(S.conBin);
nTrials = nOri * nCon;
fprintf('File design: %d orientation bins x %d contrast bins = %d trials per run, %d rows in total.\n', nOri, nCon, nTrials, height(S));
if nTrials ~= cfg.g.nTrialsInRunMatch
    warning('The file has %d trials per run but config has nTrialsInRunMatch = %d.', nTrials, cfg.g.nTrialsInRunMatch);
end

% Edges for n equal-width bins between lims(1) and lims(2), in linear or log units
scale = @(x) x;  unscale = @(x) x;
if spacing == "log"; scale = @log; unscale = @exp; end
edgesFor = @(lims, n) unscale(linspace(scale(lims(1)), scale(lims(2)), n + 1));

oriEdges = linspace(0, 180, nOri + 1);
conEdges = edgesFor(cRange, nCon);


%% 1. Does the file match the run table?
needs = T(~ismember(T.runType, nonMatchTypes), :);      % runs that go through runMatch
for i = 1:height(needs)
    n = sum(S.sesID == needs.sesID(i) & S.runN == needs.runN(i));
    assert(n == nTrials, 'Run %d of %s (%s) has %d stimulus rows, expected %d.', needs.runN(i), needs.sesID(i), needs.runType(i), n, nTrials);
end
fprintf('All %d runs of the run table that need stimuli have %d trials in the file.\n', height(needs), nTrials);

fileKey = S.sesID + "_" + S.runN;
needKey = needs.sesID + "_" + needs.runN;
assert(all(ismember(fileKey, needKey)), 'stimuli.csv has rows for runs that are not in the run table.');


%% 2. Structure and balance, per session and run type
groups = unique(S(:, ["sesID", "runType"]));
summary = table();
for gi = 1:height(groups)
    G = S(S.sesID == groups.sesID(gi) & S.runType == groups.runType(gi), :);
    [runs, ~, ri] = unique(G.runN);
    G.runIdx = ri;
    R = numel(runs);
    tag = sprintf('%s / %s', groups.sesID(gi), groups.runType(gi));

    assert(height(G) == R * nTrials, '%s: wrong number of rows', tag);

    % Every run has exactly one trial from every cell, and the cell labels are consistent
    counts = accumarray([G.runIdx G.cell], 1, [R nTrials]);
    assert(all(counts(:) == 1), '%s: not exactly one trial per cell per run', tag);
    assert(all(G.cell == (G.conBin - 1) * nOri + G.oriBin), '%s: cell index does not match the bins', tag);

    % Every value lies inside the bin of its cell
    oLo = oriEdges(G.oriBin);     oHi = oriEdges(G.oriBin + 1);
    cLo = conEdges(G.conBin);     cHi = conEdges(G.conBin + 1);
    assert(all(G.stimOrientation >= oLo(:) & G.stimOrientation < oHi(:)), '%s: orientation outside its cell', tag);
    assert(all(G.stimContrast >= cLo(:) & G.stimContrast < cHi(:)), '%s: contrast outside its cell (check cRange and spacing)', tag);

    % trialN is a permutation 1..nTrials within every run
    for r = 1:R
        assert(isequal(sort(G.trialN(G.runIdx == r)), (1:nTrials)'), '%s: trialN is not a permutation in run %d', tag, runs(r));
    end

    % Latin hypercube check: in every cell, each of the R slices of both dimensions holds exactly one point
    for c = 1:nTrials
        x = G(G.cell == c, :);
        oB = oriEdges(x.oriBin(1) + [0 1]);
        cB = conEdges(x.conBin(1) + [0 1]);
        assert(all(histcounts(x.stimOrientation, linspace(oB(1), oB(2), R + 1)) == 1), '%s: orientation strata not filled in cell %d', tag, c);
        assert(all(histcounts(x.stimContrast, edgesFor(cB, R)) == 1), '%s: contrast strata not filled in cell %d', tag, c);
    end

    % Summary numbers for this group
    cc = corrcoef(G.stimOrientation, G.stimContrast);
    mo = groupsummary(G, 'runIdx', 'mean', 'stimOrientation');
    mc = groupsummary(G, 'runIdx', 'mean', 'stimContrast');
    summary = [summary; table(groups.sesID(gi), groups.runType(gi), R, cc(1, 2), std(mo.mean_stimOrientation), std(mc.mean_stimContrast), ...
        VariableNames=["sesID", "runType", "nRuns", "corrOriCon", "sdRunMeanOri", "sdRunMeanCon"])]; %#ok<AGROW>
end
fprintf('\nSummary per session and run type (corrOriCon should be near 0; the run-mean SDs show how alike the runs are):\n');
disp(summary);
disp('All checks passed.');


%% 3. Plots for one session / run type
G = S(S.sesID == plotSes & S.runType == plotType, :);
assert(~isempty(G), 'No rows for %s / %s in the file.', plotSes, plotType);
[runs, ~, ri] = unique(G.runN);
G.runIdx = ri;
R = numel(runs);

figure('Name', sprintf('stimuli.csv: %s / %s', plotSes, plotType), 'Position', [100 100 1400 800]);
tl = tiledlayout(2, 3, 'TileSpacing', 'compact');

% (a) All trials in orientation x contrast space, coloured by run, with the cell grid
nexttile; hold on;
scatter(G.stimOrientation, G.stimContrast, 18, G.runIdx, 'filled');
xline(oriEdges, ':'); yline(conEdges, ':');
xlabel('orientation (deg)'); ylabel('contrast'); title('All trials (colour = run)');
colorbar; xlim([0 180]); ylim(cRange);
if spacing == "log"; set(gca, 'YScale', 'log'); end


% (b) Marginal: orientation (flat if balanced)
nexttile;
histogram(stim.stimOrientation, 'BinEdges', linspace(0, 180, nTrials + 1));
xlabel('orientation (deg)'); ylabel('trials'); title('Marginal: orientation');

% (c) Marginal: contrast, in design bins (nOri trials per bin)
% (c) Marginal: contrast (flat if balanced)
nexttile;
histogram(stim.stimContrast, 'BinEdges', linspace(cRange(1), cRange(2), nTrials + 1));
xlabel('contrast'); ylabel('trials'); title('Marginal: contrast');

% (d) One cell zoomed in, with the Latin hypercube slices: one point per row and per column
nexttile; hold on;
x = G(G.cell == 1, :);
oB = oriEdges(x.oriBin(1) + [0 1]);
cB = conEdges(x.conBin(1) + [0 1]);
scatter(x.stimOrientation, x.stimContrast, 30, x.runIdx, 'filled');
xline(linspace(oB(1), oB(2), R + 1), ':'); yline(edgesFor(cB, R), ':');
xlabel('orientation (deg)'); ylabel('contrast'); title('Cell 1, one point per slice');
xlim(oB); ylim(cB);
if spacing == "log"; set(gca, 'YScale', 'log'); end

% (e) Per-run mean and SD: runs should look alike
Gs = groupsummary(G, 'runIdx', {'mean', 'std'}, {'stimOrientation', 'stimContrast'});
nexttile; hold on;
yyaxis left;  plot(Gs.runIdx, Gs.mean_stimOrientation, 'o-'); plot(Gs.runIdx, Gs.std_stimOrientation, 's--'); ylabel('orientation (deg)');
yyaxis right; plot(Gs.runIdx, Gs.mean_stimContrast, 'o-'); plot(Gs.runIdx, Gs.std_stimContrast, 's--'); ylabel('contrast');
xlabel('run (index within this set)'); title('Per-run mean (o) and SD (s)');

% (f) Per-run correlation between orientation and contrast (should be near 0)
rho = zeros(R, 1);
for r = 1:R
    m = G.runIdx == r;
    cc = corrcoef(G.stimOrientation(m), G.stimContrast(m));
    rho(r) = cc(1, 2);
end
nexttile;
bar(rho); yline(0);
xlabel('run (index within this set)'); ylabel('correlation'); title('Orientation vs contrast, per run');

title(tl, sprintf('%s / %s: %d runs x %d trials (%d x %d cells)', plotSes, plotType, R, nTrials, nOri, nCon));

