% CLASS CONTAINING FUNCTIONS RELATED TO THE PARTICIPANT .JSON FILE. 
% USE participants.createMRI(subID) or participants.createBeh(SubN) TO CREATE A NEW FILE FOR A PARTICIPANT.
% Relies on config file and BIDSFilehandler class.
% USE participants.genThresholds(subID, sesID) to generate the points thresholds from a session of behavioral data.

classdef participants
methods (Static)

function path = tablePath(subID)
    % Get the filepath to the current participant table
    % Generate the BIDS-compliant filepath using the BIDSFilehandler class
    addpath(genpath('helpers'))
    path = BIDSFilehandler( ...
        projectName = config().g.projectName, ...
        subID = subID ...
    ).genPath(depth=2, suffix="runs.csv");  % hardcode the suffix because it's only called via this script
end

% Read / write functions
function table = read(subID); table = readtable(participants.tablePath(subID), TextType='string'); end
function write(table, subID); writetable(table, participants.tablePath(subID)); end

% Helper function called by createMRI and createBeh to create the participant file
function create(subID, filename)
    tablePath = participants.tablePath(subID);

    % If files already exist, give prompt to either update or overwrite
    if isfile(tablePath)
        fprintf("Participant table already exists. Overwrite? Y/N [N]:\n");
        str = input('', 's');
        if isempty(str) || ~ismember(upper(str), 'Y')
            disp('Aborting participant file creation.');
            return;
        end
    end


    % First we define a new random stream for rng
    % We will use this to generate all the numbers for the session setup
    s = RandStream('twister', Seed=floor(posixtime(datetime('now'))));

    % We're now going to populate a sessions table from the template
    T = readtable(filename, TextType='string');
    T.seed = randi(s, 1e6, 1, height(T))';  % Fill in the seeds

    % For each contiguous block, we generate the run types for that block
    for sesID = unique(T.sesID)'
        idxs = (T.sesID == sesID) & (T.runType == "threshold");
        blockLengths = accumarray(T.blockN(idxs), 1);
        r = arrayfun(@genRunTypes, blockLengths, UniformOutput=false);
        r = horzcat(r{:})';

        % Always start with an alternating block on the first beh session
        if sesID == "beh01"; r(1:4) = genRunTypes(4, true); end

        % Fill in the run types
        T.runType(idxs) = r;

        % Finally, we fill in the target performances for each threshold run in that session
        T.targetPerformance(idxs) = arrayfun(@(x) config().thresh.(x).targetPerformance, T.runType(idxs));
    end

    % Create folder if it exists
    [folder, ~, ~] = fileparts(tablePath);
    if ~isempty(folder) && ~exist(folder, 'dir'); mkdir(folder); end

    writetable(T, tablePath);
    disp("Participant file created successfully.");
end

% Wrappers to create MRI and behavioral participant files
function createMRI(subID); participants.create(subID, 'files/templates/mriTemplate.csv'); end
function createBeh(subID); participants.create(subID, 'files/templates/behTemplate.csv'); end

end
end

function conds = genRunTypes(n, alternate)
    arguments
        n (1,1) double
        alternate (1,1) logical = false
    end

    if (n/2) ~= round(n/2); error('Number of threshold runs in a block must be divisible by two.'); end

    vals = ["narrowThreshold" "wideThreshold"];

    % To alternate values, we shuffle vals (to get random start) and then repeat
    if alternate
        conds = repmat(vals(randperm(2)), 1, n/2);

    % Otherwise, we first repeat and then shuffle
    else
        conds = repmat(vals, 1, n/2);
        conds = conds(randperm(n));
    end
end