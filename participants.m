% CLASS CONTAINING FUNCTIONS RELATED TO THE PARTICIPANT RUN TABLE (runs.csv).
% USE participants.createMRI(subID) or participants.createBeh(SubN) TO CREATE A NEW FILE FOR A PARTICIPANT.
% Relies on config file and BIDSFilehandler class.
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

function path = stimPath(subID)
    % Get the filepath to the participant's predetermined stimulus table (one row per trial, all runs)
    addpath(genpath('helpers'))
    path = BIDSFilehandler( ...
        projectName = config().g.projectName, ...
        subID = subID ...
    ).genPath(depth=2, suffix="stimuli.csv");
end

% Read / write functions
function table = read(subID); table = readtable(participants.tablePath(subID), TextType='string'); end
function write(table, subID); writetable(table, participants.tablePath(subID)); end
function table = readStim(subID); table = readtable(participants.stimPath(subID), TextType='string'); end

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

    % Match runs are now a single run type. The template may still use the old "threshold" placeholder, so we accept both
    matchIdxs = ismember(T.runType, ["threshold", "match"]);
    T.runType(matchIdxs) = "match";

    % Drop columns that are no longer used (only those that exist in the template)
    %unusedCols = ["targetPerformance", "giveTrialFeedback", "threshDeg", "bvEstimate", "guessRateEstimate"];
    %T = removevars(T, intersect(unusedCols, string(T.Properties.VariableNames)));

    % The bias of each run is still stored, so make sure that column exists (filled in as runs complete)
   % if ~ismember("biasEstimate", string(T.Properties.VariableNames)); T.biasEstimate = nan(height(T), 1); end

    % Predetermine orientation and contrast for every trial of every run that goes through runMatch
    % (every run type except the localiser and retinotopy, as in initialiseSession). Runs are balanced
    % within each session AND run type, so practice runs don't take part of the match runs' design.
    % config() without a session gives the real design (no office-laptop test overrides).
    cfg = config();
    nonMatchTypes = ["functionalLocaliser", "retinotopyPolar+", "retinotopyPolar-", "retinotopyEccentric+", "retinotopyEccentric-"];
    isStimRun = ~ismember(T.runType, nonMatchTypes);
    stimAll = table();
    T.GenSeed = nan(height(T), 1);
    for sesID = unique(T.sesID)'
        for runType = unique(T.runType((T.sesID == sesID) & isStimRun))'
            rowIdxs = find((T.sesID == sesID) & (T.runType == runType));   % these runs, in table order
            genSeed = randi(s, 1e6); %general seed for creating the stimulus table
            T.GenSeed(rowIdxs) = genSeed; 
            st = genStimulusTable(numel(rowIdxs), cfg.g.nTrialsInRunMatch, cfg.s.nOriBins, ...
                ContrastRange = cfg.s.stimContrastRange, ...
                Spacing = cfg.s.stimContrastSpacing, ...
                Seed = genSeed);
           
            st.runN = T.runN(rowIdxs(st.runN));               % replace 1..n by the real run numbers
            st = addvars(st, repmat(sesID, height(st), 1), repmat(runType, height(st), 1), Before=1, NewVariableNames=["sesID", "runType"]);
            stimAll = [stimAll; st]; %#ok<AGROW>
        end
    end

    % Create folder if it exists
    [folder, ~, ~] = fileparts(tablePath);
    if ~isempty(folder) && ~exist(folder, 'dir'); mkdir(folder); end
    writetable(T, tablePath);
    stimAll = sortrows(stimAll, ["sesID", "runN", "trialN"]);
    if height(stimAll) > 0; writetable(stimAll, participants.stimPath(subID)); end
    disp("Participant file created successfully.");
end

% Wrappers to create MRI and behavioral participant files
function createMRI(subID); participants.create(subID, 'files/templates/mriTemplate.csv'); end
function createBeh(subID); participants.create(subID, 'files/templates/behTemplate.csv'); end
end
end