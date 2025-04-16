function fig = generateFeedback(tInfo, fileHandler, d, g)
% TODO fix bug when every trial in a run timesout (because there is no valid data, only inf)
% Check how it works when only one is considered info; does this affect the mean? Maybe it's auto excluded.

% Initialise the figure (displaying fullscreen on experimental screen)
screens = get(0, 'MonitorPositions');
fig = figure('Position', screens(d.screenNumber, :));
set(fig,'Visible','off')

genHistSubplot(subplot(1, 2, 1), tInfo.behavioralError, 'Current run');

% Generate all behavioural errors for all runs
paths = fileHandler.allPathsInSession();
nRuns = numel(paths) + 1;  % +1 for current run
behavErrors = NaN(1, g.nTrials*nRuns);
for i = 1 : nRuns - 1
    behavErrors((i-1)*g.nTrials + 1: i*g.nTrials) = load(paths(i), 'tInfo').tInfo.behavioralError;
end
behavErrors(end - g.nTrials + 1 : end) = tInfo.behavioralError;  % append current trial

genHistSubplot(subplot(1, 2, 2), behavErrors, 'All runs');


% Subfunction to generate the histogram subplot
function fig = genHistSubplot(ax, behavError, runTxt)
    binCenters = -22.5:9:22.5;
    binEdges = -27:9:27;

    % Initialise the histogram
    fig = hist(behavError, binCenters);
    axes(ax);  % activate passed axes
    bar(binCenters, fig);
    set(gca, 'XTick', binEdges, 'Box', 'Off');
    axis([min(binEdges) max(binEdges) 0 max(fig)+2]);
    xlabel('Deviation (deg.)', 'FontSize', 14, 'FontWeight', 'b');
    ylabel('Count', 'FontSize', 14, 'FontWeight', 'b');
    
    msg = sprintf('%s, MeanAbsErr = %.2f, SD = %.3g', runTxt, mean(abs(behavError)), std(behavError));
    title(msg, 'FontSize', d.pixTextSize, 'FontWeight', 'b');
end
end
