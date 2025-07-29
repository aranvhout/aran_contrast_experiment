
function [eyeInfoTable, dataStruct] = eyetrackerAscToTable(infile, subN, sesN, runN)
% EYETRACKERASCTOTABLE Converts Eyelink .asc files to a table and struct of eye movement data.
%   [eyeInfoTable, dataStruct] = eyetrackerAscToTable(infile, runN)
%
%   Inputs:
%     infile   - Path to the Eyelink .asc file to import.
%     subN     - Subject number (optional, default: -1).
%     sesN     - Session number (optional, default: -1).
%     runN     - Run number (optional, default: -1).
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
    subN (1, 1) double = -1;            % Subject number, defaults to -1 if not specified
    sesN (1, 1) double = -1;            % Session number, defaults to -1 if not specified
    runN (1, 1) double = -1;            % Run number, defaults to -1 if not specified
end
    
% List of strings related to lines that we are going to extract
% CHECK THESE ARE PASSED AS MESSAGES TO EYELINK BY YOUR EXPERIMENT SCRIPT
gazeCoordsID = "GAZE_COORDS";
startRunID = "SESSION_STARTED";


% Initialise the eventsStruct to store raw info, in case there's any problem with the output table
dataStruct = struct();
dataStruct.subN = subN;                 % Store the subject number
dataStruct.sesN = sesN;                 % Store the session number
dataStruct.runN = runN;                 % Store the run number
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
gazeInfo = gazeInfo(gazeInfoIdxs, :);  % remove invalid indices

% Confirm start of run has been found
if runStartLine == -1; error('No run start line found in the file. Please check the provided ID.'); end


%% Parse Header
% From here on, things are sped up as we can remove the lines with raw sample data
fprintf('\nParsing header information...');

% Remove all lines that don't contain gaze data, so only 'metadata' lines really
metadata = rawData(~gazeInfoIdxs);

% Process gaze coordinates using the provided ID
% We keep only the last two floats, containing the res, and store as vector
gazeCoordsLines = findStrInCellArray(metadata, gazeCoordsID);
dataStruct.resolution = cell2mat(textscan(gazeCoordsLines{1}, '%*s %*d %*s %*f %*f %f %f'));

% Extract the sample rate from the header (line )
sampleRateLines = findStrInCellArray(metadata, 'RATE'); % not a message so we can hard code the string
dataStruct.sampleRate = cell2mat(textscan(sampleRateLines{1}, '%*s %*s %*s %*s %d %*s %*s %*s %*d'));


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
msgLinesRaw = findStrInCellArray(metadata(runStartLine:end), 'MSG')';
msgLines = cellfun(@(X) textscan(X, '%*s %d %[^\n]'), msgLinesRaw, UniformOutput=false);

% Store messages as two arrays of times and msgs, then combine into a table
times = zeros(length(msgLines), 1);
msgs = strings(length(msgLines), 1);
for idx = 1:length(msgLines)
    t = msgLines{idx}{1};  % Extract the timestamp
    times(idx) = msgLines{idx}{1};  % Extract the timestamp
    msgs(idx) = msgLines{idx}{2}{1};  % Extract the message string
end
msgTable = table(times, msgs, 'VariableNames', {'time', 'message'});
dataStruct.messagesTable = msgTable;  % Store the messages table in the dataStruct

% Find the indices of when all messages appear in the table
% Each message should be matched to a sample time
% CURRENTLY THIS WILL OVERWRITE IF MULTIPLE MESSAGES HAVE THE EXACT SAME SAMPLE TIME
msgInfoIdxs = zeros(height(msgTable), 1);
for mIdx = 1:height(msgTable)
    result = find(gazeInfo(:, 1) == msgTable.time(mIdx));
    if ~isscalar(result)
        fprintf('\nMessage %s does not have an associated timestamp in the sequence! Please store the outputted msgTable and manually mark when the message was sent.\n', msgTable.message(mIdx))
        continue
    end
    msgInfoIdxs(mIdx) = find(gazeInfo(:, 1) == msgTable.time(mIdx));
end

% Generate the msgInfo array
msgInfo = strings(height(gazeInfo), 1);
msgInfo(msgInfoIdxs) = msgTable.message;


%% GENERATE FINAL TABLE AND OUTPUT STRUCTURES
% We generate our big table by concatenating tables to keep separate variable types
% If instead we try to concatenate arrays first and then do one call to array2table, it would convert everything back to strings!
eyeInfoTable = [
    array2table(runN * ones(height(gazeInfo), 1), VariableNames={'runN'}), ...
    array2table(gazeInfo, VariableNames= {'time', 'gazeX', 'gazeY', 'pupilSize'}), ...
    array2table(eventInfo, VariableNames= {'isFixating', 'isSaccading', 'isBlinking'}), ...
    array2table(msgInfo, VariableNames= {'message'})
];


end

function [lines, idxs] = findStrInCellArray(cellArray, str)
    arguments
        cellArray (1, :) cell;  % Cell array of strings to search
        str (1, 1) string;  % String to search for
    end

    idxs = cellfun(@(X) ~isempty(X), strfind(cellArray, str));
    lines = cellArray(idxs);
end

function m = textscanToMatrix(lines, pattern)
    % Scan every line for the pattern and extract as cell array of cell arrays
    data = cellfun(@(X) textscan(X, pattern));

    % Replace empty outputs with nan
    % data = cellfun(@(X), 


    % blinkLines = findStrInCellArray(metadata, 'EBLINK');
    % blinks = cellfun(@(X) cell2mat(textscan(X, '%*s %*s %d %d %d')), blinkLines, UniformOutput=false);
    % blinks = cell2mat(blinks');
end

