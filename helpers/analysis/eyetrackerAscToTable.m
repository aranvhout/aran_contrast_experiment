
function [eyeInfoTable, dataStruct] = eyetrackerAscToTable(infile, trueRunN)
% EYETRACKERASCTOTABLE Converts Eyelink .asc files to a table and struct of eye movement data.
%   [eyeInfoTable, dataStruct] = eyetrackerAscToTable(infile, runN)
%
%   Inputs:
%     infile   - Path to the Eyelink .asc file to import.
%     trueRunN - 'True' run number over all sessions, used to identify the run in the output table.
%
%   Outputs:
%     eyeInfoTable - Table indexed by sample time containing gaze samples, event markers, and messages.
%     dataStruct   - Struct with detailed event tables (fixations, saccades, blinks, messages),
%                    sample rate, resolution, and run number.
%
%   This function parses the .asc file, extracts gaze positions, timestamps, events (fixations,
%   saccades, blinks), and experimental messages.

arguments
    infile (1, 1) {mustBeText};         % Input file path
    trueRunN (1, 1) {mustBeNumeric} = 1; % True run number, default is 1
end
    
% List of strings related to lines that we are going to extract
% CHECK THESE ARE PASSED AS MESSAGES TO EYELINK BY YOUR EXPERIMENT SCRIPT
gazeCoordsID = "GAZE_COORDS";
startRunID = "SESSION_STARTED";
endRunID = "SESSION_ENDED";


% Initialise the eventsStruct to store raw info, in case there's any problem with the output table
dataStruct = struct();
dataStruct.trueRunN = trueRunN;  % Store the true run number
dataStruct.resolution = nan;
dataStruct.sampleRate = nan;

dataStruct.fixationsTable = table();    % Fixation events, 6 columns [tStart tEnd dur avgXPos avgYPos avgPupilSize]
dataStruct.saccadesTable = table();     % Saccade events, 9 columns [tStart Tend Duration Xstart Ystart Xend Yend saccAmplitude peakVelocity]
dataStruct.blinksTable = table();       % Blink events, 3 columns [tStart tEnd dur]
dataStruct.messagesTable = table();     % Table of messages, 2 columns [tMessage message]



%% Read file to cell array
[~, filename, ~] = fileparts(infile);
fprintf('\n***Importing eyetracker data from %s ***', filename);

% Open the file and read its contents into a cell array of lines
% Using a cell array at this stage is the fastest way to read the file
infile = char(infile);  % Ensure infile is a character array for fopen
fid = fopen(infile, 'r');
rawData = textscan(fid, '%s', 'Delimiter', '\n');
rawData = rawData{1};
fclose(fid);


%% Extract raw gaze position 
% This takes longest of all scan operations
fprintf('\nExtracting raw gaze positions...');

% Initialise indices for the run start and end lines in the RAW data
rawRunStartLine = -1;  

% Iterate through the lines and extract the gaze lines into a (n, 4) matrix
n = numel(rawData);
gazeInfo = nan(n, 4);  % time, gazeX, gazeY, pupilSize
gazeInfoIdxs = false(n, 1);  % Logical array to keep track of lines with gaze data
for i = 1:n
    % Skip before the run start line has been found
    if rawRunStartLine == -1
        if contains(rawData{i}, startRunID); rawRunStartLine = i; end
        continue;
    end

    % Scan for gaze data line format
    vals = sscanf(rawData{i}, '%d %f %f %f')';
    if isempty(vals) || numel(vals) > 4; continue; end  % skip lines in the wrong format
    gazeInfoIdxs(i) = true;  % Mark this line as containing gaze data
    gazeInfo(i, 1:numel(vals)) = vals;  % Store the values in the gazeInfo matrix
end
% Remove invalid indices - but first we have to shift start and end lines
gazeInfo = gazeInfo(gazeInfoIdxs, :);  % remove invalid indices

% Confirm run start/end lines have been found
if rawRunStartLine == -1; error('No run start line found in the file. Please check the provided ID.'); end


%% Parse Header
% From here on, things are sped up as we can remove the lines with raw sample data
fprintf('\nParsing header information...');

% Remove all lines that don't contain gaze data, so only 'metadata' lines really
% First we have to shift the start and end lines
metadataRunStartLine = sum(~gazeInfoIdxs(1:rawRunStartLine));
metadata = rawData(~gazeInfoIdxs);

% Process gaze coordinates using the provided ID
% We keep only the last two floats, containing the res, and store as vector
gazeCoordsLines = findStrInCellArray(metadata, gazeCoordsID);
dataStruct.resolution = cell2mat(textscan(gazeCoordsLines{1}, '%*s %*d %*s %*f %*f %f %f'));

