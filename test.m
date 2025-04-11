t.nTrials = 20;
%% Define trialInfo table which will be used to store data
tInfo = table();

% Stimulus variables
tInfo.stimOrientation = calcStimAngles(t.nTrials);  % Gabor orientations (0-180 degrees)

tInfo.trialOnset = ((1:t.nTrials) - 1)';
tInfo.responseOnset = tInfo.trialOnset + 2;