% TODO fix bug when every trial in a run timesout (because there is no valid data, only inf)
% Check how it works when only one is considered infinite; does this affect the mean? Maybe it's auto excluded.

function fig = generateFeedback(fileHandler, nTrials, screenNumber, pixTextSize)
% First we load data for all runs in the session (INCLUDING current run because data is already saved)
paths = fileHandler.allPathsInSession(); nRuns = numel(paths);
if nRuns == 0; error('No runs found in session. Please check the file handler and ensure data is saved correctly.'); end

% Load all previous runs and store relevant info in arrays
rewardThresholds = NaN(1, nRuns);  % preallocate for reward thresholds
behavErrors = NaN(nTrials, nRuns);  % preallocate for behavioral errors
for i = 1:nRuns
    tmpRun = load(paths(i), 'g', 'tInfo');
    if nTrials ~= tmpRun.g.nTrials; error('Number of trials in each run is not the same. Please check the data files.'); end
    rewardThresholds(i) = tmpRun.tInfo.rewardThreshold(1);
    behavErrors(:, i) = tmpRun.tInfo.behavioralError;
end

% We only want to load data with the same reward threshold as the current run, so remove all other rows
behavErrors = behavErrors(:, rewardThresholds == rewardThresholds(end));

% behavErrors = behavErrors(:, end); % TEMPORARY
rewardThreshold = rewardThresholds(end);  % get the reward threshold for the current run
nRuns = size(behavErrors, 2);  % update number of runs after filtering

% Set bin edges for histogram
binWidth = 5;
binEdges = -27.5:binWidth:27.5;

% LOAD FIGURE
% Initialise the figure (displaying fullscreen on experimental screen)
screens = get(0, 'MonitorPositions');
fig = figure('Position', screens(screenNumber, :));
set(fig,'Visible','off')

% Generate subplots for current run and all runs (only 1 if first run with this RT)
% We split the function calls and draw hist first so we can get the yLim to pass through to the main function
t = tiledlayout(1, 4, 'TileSpacing', 'compact', 'Padding', 'loose');
if nRuns == 1
    ax = nexttile(t, 2, [1, 2]);
    maxY = genHist(ax, behavErrors(:, end));
    genSubplot(ax, maxY, behavErrors(:, end), 'Current run');
else
    ax = [nexttile(t, 1, [1, 2]), nexttile(t, 3, [1, 2])];
    maxY = genHist(ax(1), behavErrors(:, end));
    maxY = max(maxY, genHist(ax(2), behavErrors(:)));

    genSubplot(ax(1), maxY, behavErrors(:, end), 'Current run');
    genSubplot(ax(2), maxY, behavErrors(:), sprintf('All %d runs', nRuns));
end

% Show the figure
fig.Visible = 'on';

% Initial function to generate the histogram subplots and return the y axis value
function maxYValue = genHist(ax, behavError)
    axes(ax);

    % Initialise histogram and return maxY value
    h = histogram( ...
        behavError, binEdges, ...
        'Normalization', 'probability', ...
        'FaceColor', [0.4 0.6 1.0], ...
        'FaceAlpha', 0.85, ...    
        'EdgeColor', [0.0 0.0 0.0], ...
        'EdgeAlpha', 0.2 ...
    );
    maxYValue = max(max(h.Values), 0.1) * 1.1;
end

% Subfunction to generate the histogram subplot
function genSubplot(ax, yMax, behavError, runTxt)
    axes(ax);

    % Format axis
    grid on;
    ylim([0, yMax]);  % set y axis limits
    xlabel('Deviation (deg.)', 'FontSize', 14, 'FontWeight', 'b');
    ylabel('Probability', 'FontSize', 14, 'FontWeight', 'b');
    set(gca, 'XTick', binEdges, 'Box', 'off', 'Layer', 'top');
    xlim([min(binEdges), max(binEdges)]);  % set x axis limits
    msg = sprintf('%s\nMeanAbsErr = %.2f, SD = %.2f', runTxt, mean(abs(behavError)), std(behavError));
    title(msg, 'FontSize', pixTextSize);

    % Draw reward threshold rectangle
    hRect = rectangle( ...
        'Position', [-rewardThreshold, 0, rewardThreshold*2, yMax], ...
        'FaceColor', [0.7, 0.95, 0.7], ...
        'EdgeColor', 'none', ... % No border
        'FaceAlpha', 1, ...    % Make it semi-transparent
        'HandleVisibility', 'off'); % Don't add to legend

    % Send the rectangle to the bottom layer (behind histogram, lines, etc.)
    uistack(hRect, 'bottom');
end

end



% Plot the normal distribution
% mu = mean(behavError); sigma = std(behavError);
% x_curve = linspace(min(binEdges), max(binEdges), 200);
% y_curve_scaled = normpdf(x_curve, mu, sigma) * binWidth;  % calculate PDF values and scale by bin width
% plot(x_curve, y_curve_scaled, 'r-', 'LineWidth', 1.5, 'DisplayName', 'Fitted Normal');