% Extract the sample rate from the header (line )
sampleRateLines = findStrInCellArray(metadata, 'RATE'); % not a message so we can hard code the string
dataStruct.sampleRate = cell2mat(textscan(sampleRateLines{1}, '%*s %*s %*s %*s %f %*s %*s %*s %*d'));


%% CONSIDER APPLYING HIGH AND LOW PASS FILTERS
if false
    % --- APPLY HIGH PASS FILTER ---
    % PLOT RAW DATA
    t = tiledlayout(1, 3);
    time = gazeInfo(:, 1)/dataStruct.sampleRate;

    highpassCutoffHz = 1/100;  % remove any events lasting longer than 100s
    lowPassCutoffHz = 10;      % remove any events shorter than 0.1s 

    gazeXY = gazeInfo(:, 2:3);

    % PLOT RAWDATA
    nexttile;
    plot(time, gazeXY);
    set(gca, 'Box', 'off')
    legend({'X', 'Y'}, 'Box', 'off')
    legend boxoff
    title(['Raw data'], 'FontSize', 18, 'FontWeight', 'b');
    xlabel('Time (s)', 'FontSize', 16)
    ylabel('Gaze Position (pixels)', 'FontSize', 16)

    % To do a highpass filter, we basically take a low pass filter and SUBTRACT IT from the data - very cool!
    % A low pass filter is functionally just a rolling average, so we calc this and subtract
    windowSize = round(dataStruct.sampleRate / highpassCutoffHz);
    gazeXY = gazeXY - movmean(gazeXY, windowSize, 'omitnan');

    % PLOT HIGH PASS
    nexttile
    plot(time, gazeXY);
    set(gca, 'Box', 'off')
    legend({'X', 'Y'}, 'Box', 'off')
    legend boxoff
    title(['Highpass Filtered Data (window size = ', num2str(windowSize), ' s)'], 'FontSize', 18, 'FontWeight', 'b');
    xlabel('Time (s)', 'FontSize', 16)
    ylabel('Gaze Position (pixels)', 'FontSize', 16)

    % --- APPLY LOW PASS FILTER ---
    % This is even simpler than our highpass filter
    windowSize = round(dataStruct.sampleRate / lowPassCutoffHz);
    gazeXY = movmean(gazeXY, windowSize, 'omitnan');

    % Now we reinsert the nans
    gazeXY(any(isnan(gazeInfo(:, 2:3)), 2), :) = NaN;


    % PLOT LOW PASS
    nexttile
    plot(time, gazeXY);
    set(gca, 'Box', 'off')
    legend({'X', 'Y'}, 'Box', 'off')
    legend boxoff
    title(['Low-Pass Filtered Data (window size = ', num2str(windowSize), ' s)'], 'FontSize', 18, 'FontWeight', 'b');
    xlabel('Time (s)', 'FontSize', 16)
    ylabel('Gaze Position (pixels)', 'FontSize', 16)

end







%% Extract Events
% This is faster as we only have to search through a fraction of the original lines
fprintf('\nExtracting events...');

% --- HANDLE FIXATIONS ---
% Find all lines that start with 'EFIX'
fixationLines = findStrInCellArray(metadata, 'EFIX');

% Empty values are represented with a '.' surrounded by tabs or spaces, so we replace with NaN
fixationLines = cellfun(@(X) regexprep(X, '[ \t]\.[ \t]', ' NaN '), fixationLines, UniformOutput=false);

% Now we can extract the final 6 floats from each line as matrix
fixationLines = cellfun(@(X) cell2mat(textscan(X, '%*s %*s %f %f %f %f %f %f')), fixationLines, UniformOutput=false);

