function EyeData = EyeImport(infile)

% Read in eyetracking data into a a structure that includes:
% - Gaze position for each sample, a 2-column matrix (X & Y)
% - Timestamp for each sample, a 1-column matrix
% - Events, i.e. fixations, saccades and blinks
%   *Fixations: 5 columns [Tstart Tend Duration Xmean Ymean]
%   *Saccades: 7 columns [Tstart Tend Duration Xstart Ystart Xend Yend]
%   *Blinks: 3 columns [Tstart Tend Duration]    
% - Messages, e.g. appearance of stimuli. Here we'll need timestamps as
% well as messages, so we may need to do this in a struct;
%
% If an output variable is specified, then no file will be created.

% List of strings related to lines that we are going to extract
% CHECK THESE ARE PASSED AS MESSAGES TO EYELINK BY YOUR EXPERIMENT SCRIPT
gazeCoordsID = "GAZE_COORDS";
startRunID = "SESSION_STARTED";


% Output is a structure with information about the eye data and a table containing all the valid datapoints
% We initialise it here so it's clear what is being passed
EyeData = struct;
EyeData.SampleRate = nan;   % Sample rate of the eye tracker
EyeData.Nmsg = nan;         % Number of messages
EyeData.Nblink = nan;       % Number of blinks
EyeData.Nfix = nan;         % Number of fixations (not sure exactly what a fixation is?)
EyeData.Nsacc = nan;        % Number of saccades made
EyeData.msg = struct;       % Struct containing `time` (timestamp) and `str` (message content) fields
EyeData.blink = [];         % Blink events, 3 columns [tStart tEnd dur]
EyeData.sacc = [];          % Saccade events, 9 columns [tStart Tend Duration Xstart Ystart Xend Yend saccAmplitude peakVelocity]
EyeData.fix = [];           % Fixation events, 6 columns [tStart tEnd dur avgXPos avgYPos avgPupilSize]

EyeData.time = [];          % Timestamp of each sample
EyeData.gaze = [];          % Gaze position for each sample, 2 columns (X & Y)
EyeData.fixInd = [];        % Logical array indicating whether a sample is part of a fixation
EyeData.saccInd = [];       % Logical array indicating whether a sample is part of a saccade
EyeData.blinkInd = [];      % Logical array indicating whether a sample is part of a


%% Read file to cell array
fprintf(['\n***Importing eyetracker data from ', infile, '***']);

% Open the file and read its contents into a cell array of lines
% Using a cell array at this stage is the fastest way to read the file
fid = fopen(infile, 'r');
rawData = textscan(fid, '%s', 'Delimiter', '\n');
rawData = rawData{1};
fclose(fid);


%% Extract raw gaze position 
% This takes longest of all scan operations
fprintf('\nExtracting raw gaze positions...');

% Find the line containing the start of the run
runStartLine = -1;

% Iterate through the lines and extract the gaze lines into a (n, 4) matrix
n = numel(rawData);
gazeInfo = nan(n, 4);
gazeInfoIdxs = false(n, 1);  % Logical array to keep track of lines with gaze data
for i = 1:n
    % Check for the run start line
    if runStartLine == -1
        if contains(rawData{i}, startRunID); runStartLine = i; end
        continue;
    end

    % Scan for gaze data line format
    vals = sscanf(rawData{i}, '%d %f %f %f')';
    if isempty(vals) || numel(vals) > 4; continue; end  % skip lines in the wrong format
    gazeInfoIdxs(i) = true;  % Mark this line as containing gaze data
    gazeInfo(i, 1:numel(vals)) = vals;  % Store the values in the gazeInfo matrix
end

% Confirm start of run has been found
if runStartLine == -1; error('No run start line found in the file. Please check the provided ID.'); end

% Convert to a table for easier handling
gazeInfoTable = array2table(gazeInfo(gazeInfoIdxs, :), 'VariableNames', {'time', 'gazeX', 'gazeY', 'pupilSize'});


%% Parse Header
% From here on, things are sped up as we can remove the lines with raw sample data
fprintf('\nParsing header information...');

% Remove all lines that don't contain gaze data, so only 'metadata' lines really
metadata = rawData(~gazeInfoIdxs);

% Process gaze coordinates using the provided ID
% We keep only the last two floats, containing the res, and store as vector
gazeCoordsLines = findStrInCellArray(metadata, gazeCoordsID);
resolution = cell2mat(textscan(gazeCoordsLines{1}, '%*s %*d %*s %*f %*f %f %f'));

% Extract the sample rate from the header (line )
sampleRateLines = findStrInCellArray(metadata, 'RATE'); % not a message so we can hard code the string
sampleRate = cell2mat(textscan(sampleRateLines{1}, '%*s %*s %*s %*s %d %*s %*s %*s %*d'));


%% Extract Events
% This is faster as we only have to search through a fraction of the original lines
fprintf('\nExtracting events...');

% --- HANDLE FIXATIONS ---
% Find all lines that start with 'EFIX'
fixLines = findStrInCellArray(metadata, 'EFIX');

% Extract the final 6 floats from each line (code at top of file) as matrix
% Then convert to single matrix, where each row is a fixation
fix = cellfun(@(X) cell2mat(textscan(X, '%*s %*s %f %f %f %f %f %f')), fixLines, UniformOutput=false);
fix = cell2mat(fix');


% --- HANDLE BLINKS ---
% Find all lines that start with 'EBLINK'
blinkLines = findStrInCellArray(metadata, 'EBLINK');
blinks = cellfun(@(X) cell2mat(textscan(X, '%*s %*s %d %d %d')), blinkLines, UniformOutput=false);
blinks = cell2mat(blinks');


% --- HANDLE SACCADES ---
% First find all lines that start with 'ESACC'
saccadeLines = findStrInCellArray(metadata, 'ESACC');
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

% -- EXTRACT MESSAGES --
% Skip header because the messages here are irrelevant
msgLines = findStrInCellArray(metadata(runStartLine+1:end), 'MSG')';
msgLines = cellfun(@(X) textscan(X, '%*s %d %s'), msgLines, UniformOutput=false);

times = zeros(length(msgLines), 1);
msgs = strings(length(msgLines), 1);
for idx = 1:length(msgLines)
    times(idx) = msgLines{idx}{1};  % Extract the timestamp
    msgs(idx) = msgLines{idx}{2}{1};  % Extract the message string
end
msgTable = table(times, msgs, 'VariableNames', {'time', 'message'});


%% Generate logical arrays 
Nfix = size(fix, 1);
Nsacc = size(saccades, 1);
Nblink = size(blinks, 1);
Nmsg = height(msgTable);

fixInd = time < 0;
saccInd = time < 0;
blinkInd = time < 0;
for fix_idx = 1:Nfix    
    fixInd(time>=fix(fix_idx,1) & time<=fix(fix_idx,2)) = 1;
end
for sacc_idx = 1:Nsacc
    saccInd(time>=sacc(sacc_idx,1) & time<=sacc(sacc_idx,2)) = 1;        
end
for blink_idx = 1:Nblink
    blinkInd(time>=blink(blink_idx,1) & time<=blink(blink_idx,2)) = 1;            
end


end

function [lines, idxs] = findStrInCellArray(cellArray, str)
    arguments
        cellArray (1, :) cell;  % Cell array of strings to search
        str (1, 1) string;  % String to search for
    end

    idxs = cellfun(@(X) ~isempty(X), strfind(cellArray, str));
    lines = cellArray(idxs);
end

