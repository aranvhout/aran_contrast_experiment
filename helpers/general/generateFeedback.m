function fig = generateFeedback(fileHandler, screenNumber, pixTextSize)
% TODO fix bug when every trial in a run timesout (because there is no valid data, only inf)
% Check how it works when only one is considered info; does this affect the mean? Maybe it's auto excluded.

% First we load data for all runs in the session
% Because we have already saved the data, this includes the current run
paths = fileHandler.allPathsInSession(); nRuns = numel(paths);
if nRuns == 0; error('No runs found in session. Please check the file handler and ensure data is saved correctly.'); end

% Initial loop to check that all runs have the same number of trials, and get access to that value
nTr = NaN(1, nRuns);
for i = 1:nRuns; nTr(i) = load(paths(i), 'g').g.nTrials; end
if any(diff(nTr) ~= 0); error('Number of trials in each run is not the same. Please check the data files.'); end
nTr = nTr(1);

% Main loop through prev files to get the behavErrors information
behavErrors = NaN(1, nTr*nRuns);
for i = 1:nRuns; behavErrors((i-1)*nTr + 1 : i*nTr) = load(paths(i), 'tInfo').tInfo.behavioralError; end

% Initialise the figure (displaying fullscreen on experimental screen)
screens = get(0, 'MonitorPositions');
fig = figure('Position', screens(screenNumber, :));
set(fig,'Visible','off')

% Generate subplots for current run and all runs
genHistSubplot(subplot(1, 2, 1), behavErrors(end-nTr+1:end), 'Current run');
genHistSubplot(subplot(1, 2, 2), behavErrors, 'All runs');

% Show the figure
figure(fig);

% Subfunction to generate the histogram subplot
function genHistSubplot(ax, behavError, runTxt)
    binEdges = -27:9:27;

    % initialise histogram
    axes(ax)  % activate passed axes
    h = histogram(behavError, binEdges, 'FaceColor', 'b', 'EdgeColor', 'k');
    
    % format axes
    set(gca, 'XTick', binEdges, 'Box', 'off');
    axis([min(binEdges) max(binEdges) 0 max(h.Values)+2]);
    xlabel('Deviation (deg.)', 'FontSize', 14, 'FontWeight', 'b');
    ylabel('Count', 'FontSize', 14, 'FontWeight', 'b');

    % title
    msg = sprintf('%s, MeanAbsErr = %.2f, SD = %.3g', runTxt, mean(abs(behavError)), std(behavError));
    title(msg, 'FontSize', pixTextSize, 'FontWeight', 'b');
end

end