% Then convert to single matrix, where each row is a fixation
fixations = cell2mat(fixationLines');
dataStruct.fixationsTable = array2table(fixations, ...
    VariableNames={'tStart', 'tEnd', 'duration', 'avgXPos', 'avgYPos', 'avgPupilSize'});


% --- HANDLE BLINKS ---
% Find all lines that start with 'EBLINK'
blinkLines = findStrInCellArray(metadata, 'EBLINK');
blinkLines = cellfun(@(X) regexprep(X, '[ \t]\.[ \t]', ' NaN '), blinkLines, UniformOutput=false);
blinks = cellfun(@(X) cell2mat(textscan(X, '%*s %*s %d %d %d')), blinkLines, UniformOutput=false);
blinks = cell2mat(blinks');


% --- HANDLE SACCADES ---
% First find all lines that start with 'ESACC'
saccadeLines = findStrInCellArray(metadata, 'ESACC');
saccadeLines = cellfun(@(X) regexprep(X, '[ \t]\.[ \t]', ' NaN '), saccadeLines, UniformOutput=false);
protosaccades = cellfun(@(X) cell2mat(textscan(X, '%*s %*s %f %f %f %f %f %f %f %f %f')), saccadeLines, UniformOutput=false);
protosaccades = cell2mat(protosaccades');

% It is possible that some of these saccades are actually blinks, so we need to check for that
% We want to find all blinks that start in between the start and end of these 'proto-saccades'.
% Note that it is possible for more than 2 blinks to fall within one saccade, if they follow each other rapidly.
% So discrepancies between the number of blink starts and the number of saccades that are blinks don't necessarily point to a bug.
% Iterate through all protosaccades and check if they overlap with any blink start
n = height(protosaccades);
isBlink = false(n, 1);
blinkStarts = blinks(:, 1);
for sIdx = 1:n
    if any(blinkStarts >= protosaccades(sIdx, 1) & blinkStarts <= protosaccades(sIdx, 2)) 
        isBlink(sIdx) = true;
    end
end

saccades = protosaccades(~isBlink, :);
blinks = protosaccades(isBlink, 1:3);  % apparently all blinks register as saccades so we can replace them?
dataStruct.saccadesTable = array2table(saccades, ...
    VariableNames={'tStart', 'tEnd', 'duration', 'Xstart', 'Ystart', 'Xend', 'Yend', 'saccAmplitude', 'peakVelocity'});
dataStruct.blinksTable = array2table(blinks, ...
    VariableNames={'tStart', 'tEnd', 'duration'});


%% -- CALCULATE DURATION OF EVENTS AND MARK IN IDXs --
% Define array where columns are fixIdxs, saccIdxs, blinkIdxs
eventInfo = false(height(gazeInfo), 3);

% Iterate through all times in gazeInfo, keeping track of which of each event we're on, and mark with 1 when the event is occuring
t = gazeInfo(:, 1);
for fixIdx = 1:height(fixations)    
    eventInfo(t>=fixations(fixIdx, 1) & t<=fixations(fixIdx, 2), 1) = true;
end
for saccadeIdx = 1:height(saccades)
    eventInfo(t>=saccades(saccadeIdx,1) & t<=saccades(saccadeIdx, 2), 2) = true;        
end
for blinkIdx = 1:height(blinks)
    eventInfo(t>=blinks(blinkIdx, 1) & t<=blinks(blinkIdx, 2), 3) = true;            
end


%% EXTRACT MESSAGES
% Skip header because the messages here are irrelevant
msgLinesRaw = findStrInCellArray(metadata(metadataRunStartLine:end), 'MSG')';
msgLines = cellfun(@(X) textscan(X, '%*s %d %[^\n]'), msgLinesRaw, UniformOutput=false);

% Store messages as two arrays of times and msgs, then combine into a table
times = zeros(length(msgLines), 1);
msgs = strings(length(msgLines), 1);
for idx = 1:length(msgLines)
    times(idx) = msgLines{idx}{1};  % Extract the timestamp
    msgs(idx) = msgLines{idx}{2}{1};  % Extract the message string
end
msgTable = table(times, msgs, 'VariableNames', {'time', 'message'});
dataStruct.messagesTable = msgTable;  % Store the messages table in the dataStruct

% Find the indices of when all messages appear in the table
% Each message should be matched to a sample time
% CURRENTLY THIS WILL OVERWRITE IF MULTIPLE MESSAGES HAVE THE EXACT SAME SAMPLE TIME
runEndIdx = -1;
msgInfoIdxs = zeros(height(msgTable), 1);
for mIdx = 1:height(msgTable)
    result = find(gazeInfo(:, 1) == msgTable.time(mIdx));
    if ~isscalar(result)
        fprintf('\nMessage %s does not have an associated timestamp in the sequence! Please store the outputted msgTable and manually mark when the message was sent.\n', msgTable.message(mIdx))
        continue
    end
    msgInfoIdxs(mIdx) = find(gazeInfo(:, 1) == msgTable.time(mIdx));

    % Store end index so we can crop it
    if contains(msgTable.message(mIdx), endRunID); runEndIdx = msgInfoIdxs(mIdx); end
end

% Generate the msgInfo array
msgInfo = strings(height(gazeInfo), 1);
msgInfo(msgInfoIdxs) = msgTable.message;


%% GENERATE FINAL TABLE AND OUTPUT STRUCTURES
% We generate our big table by concatenating tables to keep separate variable types
% If instead we try to concatenate arrays first and then do one call to array2table, it would convert everything back to strings!
eyeInfoTable = [
    array2table(int8(trueRunN) * ones(height(gazeInfo), 1, 'int8'), VariableNames={'runN'}), ...
    array2table(gazeInfo, VariableNames= {'time', 'gazeX', 'gazeY', 'pupilSize'}), ...
    array2table(eventInfo, VariableNames= {'isFixating', 'isSaccading', 'isBlinking'}), ...
    array2table(msgInfo, VariableNames= {'message'})
];

% Crop it to the final msgEnd row
if runEndIdx == -1; error('No run end line found in the file. Please check the provided ID.'); end
eyeInfoTable = eyeInfoTable(1:runEndIdx, :);



% %% APPLY THE HIGH PASS FILTER AS REQUESTED
% %% High-pass filter
% if p.HPCutOff > 0
%     % We used to do this in a very slow, memory-heavy way based on matrix
%     % operations. While these are usually fast in matlab, this is no longer
%     % true when the matrices involved become very large, and esp. when a
%     % lot of reshaping (esp. repmat's) is required.
%     % This new, lean method is optimized in a different way, such that it
%     % performs the minimum number of computations. It exploits the fact
%     % that moving averages are correlated over time. That is, the moving
%     % average at time t is based on the same data as the moving
%     % average at time t-1, except for 2 data points. This method simply 
%     % updates the moving average by only computing that difference (and 
%     % keeping track of the number of (non-NaN) entries in the window).
     
%     nsamples = size(gaze, 1);    
%     filtered_gaze = nan(nsamples,2);    
%     windowsize = round(p.HPCutOff * D.SampleRate); %Size of window in samples    
%     if ~mod(windowsize,2), windowsize = windowsize+1; end %Odd window is easier
    
% %     deb_estwinsize = nan(nsamples,1);
% %     deb_actwinsize = nan(nsamples,1);
        
%     curr_winsize = windowsize/2+0.5;%First average is based on half a window 
%     curr_winsize = sum(any(~isnan(gaze(1:curr_winsize, :)),2));    
%     curr_sum = nansum(gaze(1:windowsize/2+0.5,:)); 
%     filtered_gaze(1,:) = curr_sum/curr_winsize; 
    
% %     deb_estwinsize(1) = curr_winsize;
% %     deb_actwinsize = sum(~isnan( gaze(1:windowsize/2+0.5, 1)));

%     for i = 2:nsamples        
%         trailing_ind = i - (windowsize-1)/2; %Index of earliest sample to fall in the window        
%         leading_ind = i + (windowsize-1)/2; %Index of the latest sample to fall in the window        
%         if trailing_ind-1 > 0            
%             if isnan(gaze(trailing_ind-1,1))
%                 %If the sample we're "leaving behind" was a NaN, this
%                 %effectively grows our windowsize by 1.
%                 curr_winsize = curr_winsize+1;                
%             else
%                 curr_sum = curr_sum - gaze(trailing_ind-1,:); %Left behind sample no longer contributes to our sum
%             end            
%         else
%             %If the window is not all the way "moved into" the data, that
%             %means it grows by 1
%             curr_winsize = curr_winsize+1;
%         end
%         if leading_ind <= nsamples
%             if isnan(gaze(leading_ind, 1))
%                 %If the new sample is NaN, this reduces the effective window
%                 %size by 1
%                 curr_winsize = curr_winsize - 1;
%             else
%                 curr_sum = curr_sum + gaze(leading_ind,:);
%             end
%         else
%             %If the window is sliding out of the data, that means it
%             %shrinks by 1
%             curr_winsize = curr_winsize-1;
%         end        
%         filtered_gaze(i,:) = curr_sum/curr_winsize;
        
% %         deb_estwinsize(i) = curr_winsize;
% %         deb_actwinsize(i) = sum(~isnan( gaze(max(1, trailing_ind):min(nsamples, leading_ind), 1)));
%     end
%     newgaze = gaze - filtered_gaze; %Since gaze contains NaNs, they will be retained in newgaze    

end

function [lines, idxs] = findStrInCellArray(cellArray, str)
    arguments
        cellArray (1, :) cell;  % Cell array of strings to search
        str (1, 1) string;  % String to search for
    end

    idxs = cellfun(@(X) ~isempty(X), strfind(cellArray, str));
    lines = cellArray(idxs);
end

