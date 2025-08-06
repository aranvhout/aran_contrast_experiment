function [T] = gen2AFCRunTable(nTrialsInRunMatch)
%% INITIALISE PARAMETERS
% Define differences in orienation and the number of trials for each difference
% All numbers must be divisible by 4. This is because we will have two intervals (1 and 2) and for each interval we will have two orientations (positive and negative).
% nTrialsInRunMatch = 32;  
refOrientations = [22.5, 157.5];
orientationDifferences = [1, 2, 3, 4, 7, 12];
repeatsPerDif = [4, 8, 28, 28, 8, 4];

% Initialise length variables and reshape everything as column vectors
nCombinations = length(repeatsPerDif) * 4;  % 4 combinations for each difference
nRefs = length(refOrientations);

% Ensure all vectors are column vectors
refOrientations = refOrientations(:);
orientationDifferences = orientationDifferences(:);
repeatsPerDif = repeatsPerDif(:);


%% POPULATE TABLE
% Initialise a longform table storing EACH COMBINATION and the number of repeats
% For each ref and dif there are FOUR options - [ref, dif], [ref, -dif], [-ref, dif], [-ref, -dif]
T = table();
T.refOri = repelem(refOrientations, nCombinations, 1);
T.refInterval = repmat([1; 2], nCombinations, 1);

% Manipulate probe differences away using kron and repelem
% Kron generates positive and negative differences next to each other, then
% Repelem by two for the different intervals, then
% Results in 4x original differences, two for each interval and two for each direction
oriDifsPerRef = repelem(kron(orientationDifferences, [1; -1]), 2, 1);
T.probeDif = repmat(oriDifsPerRef, nRefs, 1);
T.probeOri = T.refOri + T.probeDif;

% For the change in orientation from first to second interval, we want to multiply the probe difference by -1 if the reference interval is 2, and multiply by 1 (keep the same) otherwise.
% We do this by subtracting FROM the midpoint and taking the sign
T.intervalOriChange = T.probeDif .* sign(1.5 - T.refInterval);
T.wasClockwise = T.intervalOriChange > 0;

% Finally we repeat each row of the table according to the number of repeats for each difference
nRepeats = repmat(repeatsPerDif/4, 4*nRefs, 1);
idx = repelem(1:height(T), nRepeats);
T = T(idx, :);


%% ORDER TABLE INTO RUNS
% Example value for now
nRuns = floor(height(T) / nTrialsInRunMatch);

% Group into different tables for each reference orientation then shuffle
grouped = arrayfun(@(r) T(T.refOri == r, :), refOrientations, UniformOutput=false);
grouped = cellfun(@(t) t(randperm(height(t)), :), grouped, UniformOutput=false);

% Sort grouped and shuffled trials within runs
runs = cell(nRuns, 1);
for runIdx = 1:nRuns
    nPerRunPerRef = nTrialsInRunMatch / nRefs;  % nTrials per run per reference

    % Define start and end indices (in EACH table) for the current run
    endIdx = runIdx * nPerRunPerRef;
    startIdx = endIdx - nPerRunPerRef + 1;

    % Extract given trials for the current run from each ref table
    runParts = cellfun(@(t) ...
        t(startIdx:endIdx, :), ...
        grouped, UniformOutput=false);
    runs{runIdx} = vertcat(runParts{:});

    % Shuffle the trials within the run
    runs{runIdx} = runs{runIdx}(randperm(nTrialsInRunMatch), :);

    % Append run number to the table
    runs{runIdx}.runN = repmat(runIdx, nTrialsInRunMatch, 1);
end

% Concatenate all runs into a single table
T = vertcat(runs{:});