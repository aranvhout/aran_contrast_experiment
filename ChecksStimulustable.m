%% TESTSTIMULUSTABLE  Checks and plots for genStimulusTable
% Put this next to genStimulusTable.m and run it. It errors if a check fails.

%% Settings (change these to test other designs)
nRuns = 17;
nTrials = 16;                 % trials per run
nOri =4;                     % orientation bins (contrast bins = nTrials / nOri)
cRange = [0.05 1];
nCon = nTrials / nOri;

spacing = "log";
stim = genStimulusTable(nRuns, nTrials, nOri, Seed=8, ContrastRange=cRange, Spacing=spacing)

% Edges for n equal-width bins between lims(1) and lims(2), in linear or log units
scale = @(x) x;  unscale = @(x) x;
if spacing == "log"; scale = @log; unscale = @exp; end
edgesFor = @(lims, n) unscale(linspace(scale(lims(1)), scale(lims(2)), n + 1));

oriEdges = linspace(0, 180, nOri + 1);
conEdges = edgesFor(cRange, nCon);

%% 1. Structure checks
assert(height(stim) == nRuns * nTrials, 'wrong number of rows');

% Every run has exactly one trial from every cell
counts = accumarray([stim.runN stim.cell], 1);
assert(isequal(counts, ones(nRuns, nTrials)), 'not exactly one trial per cell per run');

% Every value lies inside the bin of its cell
oLo = oriEdges(stim.oriBin);     oLo = oLo(:);
oHi = oriEdges(stim.oriBin + 1); oHi = oHi(:);
cLo = conEdges(stim.conBin);     cLo = cLo(:);
cHi = conEdges(stim.conBin + 1); cHi = cHi(:);
assert(all(stim.stimOrientation >= oLo & stim.stimOrientation < oHi), 'orientation outside its cell');
assert(all(stim.stimContrast >= cLo & stim.stimContrast < cHi), 'contrast outside its cell');

% trialN is a permutation 1..nTrials within every run
for r = 1:nRuns
    assert(isequal(sort(stim.trialN(stim.runN == r)), (1:nTrials)'), 'trialN is not a permutation');
end


%% 2. Latin hypercube check: in every cell, each of the nRuns slices of both dimensions holds exactly one point
for c = 1:nTrials
    x = stim(stim.cell == c, :);
    oB = oriEdges(x.oriBin(1) + [0 1]);
    cB = conEdges(x.conBin(1) + [0 1]);
    assert(all(histcounts(x.stimOrientation, linspace(oB(1), oB(2), nRuns + 1)) == 1), 'orientation strata not filled in cell %d', c);
    assert(all(histcounts(x.stimContrast, edgesFor(cB, nRuns)) == 1), 'contrast strata not filled in cell %d', c);
end


%% 3. Reproducibility: same seed gives the same table
stim2 = genStimulusTable(nRuns, nTrials, nOri, Seed=8, ContrastRange=cRange, Spacing=spacing);
assert(isequal(stim, stim2), 'same seed gave different tables');
stim3 = genStimulusTable(nRuns, nTrials, nOri, Seed=3, ContrastRange=cRange, Spacing=spacing);
assert(~isequal(stim.stimOrientation, stim3.stimOrientation), 'different seeds gave the same table');


%% 4. Summary numbers
G = groupsummary(stim, 'runN', {'mean', 'std'}, {'stimOrientation', 'stimContrast'});
disp(G);

rho = zeros(nRuns, 1);
for r = 1:nRuns
    m = stim.runN == r;
    cc = corrcoef(stim.stimOrientation(m), stim.stimContrast(m));
    rho(r) = cc(1, 2);
end
cc = corrcoef(stim.stimOrientation, stim.stimContrast);
fprintf('Correlation orientation vs contrast: overall %.3f, per run range [%.2f %.2f]\n', cc(1, 2), min(rho), max(rho));

meanPos = groupsummary(stim, 'cell', 'mean', 'trialN');
fprintf('Mean trial position per cell: range [%.1f %.1f] (expected about %.1f)\n', ...
    min(meanPos.mean_trialN), max(meanPos.mean_trialN), (nTrials + 1) / 2);


%% 5. Plots
figure('Name', 'genStimulusTable checks', 'Position', [100 100 1400 800]);
tl = tiledlayout(2, 3, 'TileSpacing', 'compact');

% (a) All trials in orientation x contrast space, coloured by run, with the cell grid
nexttile; hold on;
scatter(stim.stimOrientation, stim.stimContrast, 18, stim.runN, 'filled');
xline(oriEdges, ':'); yline(conEdges, ':');
xlabel('orientation (deg)'); ylabel('contrast'); title('All trials (colour = run)');
colorbar; xlim([0 180]); ylim(cRange);
if spacing == "log"; set(gca, 'YScale', 'log'); end
% (b) Marginal: orientation (flat if balanced)
nexttile;
histogram(stim.stimOrientation, 'BinEdges', linspace(0, 180, nTrials + 1));
xlabel('orientation (deg)'); ylabel('trials'); title('Marginal: orientation');

% (c) Marginal: contrast (flat if balanced)
nexttile;
histogram(stim.stimContrast, 'BinEdges', linspace(cRange(1), cRange(2), nTrials + 1));
xlabel('contrast'); ylabel('trials'); title('Marginal: contrast');

% (d) One cell zoomed in, with the Latin hypercube slices: one point per row and per column
nexttile; hold on;
x = stim(stim.cell == 1, :);
oB = oriEdges(x.oriBin(1) + [0 1]);
cB = conEdges(x.conBin(1) + [0 1]);

scatter(x.stimOrientation, x.stimContrast, 30, x.runN, 'filled');
xline(linspace(oB(1), oB(2), nRuns + 1), ':'); yline(edgesFor(cB, nRuns), ':');
xlabel('orientation (deg)'); ylabel('contrast'); title('Cell 1, one point per slice');
xlim(oB); ylim(cB);
if spacing == "log"; set(gca, 'YScale', 'log'); end

% (e) Per-run mean and SD: runs should look alike
nexttile; hold on;
yyaxis left;  plot(G.runN, G.mean_stimOrientation, 'o-'); plot(G.runN, G.std_stimOrientation, 's--'); ylabel('orientation (deg)');
yyaxis right; plot(G.runN, G.mean_stimContrast, 'o-'); plot(G.runN, G.std_stimContrast, 's--'); ylabel('contrast');
xlabel('run'); title('Per-run mean (o) and SD (s)');

% (f) Per-run correlation between orientation and contrast (should be near 0)
nexttile;
bar(rho); yline(0);
xlabel('run'); ylabel('correlation'); title('Orientation vs contrast, per run');

title(tl, sprintf('%d runs x %d trials (%d x %d cells)', nRuns, nTrials, nOri, nCon));

disp('All checks passed.');