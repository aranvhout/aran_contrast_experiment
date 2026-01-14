% SETUP A PARTICIPANT FOR THE MRI STUDY
function pp = setupMriPp(subN)

% First we define a new random stream for rng
% We will use this to generate all the numbers for the session setup
s = RandStream('twister', Seed=floor(posixtime(datetime('now'))));
pp.parentSeed = s.Seed;
pp.subN = subN;

% Now we define the parameters for each session
% Starting with the initial behavioral session of 12 practice runs with the task (no thresholds)
sessions.beh001.name = "ses-beh001";
sessions.beh001.runN = 1;
sessions.beh001.protocol = repmat("practice", 1, 12);
sessions.beh001.seeds = randi(s, 1e6, 1, length(sessions.beh001.protocol));

% 6-8 runs in the retinotopy session, but we generate all 8 runs to be safe
sessions.ret001.name = "ses-ret001";
sessions.ret001.runN = 1;
sessions.ret001.protocol = ["retPolar+", "retPolar-", "retEccentric+", "retPolar+", "retPolar-", "retEccentric-", "retPolar+", "retPolar-"];
sessions.ret001.seeds = randi(s, 1e6, 1, length(sessions.ret001.protocol));

% Initialise protocol for MRI sessions with placeholders for main (threshold) runs (12 in total)
mriProtocol = ["practice", "functionalLocaliser", "", "", "", "", "", "", "", "", "functionalLocaliser", "", "", "", ""];

% Define all mri runs
sessions.mri001.name = "ses-mri001";
sessions.mri001.runN = 1;
sessions.mri001.protocol = mriProtocol;
sessions.mri001.seeds = randi(s, 1e6, 1, length(mriProtocol));

sessions.mri002.name = "ses-mri002";
sessions.mri002.runN = 1;
sessions.mri002.protocol = mriProtocol;
sessions.mri002.seeds = randi(s, 1e6, 1, length(mriProtocol));

sessions.mri003.name = "ses-mri003";
sessions.mri003.runN = 1;
sessions.mri003.protocol = mriProtocol;
sessions.mri003.seeds = randi(s, 1e6, 1, length(mriProtocol));

% Generate all 36 runs randomly and populate with them
runTypes = genPTConds(36, subN);
sessions.mri001.protocol(sessions.mri001.protocol == "") = runTypes(1:12);
sessions.mri002.protocol(sessions.mri002.protocol == "") = runTypes(13:24);
sessions.mri003.protocol(sessions.mri003.protocol == "") = runTypes(25:36);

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