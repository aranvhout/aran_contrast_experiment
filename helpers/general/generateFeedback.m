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
t = tiledlayout(1, 2, 'TileSpacing', 'compact', 'Padding', 'loose');
maxY = zeros(1, 2);  % preallocate maxY for joint axes
[ax1, maxY(1)] = genHistSubplot(t, behavErrors(end-nTr+1:end), 'Current run');
[ax2, maxY(2)] = genHistSubplot(t, behavErrors, 'All runs');

% Apply the same Y limits to both axes
ylimUpper = max(max(maxY) * 1.1, 0.1);
ylim(ax1, [0, ylimUpper]); ylim(ax2, [0, ylimUpper]);
% linkaxes([ax1, ax2], 'y');  % don't need this cause no panning, but useful to know

% Show the figure
figure(fig);

% Subfunction to generate the histogram subplot
function [ax, maxYValue] = genHistSubplot(t, behavError, runTxt)
    ax = nexttile(t); % Activate the next tile in the layout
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
    maxYValue = max(max(h.Values), max(y_curve_scaled));
    
    % format axes
    hold off;
    grid on;
    set(gca, 'XTick', binEdges, 'Box', 'off', 'Layer', 'top');
    xlim([min(binEdges), max(binEdges)]);  % set xlim but not ylim
    xlabel('Deviation (deg.)', 'FontSize', 14, 'FontWeight', 'b');
    ylabel('Probability', 'FontSize', 14, 'FontWeight', 'b'); % Change Y-axis label

    % title
    msg = sprintf('%s (n=%d)\nMeanAbsErr = %.2f, SD = %.2f', runTxt, length(behavError), mean(abs(behavError)), std(behavError));
    title(msg, 'FontSize', pixTextSize);
end

end
