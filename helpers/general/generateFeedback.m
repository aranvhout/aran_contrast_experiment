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
nRuns = size(behavErrors, 2);  % update number of runs after filtering

% LOAD FIGURE
% Initialise the figure (displaying fullscreen on experimental screen)
screens = get(0, 'MonitorPositions');
fig = figure('Position', screens(screenNumber, :));
set(fig,'Visible','off')

% Generate subplots for current run and all runs (only 1 if first run with this RT)
t = tiledlayout(1, 4, 'TileSpacing', 'compact', 'Padding', 'loose');
if nRuns > 1
    ax1 = nexttile(t, 1, [1, 2]); ax2 = nexttile(t, 3, [1, 2]);
    yLims = [genHistSubplot(ax1, behavErrors(:, end), 'Current run'), ...
            genHistSubplot(ax2, behavErrors(:), sprintf('All %d runs', nRuns))];
            
    % Apply the same Y limits to both axes
    ylim(ax1, [0, max(yLims)]); ylim(ax2, [0, max(yLims)]);
else
    ax = nexttile(t, 2, [1, 2]); % Target tile 2, span 1 row, 2 columns
    genHistSubplot(ax, behavErrors(:, end), 'Current run');
end


% Show the figure
figure(fig);

% Subfunction to generate the histogram subplot
function maxYValue = genHistSubplot(ax, behavError, runTxt)
    axes(ax);  % reactivate passed axis
    binWidth = 5; binEdges = -30:binWidth:30;
    mu = mean(behavError); sigma = std(behavError);
    hold on;
    
    % initialise histogram
    h = histogram( ...
        behavError, binEdges, ...
        'Normalization', 'probability', ...
        'FaceColor', [0.3 0.5 1.0], ...
        'FaceAlpha', 0.3, ...    
        'EdgeColor', [0.0 0.0 0.0], ...
        'EdgeAlpha', 0.2 ...
    );

    % Plot the normal distribution
    x_curve = linspace(min(binEdges), max(binEdges), 200);
    y_curve_scaled = normpdf(x_curve, mu, sigma) * binWidth;  % calculate PDF values and scale by bin width
    % plot(x_curve, y_curve_scaled, 'r-', 'LineWidth', 1.5, 'DisplayName', 'Fitted Normal');

    % Update overall max Y value if curve peak is higher
    maxYValue = max([max(h.Values), max(y_curve_scaled), 0.1]) * 1.1;
    
    % format axes
    hold off;
    grid on;
    set(gca, 'XTick', binEdges, 'Box', 'off', 'Layer', 'top');
    xlim([min(binEdges), max(binEdges)]);  % set xlim but not ylim
    ylim([0, maxYValue]);  % set default ylim (can be changed externally)
    xlabel('Deviation (deg.)', 'FontSize', 14, 'FontWeight', 'b');
    ylabel('Probability', 'FontSize', 14, 'FontWeight', 'b'); % Change Y-axis label

    % title
    msg = sprintf('%s\nMeanAbsErr = %.2f, SD = %.2f', runTxt, mean(abs(behavError)), std(behavError));
    title(msg, 'FontSize', pixTextSize);
end

end
