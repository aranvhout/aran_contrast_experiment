% SETUP A PARTICIPANT FOR THE MRI STUDY
function pp = setupBehPp(subN)

% First we define a new random stream for rng
% We will use this to generate all the numbers for the session setup
s = RandStream('twister', Seed=floor(posixtime(datetime('now'))));
pp.parentSeed = s.Seed;
pp.subN = subN;

% Now we define the parameters for each session
% Starting with the initial behavioral session of 16 practice runs with the task (no thresholds)
sessions.beh001.name = "ses-beh001";
sessions.beh001.runN = 1;
sessions.beh001.protocol = repmat("practice", 1, 16);
sessions.beh001.seeds = randi(s, 1e6, 1, length(sessions.beh001.protocol));

% Initialise protocol for MRI sessions with placeholders for main (threshold) runs (12 in total)
mriProtocol = ["", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""];

% Define all mri runs
sessions.beh002.name = "ses-beh002";
sessions.beh002.runN = 1;
sessions.beh002.protocol = mriProtocol;
sessions.beh002.seeds = randi(s, 1e6, 1, length(mriProtocol));

sessions.beh003.name = "ses-beh003";
sessions.beh003.runN = 1;
sessions.beh003.protocol = mriProtocol;
sessions.beh003.seeds = randi(s, 1e6, 1, length(mriProtocol));

% Generate all 36 runs randomly and populate with them
runTypes = genPTConds(32, subN);
sessions.beh002.protocol = runTypes(1:16);
sessions.beh003.protocol = runTypes(17:32);

% Add to main pp struct
pp.sessions = sessions;
end

function PTConds = genPTConds(nRuns, subN)
    if (nRuns/4) ~= round(nRuns/4); error('Number of main runs in protocol must be divisible by four!'); end

    % Create a matrix where each column contains two of each performance threshold, to shuffle
    % Note nRuns must be divisible by 4
    PTConds = repmat(["narrowThreshold"; "wideThreshold"], 2, nRuns/4);
    
    % First block of 4 runs always alternates, with starting difficulty counterbalanced by subject number
    startingRTIdx = mod(subN-1, 2) + 1;
    if startingRTIdx == 2; PTConds(:, 1) = flip(PTConds(:, 1)); end

    % Randomise every other column by shuffling (block of 4 runs)
    for i = 2:size(PTConds, 2); PTConds(:, i) = PTConds(randperm(size(PTConds, 1)), i); end  % shuffle each column

    % Append to participant data struct and write back to file
    PTConds = PTConds(:);  % concat columns into longform and add to struct
end