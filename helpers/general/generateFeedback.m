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

% FAKE SAMPLE DATA TO SEE - CHANGE BACK
% mu = mean(behavErrors(:)); sigma = std(behavErrors(:));
% behavErrors = normrnd(mu, sigma/2, 15, 2);

rewardThreshold = rewardThresholds(end);  % get the reward threshold for the current run
nRuns = size(behavErrors, 2);  % update number of runs after filtering

% Set bin edges for histogram
binWidth = 5; binMax = 30;
binEdges = -binMax : binWidth: binMax;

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
    maxY = drawData(ax, behavErrors(:, end));
    genSubplot(ax, maxY, behavErrors(:, end), 'Current run');
else
    ax = [nexttile(t, 1, [1, 2]), nexttile(t, 3, [1, 2])];
    maxY = drawData(ax(1), behavErrors(:, end));
    maxY = max(maxY, drawData(ax(2), behavErrors(:, :)));

    genSubplot(ax(1), maxY, behavErrors(:, end), 'Current run');
    genSubplot(ax(2), maxY, behavErrors(:, :), sprintf('All %d runs', nRuns));
end

% Show the figure
fig.Visible = 'on';

% Initial function to generate the histogram subplots and return the y axis value
function maxYValue = drawData(ax, behavError)
    axes(ax);
    flatError = behavError(:);
    hold on;

    % Version where we fit normal distribution instead
    % We IGNORE outlier values outside of the min and max when drawing the normal distribution
    legalValues = flatError(abs(flatError) <= binMax);
    mu = mean(legalValues); sigma = std(legalValues);
    xCurve = linspace(min(binEdges), max(binEdges), 200);
    yCurveScaled = normpdf(xCurve, mu, sigma) * binWidth;  % calculate PDF values and scale by bin width
    maxYValue = max(yCurveScaled) * 1.1;  % get the max y value for the histogram
    plot( ...
        xCurve, yCurveScaled, ...
        'Color', [0.4 0.6 1.0], ...
        'LineStyle', '-', ...
        'LineWidth', 1.5, ...
        'DisplayName', 'Fitted Normal', ...
        'HandleVisibility', 'off' ...
    );
    
    % Plot each data point on the curve of the normal distribution
    % Plot for each row of the inputted data, so we can have different opacities
    % Need to flip so more recent columns are first (have higher opacity)
    behavError = fliplr(behavError);
    for column = 1:size(behavError, 2)
        yValues = normpdf(behavError(:, column), mu, sigma) * binWidth;
        scatter( ...
            behavError(:, column), yValues, ...
            100, 'filled', ...
            'MarkerFaceColor', [0.1 0.2 0.4], ...
            'MarkerFaceAlpha', inverseLike(column), ...
            'HandleVisibility', 'off' ...
            );
    end
    return
end

% Subfunction to generate the histogram subplot
function genSubplot(ax, yMax, behavError, runTxt)
    axes(ax);

    % Work out how many trials were correct
    nCorrect = sum(abs(behavError(:)) <= rewardThreshold); n = numel(behavError);

    % Format axis
    grid on;
    ylim([0, yMax]);  % set y axis limits
    xlabel('Deviation (deg.)', 'FontSize', 14, 'FontWeight', 'b');
    ylabel('Probability', 'FontSize', 14, 'FontWeight', 'b');
    set(gca, 'XTick', binEdges, 'Box', 'off', 'Layer', 'top');
    xlim([min(binEdges), max(binEdges)]);  % set x axis limits
    
    % Title text
    titleMsg = sprintf('%s', runTxt);
    title(titleMsg, 'FontSize', pixTextSize);
    subtitleMsg = {sprintf('%.2f° mean error', mean(abs(behavError(:)))), ...
                   sprintf('%d/%d trials rewarded', nCorrect, n)};
    subtitle(subtitleMsg, 'FontSize', pixTextSize*0.9);

    % Draw reward threshold rectangle
    hRect = rectangle( ...
        'Position', [-rewardThreshold, 0, rewardThreshold*2, yMax], ...
        'FaceColor', [0.7, 0.95, 0.7], ...
        'EdgeColor', 'none', ... % No border
        'FaceAlpha', 0.4 ...    % Make it semi-transparent
    );

    % Send the rectangle to the bottom layer (behind histogram, lines, etc.)
    uistack(hRect, 'bottom');
end

end

function y = inverseLike(x)
    y = 1/x;
end


% Initialise histogram and return maxY value
% h = histogram( ...
%     behavError, binEdges, ...
%     'Normalization', 'probability', ...
%     'FaceColor', [0.4 0.6 1.0], ...
%     'FaceAlpha', 0.85, ...    
%     'EdgeColor', [0.0 0.0 0.0], ...
%     'EdgeAlpha', 0.2 ...
% );
% maxYValue = max(max(h.Values), 0.1) * 1.1;