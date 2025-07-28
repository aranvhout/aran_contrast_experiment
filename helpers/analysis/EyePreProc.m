function PreProcData = EyePreProc(D, p)

% Preprocesses eyetracking data as imported through EyeImport (i.e.
% expecting a particular data structure). If D is a string, it is assumed
% to be the path to a .mat file containing the data. If it isn't a string,
% it should be a struct variable.
%
% p should be a parameter struct. If not specified, hard-coded defaults
% will be used. Parameters that can be set include:
% -'outfile': Path and filename of the mat file that preprocessed data 
% should be written to. Default is to use the same location and name as the
% input, but with the suffix "_preproc".
% -'HPCutOff': Cut-off period for high-pass filter (in seconds - 0 means
% skip this filter). Default is 100 seconds. 
% -'LPCutOff': Cut-off period fot low-pass filter (in seconds - 0 means
% skip this filter). Default is 100 milliseconds
% -'MedianCorrect': Boolean variable that determines whether median
% correction is applied
% -'plot': Boolean variable that determines whether plots of before and
% after are shown or not.


%% Initialize

fprintf('\nPreprocessing data...');

if nargin < 2, p = struct; end
if nargin < 1, error('Must supply input data!'); end

infile = [];
if ischar(D)
    infile = D;
    if exist(infile, 'file')
        D = load(infile);
    else
        error(['File ', D, ' does not exist.']);
    end
elseif ~isstruct(D)
    error('Input "D" must be string or struct.');
end

%Check if any parameters are unset, and if so, set them to the right
%default:

defaults = { ...
    'outfile', []; ...    
    'HPCutOff', 100; ... %Anything faster than this window (in seconds) will pass through
    'LPCutOff', 0.1; ... %Anything slower than this window (in seconds) will pass through
    'MedianCorrect', 1; ...
    'plot', 0; ...
    'crop', 1; ...
    };
for f_idx = 1:length(defaults)
    if ~isfield(p, defaults{f_idx, 1}) || isempty(p.(defaults{f_idx, 1}))
        p.(defaults{f_idx, 1}) = defaults{f_idx, 2};            
    end        
end

if isempty(p.outfile) && isempty(infile) && nargout < 1
    error('No output path specified, and no input path to determine it from.');    
end
    
if p.plot 
    h = figure;
    set(h, 'Position', get(0, 'ScreenSize'));
end

%% Crop

if p.crop
    idx = find(arrayfun(@(X) ~isempty(strfind(X.str, 'STARTrun')), D.msg), 1, 'first');    
    start_time = D.msg(idx).time;
    idx = find(arrayfun(@(X) ~isempty(strfind(X.str, 'ENDrun')), D.msg), 1, 'first');
    if isempty(idx)
        end_time = inf;
    else
        end_time = D.msg(idx).time;
    end
    keepInd = D.time >= start_time & D.time <= end_time;
else
    keepInd = D.time > 0;
end

gaze = D.gaze(keepInd, :);
time = D.time(keepInd);
blinkInd = D.blinkInd(keepInd);
saccInd = D.saccInd(keepInd);
fixInd = D.fixInd(keepInd);

%% Blink Removal
% We want to actually remove gazedata from blink epochs here, cause it isn't 
% relevant and will only mess with our preprocessing. To clarify: data from
% timepoints when the eyes were actually closed will be missing anyway, but
% here we also remove samples from when the eyes were closing or opening.

gaze(blinkInd,:) = nan; 

%% High-pass filter

