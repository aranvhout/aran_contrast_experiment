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
EyeData.blink = [];         % Blink events, 3 columns [Tstart Tend Duration]  % (CHECK CORRECT)
EyeData.sacc = [];          % Saccade events, 7 columns [Tstart Tend Duration Xstart Ystart Xend Yend] % (CHECK CORRECT)
EyeData.fix = [];           % Fixation events, 5 columns [Tstart Tend Duration Xmean Ymean] % (CHECK CORRECT)

EyeData.time = [];          % Timestamp of each sample
EyeData.gaze = [];          % Gaze position for each sample, 2 columns (X & Y)
EyeData.fixInd = [];        % Logical array indicating whether a sample is part of a fixation
EyeData.saccInd = [];       % Logical array indicating whether a sample is part of a saccade
EyeData.blinkInd = [];      % Logical array indicating whether a sample is part of a


%% Read file to cell array
fprintf(['\n***Importing eyetracker data from ', infile, '***']);

% Open the file and read its contents into a cell array of lines
fid = fopen(infile, 'r');
rawData = textscan(fid, '%s', 'Delimiter', '\n');
rawData = rawData{1};
fclose(fid);

% Add str
rawDataStr = readlines(infile);  


%% Extract raw gaze position 
% This takes longest of all scan operations
fprintf('\nExtracting raw gaze positions...');

