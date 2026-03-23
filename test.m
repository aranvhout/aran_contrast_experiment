function PTConds = test(nRuns, subID)
    if (nRuns/4) ~= round(nRuns/4); error('Number of main runs in protocol must be divisible by four!'); end

    % Create a matrix where each column contains two of each performance threshold, to shuffle
    % Note nRuns must be divisible by 4
    PTConds = repmat(["narrowThreshold"; "wideThreshold"], 2, nRuns/4);
    
    % First block of 4 runs always alternates, with starting difficulty counterbalanced by last digit of subID
    % If last char is not a digit, we randomly assign starting condition
    charID = char(subID);
    isDigit = isstrprop(charID(end),'digit');

    % Determine starting condition based on last digit of subID, or randomly generate
    if isDigit; subIDNum = str2double(charID(end));
    else; subIDNum = randi(10)-1;  % random digits 0-9
    end

    startingRTIdx = mod(subIDNum-1, 2) + 1;
    if startingRTIdx == 2; PTConds(:, 1) = flip(PTConds(:, 1)); end

    % Randomise every other column by shuffling (block of 4 runs)
    for i = 2:size(PTConds, 2); PTConds(:, i) = PTConds(randperm(size(PTConds, 1)), i); end  % shuffle each column

    % Append to participant data struct and write back to file
    PTConds = PTConds(:);  % concat columns into longform and add to struct
end