if p.HPCutOff > 0
    % We used to do this in a very slow, memory-heavy way based on matrix
    % operations. While these are usually fast in matlab, this is no longer
    % true when the matrices involved become very large, and esp. when a
    % lot of reshaping (esp. repmat's) is required.
    %
    % This new, lean method is optimized in a different way, such that it
    % performs the minimum number of computations. It exploits the fact
    % that moving averages are correlated over time. That is, the moving
    % average at time t is based on the same data as the moving
    % average at time t-1, except for 2 data points. This method simply 
    % updates the moving average by only computing that difference (and 
    % keeping track of the number of (non-NaN) entries in the window).
     
    nsamples = size(gaze, 1);    
    filtered_gaze = nan(nsamples,2);    
    windowsize = round(p.HPCutOff * D.SampleRate); %Size of window in samples    
    if ~mod(windowsize,2), windowsize = windowsize+1; end %Odd window is easier
    
%     deb_estwinsize = nan(nsamples,1);
%     deb_actwinsize = nan(nsamples,1);
        
    curr_winsize = windowsize/2+0.5;%First average is based on half a window 
    curr_winsize = sum(any(~isnan(gaze(1:curr_winsize, :)),2));    
    curr_sum = nansum(gaze(1:windowsize/2+0.5,:)); 
    filtered_gaze(1,:) = curr_sum/curr_winsize; 
    
%     deb_estwinsize(1) = curr_winsize;
%     deb_actwinsize = sum(~isnan( gaze(1:windowsize/2+0.5, 1)));

    for i = 2:nsamples        
        trailing_ind = i - (windowsize-1)/2; %Index of earliest sample to fall in the window        
        leading_ind = i + (windowsize-1)/2; %Index of the latest sample to fall in the window        
        if trailing_ind-1 > 0            
            if isnan(gaze(trailing_ind-1,1))
                %If the sample we're "leaving behind" was a NaN, this
                %effectively grows our windowsize by 1.
                curr_winsize = curr_winsize+1;                
            else
                curr_sum = curr_sum - gaze(trailing_ind-1,:); %Left behind sample no longer contributes to our sum
            end            
        else
            %If the window is not all the way "moved into" the data, that
            %means it grows by 1
            curr_winsize = curr_winsize+1;
        end
        if leading_ind <= nsamples
            if isnan(gaze(leading_ind, 1))
                %If the new sample is NaN, this reduces the effective window
                %size by 1
                curr_winsize = curr_winsize - 1;
            else
                curr_sum = curr_sum + gaze(leading_ind,:);
            end
        else
            %If the window is sliding out of the data, that means it
            %shrinks by 1
            curr_winsize = curr_winsize-1;
        end        
        filtered_gaze(i,:) = curr_sum/curr_winsize;
        
%         deb_estwinsize(i) = curr_winsize;
%         deb_actwinsize(i) = sum(~isnan( gaze(max(1, trailing_ind):min(nsamples, leading_ind), 1)));
    end
    newgaze = gaze - filtered_gaze; %Since gaze contains NaNs, they will be retained in newgaze    
    
    
    if 0
    % Unfortunately we cannot do this as a single matrix operation because
    % we would run out of memory. However, doing it all in a for loop over
    % samples would be very slow. So we need to come up with a clever
    % hybrid approach where we construct only part of the filter matrix
    % each time.
    %
    % An imporant isight here is that we need to construct as many filters
    % as there are *output* samples. Thus, each filter matrix that we make
    % will have as many columns as output samples and as many rows as input
    % samples. As for the rows, the easiest thing would be to always
    % include all samples as input, but that's not optimal in terms of
    % speed as it would require unnecessary calculations. So better would
    % be to crop the input based on filter size.
       
    
    nsamples = size(gaze, 1);    
    sums = nan(size(gaze));
    lengths = nan(size(gaze));
    
    windowsize = round(p.HPCutOff * D.SampleRate); %Size of window in samples    
    ncolumns = round(1e9/(windowsize*10)); %Times 10 creates a safety margin for the number of elements in our matricesn
    niter = ceil(nsamples/ncolumns);
        
    for m_idx = 1:niter
        
        outputInd = (m_idx-1)*ncolumns + (1:ncolumns);      
        
        if any(outputInd > nsamples)
            outputInd(outputInd > nsamples) = [];
            ncolumns = length(outputInd);
        end        
                
        cropstart = max(1, floor(outputInd(1) - windowsize/2)); %The earliest sample that could possibly be inlcuded in a filter
        cropend = min(nsamples, ceil(outputInd(end) + windowsize/2)); %The last sample that could possibly be inlcuded in a filter
                
        inputInd = cropstart:cropend;
        
        outputTimes = repmat(time(outputInd)', length(inputInd), 1);
        inputTimes = repmat(time(inputInd), 1, ncolumns);
        blinkMat = repmat(blinkInd(inputInd), 1, ncolumns);
        
%         tic
        
        
        rawgaze = gaze(inputInd,:);
        nonangaze = rawgaze;
        nonangaze(repmat(any(isnan(rawgaze), 2), 1, 2)) = 0; %This is necessary because we want do do a matrix product, which doesn't work with NaNs (as 0 * NaN = NaN);
        
        nansamples = repmat(any(isnan(rawgaze), 2), 1, ncolumns); %We have to do this on rawgaze as it still contains NaNs which have been replaced with 0's in nonangaze
        
        filters = inputTimes >= outputTimes - windowsize/2 & inputTimes <= outputTimes + windowsize/2 & blinkMat == 0 & nansamples == 0;
                
        for i = 1:size(rawgaze, 2)
            sums(outputInd, i) = nonangaze(:,i)' * filters;                        
        end
        lengths(outputInd, :) = repmat(sum(filters, 1)', 1, 2);
        
    end        
    
    filtered_gaze = sums./lengths;
    newgaze = gaze - filtered_gaze; %Because we subtract from the original data here, we don't need to explicitly reinsert NaNs for blink samples, because NaN - number = NaN
    end %Legacy code
             
   
    if p.plot
        figure(h);        
        
        t = (time(blinkInd==0) - min(time))/D.SampleRate;
        
        subplot(2,2,1);        
        plot(t, gaze(blinkInd==0, :));
        set(gca, 'Box', 'off')
        legend({'X', 'Y'}, 'Box', 'off')
        legend boxoff
        title('Raw Data (blinks removed)', 'FontSize', 18, 'FontWeight', 'b');
        xlabel('Time (s)', 'FontSize', 16)
        ylabel('Gaze Position (pixels)', 'FontSize', 16)
        mu = nanmean(gaze,1);
        s = nanstd(gaze, [], 1);
        ylim([mu(2)-s(2)*4, mu(1)+s(1)*4]); %This makes sure that the data is centred and the axis covers most of the dynamic range (but not outliers)
        ax = axis;
        
        subplot(2,2,2);        
        plot(t, filtered_gaze(blinkInd==0, :));
        set(gca, 'Box', 'off')
        legend({'X', 'Y'}, 'Box', 'off')
        legend boxoff
        title(['Filter ouput (window size = ', num2str(p.HPCutOff), ' s)'], 'FontSize', 18, 'FontWeight', 'b');
        xlabel('Time (s)', 'FontSize', 16)
        ylabel('Gaze Position (pixels)', 'FontSize', 16)
        axis(ax); %We want the same axis here as for the unfiltered data
        
        subplot(2,2,3);        
        plot(t, newgaze(blinkInd==0, :));
        set(gca, 'Box', 'off')
        legend({'X', 'Y'}, 'Box', 'off')
        title('High-Pass Filtered Data', 'FontSize', 18, 'FontWeight', 'b');
        xlabel('Time (s)', 'FontSize', 16)
        ylabel('Gaze Position (pixels)', 'FontSize', 16)
        legend boxoff
        mu = nanmean(newgaze(:)); %Here the means for X and Y will be practically identical
        s = nanstd(newgaze(:)); 
        ylim([mu-s*5, mu+s*5]); %This makes sure that the data is centred and the axis covers most of the dynamic range (but not outliers)
        ax = axis; %So we can use the same axes for LP-filtered data, if necessary
    end

else
    newgaze = gaze;
end


%% Low-pass filter

if p.LPCutOff > 0
    
    nsamples = size(newgaze, 1);    
    filtered_gaze = nan(nsamples,2);    
    windowsize = round(p.LPCutOff * D.SampleRate); %Size of window in samples    
    if ~mod(windowsize,2), windowsize = windowsize+1; end %Odd window is easier
    
%     deb_estwinsize = nan(nsamples,1);
%     deb_actwinsize = nan(nsamples,1);
        
    curr_winsize = windowsize/2+0.5;%First average is based on half a window 
    curr_winsize = sum(any(~isnan(newgaze(1:curr_winsize, :)),2));    
    curr_sum = nansum(newgaze(1:windowsize/2+0.5,:)); 
    filtered_gaze(1,:) = curr_sum/curr_winsize; 
    
%     deb_estwinsize(1) = curr_winsize;
%     deb_actwinsize = sum(~isnan( gaze(1:windowsize/2+0.5, 1)));

    for i = 2:nsamples        
        trailing_ind = i - (windowsize-1)/2; %Index of earliest sample to fall in the window        
        leading_ind = i + (windowsize-1)/2; %Index of the latest sample to fall in the window        
        if trailing_ind-1 > 0            
            if isnan(gaze(trailing_ind-1,1))
                %If the sample we're "leaving behind" was a NaN, this
                %effectively grows our windowsize by 1.
                curr_winsize = curr_winsize+1;                
            else
                curr_sum = curr_sum - newgaze(trailing_ind-1,:); %Left behind sample no longer contributes to our sum
            end            
        else
            %If the window is not all the way "moved into" the data, that
            %means it grows by 1
            curr_winsize = curr_winsize+1;
        end
        if leading_ind <= nsamples
            if isnan(newgaze(leading_ind, 1))
                %If the new sample is NaN, this reduces the effective window
                %size by 1
                curr_winsize = curr_winsize - 1;
            else
                curr_sum = curr_sum + newgaze(leading_ind,:);
            end
        else
            %If the window is sliding out of the data, that means it
            %shrinks by 1
            curr_winsize = curr_winsize-1;
        end        
        filtered_gaze(i,:) = curr_sum/curr_winsize;
        
%         deb_estwinsize(i) = curr_winsize;
%         deb_actwinsize(i) = sum(~isnan( gaze(max(1, trailing_ind):min(nsamples, leading_ind), 1)));
    end    
    newgaze = filtered_gaze; 
    newgaze(isnan(gaze(:,1)),:) = NaN; %Here we do need to reinsert NaN's
    
        
    if 0
    % Here we will generally have such a small filter that many windows fit
    % into one matrix, which means we have to calculate our number of
    % columns differently
    nsamples = size(gaze, 1);    
    sums = nan(size(gaze));
    lengths = nan(size(gaze));
    
    windowsize = round(p.LPCutOff * D.SampleRate); %Size of window in samples    
    ncolumns = round(1e9/(windowsize^3)); %Times 10 creates a safety margin for the number of elements in our matricesn
    niter = ceil(nsamples/ncolumns);
    
    for m_idx = 1:niter
        
        outputInd = (m_idx-1)*ncolumns + (1:ncolumns);      
        
        if any(outputInd > nsamples)
            outputInd(outputInd > nsamples) = [];
            ncolumns = length(outputInd);
        end        
                
        cropstart = max(1, floor(outputInd(1) - windowsize/2)); %The earliest sample that could possibly be inlcuded in a filter
        cropend = min(nsamples, ceil(outputInd(end) + windowsize/2)); %The last sample that could possibly be inlcuded in a filter
                
        inputInd = cropstart:cropend;
        
        outputTimes = repmat(time(outputInd)', length(inputInd), 1);
        inputTimes = repmat(time(inputInd), 1, ncolumns);
        blinkMat = repmat(blinkInd(inputInd), 1, ncolumns);
        
%         tic
        
        rawgaze = newgaze(inputInd, :);        
        nonangaze = rawgaze;
        nonangaze(repmat(any(isnan(rawgaze), 2), 1, 2)) = 0; %This is necessary because we want do do a matrix product, which doesn't work with NaNs (as 0 * NaN = NaN);
        
        nansamples = repmat(any(isnan(rawgaze), 2), 1, ncolumns); %We have to do this on rawgaze as it still contains NaNs which have been replaced with 0's in nonangaze
        
        filters = inputTimes >= outputTimes - windowsize/2 & inputTimes <= outputTimes + windowsize/2 & blinkMat == 0 & nansamples == 0;
                
        for i = 1:size(rawgaze, 2)
            sums(outputInd, i) = nonangaze(:,i)' * filters;                        
        end
        lengths(outputInd, :) = repmat(sum(filters, 1)', 1, 2);
        
    end        
        
    newgaze = sums./lengths;
    newgaze(any(isnan(gaze), 2),:) = nan; %Here we do need to reinsert nans
    end %Legacy code
    
    
    if p.plot
        figure(h);
        
        t = (time(blinkInd==0) - min(time))/D.SampleRate;
        
        if p.HPCutOff > 0
            
            subplot(2,2,4);        
            plot(t, newgaze(blinkInd==0, :));
            set(gca, 'Box', 'off')
            legend({'X', 'Y'}, 'Box', 'off')
            legend boxoff
            title(['Low-Pass Filtered Data (window size = ', num2str(p.LPCutOff), ' s)'], 'FontSize', 18, 'FontWeight', 'b');
            xlabel('Time (s)', 'FontSize', 16)
            ylabel('Gaze Position (pixels)', 'FontSize', 16)         
            axis(ax);
            
        else
        
            subplot(2,1,1);        
            plot(t, gaze(blinkInd==0, :));
            set(gca, 'Box', 'off')            
            legend({'X', 'Y'}, 'Box', 'off')
            legend boxoff
            title('Raw Data (blinks removed)', 'FontSize', 18, 'FontWeight', 'b');
            xlabel('Time (s)', 'FontSize', 16)
            ylabel('Gaze Position (pixels)', 'FontSize', 16)
            mu = nanmean(gaze,1);
            s = mean(nanstd(gaze, [], 1));
            ylim([mu(2)-s*5, mu(1)+s*5]); %This makes sure that the data is centred and the axis covers most of the dynamic range (but not outliers)
            ax = axis;

            subplot(2,1,2);        
            plot(t, newgaze(blinkInd==0, :));
            set(gca, 'Box', 'off')
            legend({'X', 'Y'}, 'Box', 'off')
            legend boxoff
            title(['Low-Pass Filtered Data (window size = ', num2str(p.LPCutOff), ' s)'], 'FontSize', 18, 'FontWeight', 'b');
            xlabel('Time (s)', 'FontSize', 16)
            ylabel('Gaze Position (pixels)', 'FontSize', 16)        
            axis(ax); %If we only do LP filtering, then these axis should follow those of the unfiltered data
        
        end
    end    

end

%% Median Correction

if p.MedianCorrect
    if ~or(p.HPCutOff, p.LPCutOff), newgaze = gaze; end
    
    use_samples = fixInd & ~any(isnan(newgaze), 2);
    med = median(newgaze(use_samples, :), 1);
    
    newgaze = newgaze - repmat(med, nsamples, 1);    

end

%% Save/output
gaze = newgaze;
msg = D.msg;
SampleRate = D.SampleRate;
if isfield(D, 'Resolution')
    Resolution = D.Resolution;
else
    Resolution = [];
end

if nargout == 0 || ~isempty(p.outfile) %Save output to a mat file if no output variable is specified, or if an outfile was explicitly specified.
    
    
    if isempty(p.outfile)
        fname = infile;
        [op, of, ~] = fileparts(fname);
        fname = fullfile(op, [of, '_preproc']);    
    else
        fname = p.outfile;    
    end

    [op, of, ~] = fileparts(fname);
    if ~exist(op, 'dir')
        [s,~] = unix(['mkdir -p ', op], '-echo');
        if s == 1
            fprintf('\n\nWARNING: Failed to create output directory. Using input directory instead. \n\n');
            if ~isempty(infile)
                [ip, ~, ~] = fileparts(infile);
                op = ip;
            else
                error('No input directory specified.');            
            end
        end    
    end

    fname = fullfile(op, of);
    
    fprintf(['\nSaving pre-processed data to ', fname]);
    save(fname, 'gaze', 'time', 'msg', 'fixInd', 'blinkInd', 'saccInd', 'SampleRate', 'Resolution')
    
else
    PreProcData.gaze = gaze;
    PreProcData.time = time;
    PreProcData.msg = msg;
    PreProcData.fixInd = fixInd;
    PreProcData.blinkInd = blinkInd;
    PreProcData.saccInd = saccInd;
    PreProcData.SampleRate = SampleRate;
    PreProcData.Resolution = Resolution;    
end
fprintf \n

end