function feedback = generateFeedback(d, tInfo)

% Initialise the figure
h = figure('Position', d.windowRect);
set(h,'Visible','off')

% Calculate the behavioural error
% Change how this works - circular toolbox function instead of custom function? Circular dist?
% TODO FIX BUG WHEN HOLDING IT DOWN FOR EVERY TRIAL IN RUN -
% BECAUSE REPSONSE IS NOT FINISHED, CAN'T CALCULATE BEHAVIOURAL ERROR.
beherr = degangle([tInfo.stimOrientation, tInfo.respOrientation]);

hist_x_b = -22.5:9:22.5;
tick_x_b = -27:9:27;
beherrHist = hist(beherr, hist_x_b);

subplot(2,2,1);
bar(hist_x_b, beherrHist);
set(gca, 'XTick', tick_x_b, 'Box', 'Off');
axis([min(tick_x_b) max(tick_x_b) 0 max(beherrHist)+2]);
xlabel('Deviation (deg.)', 'FontSize', 14, 'FontWeight', 'b');
ylabel('Count', 'FontSize', 14, 'FontWeight', 'b');
% title(['Your score that round: ', num2str(Score)], 'FontSize', 18, 'FontWeight', 'b', 'Color', [0 0.5 0]);
if g.computerName == "blab2"
    title(['This run, MeanAbsErr = ' num2str(mean(abs(beherr)), '%.2f') ', SD = ' num2str(std(beherr), '%.3g'), ], 'FontSize', 14, 'FontWeight', 'b');
else
    title(['This run, MeanAbsErr = ' num2str(mean(abs(beherr)), '%.2f') ', SD = ' num2str(std(beherr), '%.3g'), ], 'FontSize', 20, 'FontWeight', 'b');
end

% Confidence
if g.reportConfidence
    conf = [tInfo.confResponseVal]';
    hist_x_c = 30:60:330;
    tick_x_c = 0:60:360;
    confHist = hist(conf,hist_x_c);
    
    conf_bin_edge = quantile(conf,2);
    [~,conf_bins] = histc(conf,[0 conf_bin_edge 360]);
    behvar_conf = [circ_std_deg(beherr(conf_bins==1)) ; circ_std_deg(beherr(conf_bins==2)) ; circ_std_deg(beherr(conf_bins==3))];
    means_conf = [mean(conf(conf_bins==1)) ; mean(conf(conf_bins==2)) ; mean(conf(conf_bins==3))];
    confcorr = corr([means_conf,behvar_conf],'type','Spearman');
    
    subplot(2,2,3);
    bar(hist_x_c,confHist);
    set(gca, 'XTick', tick_x_c, 'Box', 'Off');
    axis([min(tick_x_c) max(tick_x_c) 0 max(confHist)+2]);
    xlabel('Confidence level', 'FontSize', 14, 'FontWeight', 'b');
    ylabel('Count', 'FontSize', 14, 'FontWeight', 'b');
    % title(['Your score that round: ', num2str(Score)], 'FontSize', 18, 'FontWeight', 'b', 'Color', [0 0.5 0]);
    if g.computerName == "blab2"
        title(['This run - Confidence, rho = ' num2str(confcorr(1,2), '%.2f')], 'FontSize', 14, 'FontWeight', 'b');
    else
        title(['This run - Confidence, rho = ' num2str(confcorr(1,2), '%.2f')], 'FontSize', 20, 'FontWeight', 'b');
    end
end

%%%%% RUNNING AVERAGE OF PREVIOUS RUNS: %%%%%

%Load the BEs & Confs from previous runs, if they exist. Append the data
%from the current run, and remove any runs that exceed the N back that we
%want to go with our running average.

BEs = [];
Confs = [];
tmpfilename = ['tmp', datestr(now, 'ddmmyy'), p.subjectID];
% filesep doesn't exist?
% UNCOMMENT WHEN YOU KNOW WHAT IT DOES
% if exist(['tmp', filesep, tmpfilename, '.mat'], 'file')
%     load(['tmp', filesep, tmpfilename], 'BEs','Confs');
% end

BEs = [BEs, beherr];
if g.reportConfidence
    Confs = [Confs, conf];
else; Confs = [Confs, nan(size(beherr))];
end
% save(['tmp', filesep, tmpfilename], 'BEs','Confs');  % uncomment later

while size(BEs,2) > 3
    BEs(:,1) = []; %We'll assume here that the sizes of these variables are locked together
end
while size(Confs,2) > 3
    Confs(:,1) = []; %We'll assume here that the sizes of these variables are locked together
end
nruns_be = size(BEs, 2);
nruns_conf = size(Confs, 2);

% Behavioral errors
BEs = reshape(BEs, numel(BEs), 1);
beherrHist = hist(BEs, hist_x_b);

subplot(2,2,2);
bar(hist_x_b, beherrHist);
set(gca, 'XTick', tick_x_b, 'Box', 'Off');
axis([min(tick_x_b) max(tick_x_b) 0 max(beherrHist)+2]);
xlabel('Deviation (deg.)', 'FontSize', 14, 'FontWeight', 'b');
ylabel('Count', 'FontSize', 14, 'FontWeight', 'b');
if g.computerName == "blab2"
    title(['Last ', num2str(nruns_be), ' runs, MeanAbsErr = ' num2str(mean(abs(BEs)), '%.2f') ', SD = ', num2str(std(BEs), '%.3g')], 'FontSize', 14, 'FontWeight', 'b');
else
    title(['Last ', num2str(nruns_be), ' runs, MeanAbsErr = ' num2str(mean(abs(BEs)), '%.2f') ', SD = ', num2str(std(BEs), '%.3g')], 'FontSize', 20, 'FontWeight', 'b');
end

% Confidence
if g.reportConfidence
    Confs = reshape(Confs, numel(Confs), 1);
    confHist = hist(Confs, hist_x_c);
    
    conf_bin_edge = quantile(Confs,2);
    [~,conf_bins] = histc(Confs,[0 conf_bin_edge 360]);
    behvar_conf = [circ_std_deg(BEs(conf_bins==1)) ; circ_std_deg(BEs(conf_bins==2)) ; circ_std_deg(BEs(conf_bins==3))];
    means_conf = [mean(Confs(conf_bins==1)) ; mean(Confs(conf_bins==2)) ; mean(Confs(conf_bins==3))];
    confcorr = corr([means_conf , real(behvar_conf)],'type','Spearman');
    
    subplot(2,2,4);
    bar(hist_x_c, confHist);
    set(gca, 'XTick', tick_x_c, 'Box', 'Off');
    axis([min(tick_x_c) max(tick_x_c) 0 max(confHist)+2]);
    xlabel('Confidence', 'FontSize', 14, 'FontWeight', 'b');
    ylabel('Count', 'FontSize', 14, 'FontWeight', 'b');
    if g.computerName == "blab2"
        title(['Last ', num2str(nruns_conf), ' runs - Confidence, rho = ' num2str(confcorr(1,2), '%.2f')], 'FontSize', 14, 'FontWeight', 'b');
    else
        title(['Last ', num2str(nruns_conf), ' runs - Confidence, rho = ' num2str(confcorr(1,2), '%.2f')], 'FontSize', 20, 'FontWeight', 'b');
    end
end
end