% Convert each line starting with an integer (%d) to numerical vals, store in cell array
% SURELY these should be stored as a single matrix?
ParsedLines = cellfun(@(X) sscanf(X, '%d %f %f %f')', rawData, UniformOutput=0); %Only lines starting with an integer will be successfully parsed here, the rest produces empty results
gazeLineIdxs = cellfun(@(X) ~isempty(X), ParsedLines);  % logical array of lines that contain gaze data
ParsedGazeLines = ParsedLines(gazeLineIdxs);  % keep only non-empty lines

% Store variables from parsedgazelines as column vectors
% Should be 4 ([time, x, y, pupilSize], but lines with missing data will be 1
lengths = cellfun(@(X) length(X), ParsedGazeLines);
time = cellfun(@(X) X(1), ParsedGazeLines);
gaze = nan(length(time), 2);

t = cell2mat(ParsedGazeLines(lengths==4));
gaze(lengths==4, :) = t(:, [2 3]);


%% Parse Header
% From here on, things are sped up as we can remove the lines with raw
% samples

fprintf('\nParsing header information...');

% Remove all lines that don't contain gaze data, so only 'metadata' lines really
M = rawData(~gazeLineIdxs);

% Extract the gaze coordinates using the identifier
line = findStrInCellArray(M, gazeCoordsID);
t = sscanf(line{1}, '%s %d %s %f %f %f %f');
Resolution = t(end-3:end)';


% Extract the sample rate from the header (line )
line = M{cellfun(@(X) ~isempty(X), strfind(M, 'RATE'))};  % this is not a message so does not need to be initialised at the top
t = sscanf(line, '%s %s %s %s %d %s %s %s %d');
SampleRate = max(t); %This is assuming that the rest will all be letters, which end up as 2-digit numbers, so they will always be lower than the sample rate (which is at least 250 Hz)

HeaderEnd = find(cellfun(@(X) ~isempty(X), strfind(M, startRunID)), 1, 'first')-1;


%% Extract Events
% This is faster as we only have to search through a fraction of the
% original lines

fprintf('\nExtracting events...');

% Fixations are easy, just find the EFIX lines and parse their contents
FixLineInds = cellfun(@(X) ~isempty(X), strfind(M, 'EFIX'));
FixLines = M(FixLineInds);
ParsedFixLines = cellfun(@(X) sscanf(X, '%s %s %d %d %d %f %f %f'), FixLines, 'UniformOutput', 0);
fix = cell2mat(cellfun(@(X) X(6:10)', ParsedFixLines, 'UniformOutput', 0));

% Saccades are a little more tricky. We want to first find all ESACC lines
% and determine all possible saccades. However, we then want to figure out
% which of those are actually blinks. To do this, we need to find all
% blinks that start in between the start and end of these 'proto-saccades'.
SaccLines = M(cellfun(@(X) ~isempty(X), strfind(M, 'ESACC')));
ParsedSaccLines = cellfun(@(X) sscanf(X, '%s %s %d %d %d %f %f %f %f %d %d'), SaccLines, 'UniformOutput', 0); 
lengths = cellfun(@(X) length(X), ParsedSaccLines);
% if length(unique(lengths)) > 1, keyboard; end %In case of "missing data", which the old code alluded to

protosacc = nan(length(lengths), 7);
protosacc(lengths==14,:) = cell2mat(cellfun(@(X) X(7:13)', ParsedSaccLines(lengths==14), 'UniformOutput', 0));
protosacc(lengths<14,1:3) = cell2mat(cellfun(@(X) X(7:9)', ParsedSaccLines(lengths<14), 'UniformOutput', 0)); %In this case, we only record the start, end and duration of the saccade. Start and end point may be available, but not relevant.

BlinkLines = M(cellfun(@(X) ~isempty(X), strfind(M, 'EBLINK')));
ParsedBlinkLines = cellfun(@(X) sscanf(X, '%s %s %d %d %d'), BlinkLines, 'UniformOutput', 0);
blinkstarts = cell2mat(cellfun(@(X) X(end-2)', ParsedBlinkLines, 'UniformOutput', 0));

SaccIsBlink = zeros(size(protosacc,1),1);
for s_idx = 1:length(SaccIsBlink)
    % For each saccade, check whether it's actually a blink
    if any(blinkstarts >= protosacc(s_idx,1) & blinkstarts <= protosacc(s_idx,2)) 
        %Note: It is possible that more than 2 blinks fall within one
        %saccade, if blinks follow each other rapidly. So discrepancies,
        %between the number of blinkstarts and the number of saccades that
        %are blinks, don't necessarily point to a bug.
        SaccIsBlink(s_idx) = 1;
    end
end

sacc = protosacc(SaccIsBlink==0, :);
blink = protosacc(SaccIsBlink==1, 1:3);

% Messages are easy to spot
MSGLines = M(vertcat(zeros(HeaderEnd,1)==1, cellfun(@(X) ~isempty(X), strfind(M(HeaderEnd+1:end), 'MSG')))); %We skip the header because it also contains MSG lines, but they aren't relevant
ParsedMSGLines = cellfun(@(X) sscanf(X, '%s %d %s'), MSGLines, 'UniformOutput', 0);

msg{length(ParsedMSGLines), 1} = struct;
msgtimes = cellfun(@(X) X(4), ParsedMSGLines);
msgstrs = cellfun(@(X) char(X(5:end)'), ParsedMSGLines, 'UniformOutput', 0);

msg = cellfun(@(x, y) setfield(x, 'str', y), msg, msgstrs); %This happens to also make msg into a struct array (because UniformOutput is 1)
msg = arrayfun(@(x, y) setfield(x, 'time', y), msg, msgtimes); %Which opens the way to use arrayfun here

%% Generate logical arrays 
Nfix = size(fix,1);
Nsacc = size(sacc,1);
Nblink = size(blink,1);
Nmsg = length(msg);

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

%% Generate output



if nargout == 0
    fprintf('\nSaving data...');
    save(outfile, 'time', 'gaze', 'fix', 'sacc', 'blink', 'msg', 'fixInd', 'saccInd', 'blinkInd', 'Nmsg', 'Nblink', 'Nfix', 'Nsacc', 'SampleRate', 'Resolution');    
else    
    EyeData.time = time;
    EyeData.gaze = gaze;
    EyeData.fix = fix;
    EyeData.sacc = sacc;
    EyeData.blink = blink;
    EyeData.msg = msg;
    EyeData.fixInd = fixInd;
    EyeData.saccInd = saccInd;
    EyeData.blinkInd = blinkInd;
    EyeData.Nmsg = Nmsg;
    EyeData.Nblink = Nblink;
    EyeData.Nsacc = Nsacc;
    EyeData.SampleRate = SampleRate;    
end


%% Legacy code
% if 1==0

% if nargin < 2
%     gaze = [];
%     time = [];
%     fix = [];
%     blink = [];
%     sacc = [];
% else
%     gaze = nan(Nlines, 2);
%     time = nan(Nlines, 1);    
% end

% msg = struct;
% Nmsg = 0;

% LastLine = false;
% Header = true;
% IsBlink = false;

% Nblink = 0;
% Nfix = 0;
% Nsacc = 0;
% Nsamp = 0;



% try
    
% while Header    
%     line = fgetl(fid);
%     if length(line)>=5
%         if strcmp(line(1:5), 'INPUT')
%             Header = false;
%         end
%         if ~isempty(strfind(line, 'GAZE_COORDS'))
%             %Gives us the extent of the screen in pixels
%             t = sscanf(line, '%s %d %s %f %f %f %f');
%             Resolution = t(end-3:end)';                        
%         end
%         if length(line)>=7
%             if strcmp(line(1:7), 'SAMPLES')
%                 t = sscanf(line, '%s %s %s %s %d %s %s %s %d');
%                 SampleRate = max(t); %This is assuming that the rest will all be letters, which end up as 2-digit numbers, so they will always be lower than the sample rate (which is at least 250 Hz)
%                 RecDur = Nlines/SampleRate; %Estimated duration of recording in seconds;
%                 fix = nan(ceil(10*RecDur), 5); %This assumes a maximum of 10 events per second (on average)
%                 sacc = nan(ceil(10*RecDur), 7);
%                 blink = nan(ceil(10*RecDur), 3);
%                 msg = struct;
%                 msg(ceil(RecDur)).time = []; %This assumes a maximum of 1 message per second (on average)
%                 msg(ceil(RecDur)).str = [];
%             end
%         end
%     end        
% end

% for l_idx = 1:Nlines
%     if length(line) >=4
%         if any(strcmp(line(1), {'E', 'S'}))
%             %Start or end of event. We don't need to anything when it's
%             %the start, because all information about the event is
%             %encoded in the 'E-line'. The exception to this is the
%             %start of a saccade, which we do need to record, so we can
%             %use it to determine the real start of a blink.
            
%             if strcmp(line(1:3), 'END')                
%                 %End of recording
%                 LastLine = true;                
%             end

%             if strcmp(line(1), 'S')
%                 if strcmp(line(1:5), 'SSACC')
%                     t = sscanf(line, '%s %s %d');
%                     LastSaccStart = t(end);                        
%                 elseif strcmp(line(1:6), 'SBLINK')
%                     IsBlink = true;               

%                 end
%             else
%                 if strcmp(line(1:4), 'EFIX')
%                     %Fixation
%                     Nfix = Nfix + 1;
%                     t = sscanf(line, '%s %s %d %d %d %f %f %f');
%                     fix(Nfix,:) =  t(6:10)';                        
%                 elseif strcmp(line(1:5), 'ESACC')
%                     if IsBlink
%                         %End of blink
%                         Nblink = Nblink + 1;
%                         t = sscanf(line, '%s %s %d %d');
%                         blink(Nblink,:) = [LastSaccStart, t(8) t(8)-LastSaccStart+1];
%                         IsBlink = false;                                                                
%                     else
%                         %Actual Saccade
%                         Nsacc = Nsacc + 1;
%                         t = sscanf(line, '%s %s %d %d %d %f %f %f %f %d %d');
%                         if length(t) < 15
%                             %This means there are misssing data. Either the
%                             %start or end point of the saccade is missing.
%                             if length(t) == 11
%                                 t = sscanf(line, '%s %s %d %d %f %f %f %s %s %f %f');
%                             elseif length(t) == 9
%                                 t = sscanf(line, '%s %s %d %d %f %s %s %f %f %f %f');
%                             end
%                             t(t==46)=NaN; %Missing data are indicated by periods, which have character code 46
%                         end
%                         sacc(Nsacc, :) =t(7:13)';                            
%                     end                    
%                 end
%             end


%         elseif strcmp(line(1:3), 'MSG')
%             %Message                
%             Nmsg = Nmsg + 1;
%             nums = sscanf(line, '%s %d'); 
%             t = nums(4); %Because the first 3 correspond to the letters of 'MSG';
%             line = sscanf(line, '%s'); %Deblank                
%             idx = 3+length(num2str(t))+1;
%             str = line(idx:end);                
%             msg(Nmsg).time = t;
%             msg(Nmsg).str = str;

%         elseif ~isempty(sscanf(line, '%f'))
%             %Sample
%             Nsamp = Nsamp + 1;
%             nums = sscanf(line, '%f');
%             time(Nsamp) = nums(1);            
%             if length(nums) > 1                
%                 gaze(Nsamp, :) = nums(2:3)';                
%             else
%                 %No gaze information
%                 gaze(Nsamp, :) = nan(1, 2);
%             end
%         end        
%     end    
%     line = fgetl(fid);    
    
%     if line == -1, LastLine = true; end    
%     if isempty(line), LastLine = false; end
%     if LastLine, break, end
%     if l_idx > 0 && ~mod(l_idx, 1000)
%         fprintf(['Line: ', num2str(l_idx), ', Nfix ', num2str(Nfix), ', Nsacc ', num2str(Nsacc), ', Nblink: ', num2str(Nblink), ' \n']); 
%     end
% end

% fclose(fid);

% if ~LastLine
%     warning(['Last line in file wasn''t reached after scanning the specified ', num2str(Nlines), ' lines.'])
% end

% %Crop variables
% msg(Nmsg+1:end) = [];
% time(Nsamp+1:end) = [];
% gaze(Nsamp+1:end, :) = [];
% fix(Nfix+1:end, :) = [];
% blink(Nblink+1:end, :) = [];
% sacc(Nsacc+1:end, :) = [];

% %Generate logical arrays 
% fixInd = time < 0;
% saccInd = time < 0;
% blinkInd = time < 0;
% for fix_idx = 1:Nfix    
%     fixInd(time>=fix(fix_idx,1) & time<=fix(fix_idx,2)) = 1;
% end
% for sacc_idx = 1:Nsacc
%     saccInd(time>=sacc(sacc_idx,1) & time<=sacc(sacc_idx,2)) = 1;        
% end
% for blink_idx = 1:Nblink
%     blinkInd(time>=blink(blink_idx,1) & time<=blink(blink_idx,2)) = 1;            
% end

% catch ME
%     rand;
%     rethrow(ME);
% end


% if nargout == 0
%     save(outfile, 'time', 'gaze', 'fix', 'sacc', 'blink', 'msg', 'fixInd', 'saccInd', 'blinkInd', 'Nmsg', 'Nblink', 'Nfix', 'Nsacc', 'SampleRate', 'Resolution');    
% else
%     EyeData.time = time;
%     EyeData.gaze = gaze;
%     EyeData.fix = fix;
%     EyeData.sacc = sacc;
%     EyeData.blink = blink;
%     EyeData.msg = msg;
%     EyeData.fixInd = fixInd;
%     EyeData.saccInd = saccInd;
%     EyeData.blinkInd = blinkInd;
%     EyeData.Nmsg = Nmsg;
%     EyeData.Nblink = Nblink;
%     EyeData.Nsacc = Nsacc;
%     EyeData.SampleRate = SampleRate;
% end

% end

end

function [lines, idxs] = findStrInCellArray(cellArray, str)
    arguments
        cellArray (1, :) cell;  % Cell array of strings to search
        str (1, 1) string;  % String to search for
    end

    idxs = cellfun(@(X) ~isempty(X), strfind(cellArray, str));
    lines = cellArray(idxs);
end

