function pp = setupPp(subN)

% First we define a new random stream for rng
% We will use this to generate all the numbers for the session setup
s = RandStream('twister', Seed=floor(posixtime(datetime('now'))));
pp.parentSeed = s.Seed;
pp.subN = subN;

% Now we define the parameters for each session
% Starting with the initial behavioral session of 12 practice runs with the task (no thresholds)
sessions.beh01.name = "ses-beh01";
sessions.beh01.runN = 1;
sessions.beh01.protocol = repmat("Practice", 1, 12);
sessions.beh01.seeds = randi(s, 1e6, 1, length(sessions.beh01.protocol));

% 6-8 runs in the retinotopy session, but we generate all 8 runs to be safe
sessions.ret01.name = "ses-ret01";
sessions.ret01.runN = 1;
sessions.ret01.protocol = ["Polar+", "Polar-", "Eccentricity+", "Polar+", "Polar-", "Eccentricity-", "Polar+", "Polar-"];
sessions.ret01.seeds = randi(s, 1e6, 1, length(sessions.ret01.protocol));

% Initialise protocol for MRI sessions with placeholders for main (threshold) runs (12 in total)
mriProtocol = ["Practice", "Functional_localiser", "", "", "", "", "", "", "", "", "Functional_localiser", "", "", "", ""];

% Define all mri runs
sessions.mri01.name = "ses-mri01";
sessions.mri01.runN = 1;
sessions.mri01.protocol = mriProtocol;
sessions.mri01.seeds = randi(s, 1e6, 1, length(mriProtocol));

sessions.mri02.name = "ses-mri02";
sessions.mri02.runN = 1;
sessions.mri02.protocol = mriProtocol;
sessions.mri02.seeds = randi(s, 1e6, 1, length(mriProtocol));

sessions.mri03.name = "ses-mri03";
sessions.mri03.runN = 1;
sessions.mri03.protocol = mriProtocol;
sessions.mri03.seeds = randi(s, 1e6, 1, length(mriProtocol));

% Generate all 36 runs randomly and populate with them
runTypes = genPTConds(36, subN);
sessions.mri01.protocol(sessions.mri01.protocol == "") = runTypes(1:12);
sessions.mri02.protocol(sessions.mri02.protocol == "") = runTypes(13:24);
sessions.mri03.protocol(sessions.mri03.protocol == "") = runTypes(25:36);

% Add to main pp struct
pp.sessions = sessions;
end

function PTConds = genPTConds(nRuns, subN)
    if (nRuns/4) ~= round(nRuns/4); error('Number of main runs in protocol must be divisible by four!'); end

    % Create a matrix where each column contains two of each performance threshold, to shuffle
    % Note nRuns must be divisible by 4
    PTConds = repmat(["Narrow_threshold"; "Wide_threshold"], 2, nRuns/4);
    
    % First block of 4 runs always alternates, with starting difficulty counterbalanced by subject number
    startingRTIdx = mod(subN-1, 2) + 1;
    if startingRTIdx == 2; PTConds(:, 1) = flip(PTConds(:, 1)); end

    % Randomise every other column by shuffling (block of 4 runs)
    for i = 2:size(PTConds, 2); PTConds(:, i) = PTConds(randperm(size(PTConds, 1)), i); end  % shuffle each column

    % Append to participant data struct and write back to file
    PTConds = PTConds(:);  % concat columns into longform and add to struct
end