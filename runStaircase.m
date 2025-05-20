function runStaircase(configs, eyetracker, fileHandler, tt, st)
arguments
    configs cell
    eyetracker Eyetracker
    fileHandler BIDSFileHandler
    tt table
    st table
end

[g, d, ~, s, k] = configs{:};

%% Convert to pixels and create the Gabor stimuli
[fixRad, stimOuterRad, stimInnerRad, stimFadeRange] = matsplit(deg2pix([s.fixRad, s.stimOuterRad, s.stimInnerRad, s.stimFadeRange], d.pixPerDeg));
stimSpatialFrequency = s.stimSpatialFrequency / d.pixPerDeg;  % Have to divide to convert to cycles / pixel

% Create stimuli
opacityMask = createGaborOpacityMask(stimOuterRad, stimInnerRad, stimFadeRange);
[fixBb, fixTexture] = createFixation(d.windowID, fixRad, 3, s.fixTexScaling);
[~, flashTexture] = createFixation(d.windowID, fixRad, 1, s.fixTexScaling);

% Preallocate variables
ev = createTimingTable(tt);
nT = st.nConLvls * st.nTrialsPerLvl;  % Total number of trials
 conLvls = linspace(st.contrastLims{1}, st.contrastLims{2}, st.nConLvls);


%% Initialise trial information table
tInfo = table();
tInfo.trialOnset = zeros(nT, 1);                            % initialise trial onset times
tInfo.refImage = repmat({[]}, nT, 1);                       % stimulus images, (cells; indexed with {})
tInfo.refPhase = 2*pi * rand(nT, 1);                        % Reference (starting?) phases
tInfo.probeImage = repmat({[]}, nT, 1);                     % stimulus images, (cells; indexed with {})
tInfo.probePhase = 2*pi * rand(nT, 1);                      % Probe Gabor (starting?) phases
tInfo.timing = repmat({[]}, nT, 1);                         % Timing table for each trial

tInfo.resp = zeros(nT, 1);                                  % Response (left or right)
tInfo.respTime = zeros(nT, 1);                              % Response time
tInfo.correct = zeros(nT, 1);                               % Was response correct (0 or 1)

[tInfo.stimContrast, ...
 tInfo.refOrientation, ...
 tInfo.probeOrientation, ...
 tInfo.expResponse] = ...
calcStimInfo(st.refOri, st.deltaOri, conLvls, st.nTrialsPerLvl);


%% Display initial experiment screen
% First, if skipping the screen entirely, just record experiment start time
if ~st.showIntroScreen; sessionStart = GetSecs;
else
    sy = d.windowRect(4) * 0.55;
    DrawFormattedText(d.windowID, 'Press any key to begin', 'center', sy, 255);
    Screen('DrawTexture', d.windowID, fixTexture, [], fixBb);
    Screen('Flip', d.windowID);

    % Wait for keypress
    while true
        [keyIsDown, secs, key] = getKey();
        handleQuit(k.quitKeyCode, key);
        if keyIsDown; break; end
    end
    sessionStart = secs;
end

% Flip the initial fixation screen (displays once per run)
eyetracker.startSession();
Screen('DrawTexture', d.windowID, fixTexture, [], fixBb);
Screen('Flip', d.windowID);


%% Assign trialOnset variables
tInfo.trialOnset = (sessionStart + st.tDurPreFix + (0:nT-1)*ev{'onset', 'end'})';
[relStimFrametimes, nStimFrames] = getRelativeFrames(ev{'dur', 'ref'}, d.framerate);


%% Initialise trial loop
for tIdx = 1 : nT
    tr = tInfo(tIdx, :);
    ev = createTimingTable(tt, tr.trialOnset);

    % Prepare the stimulus textures that will be needed during the current trial in the inter-trial interval
    % Note we exclude offset frame when calling createGaborTextures
    tInfo.refImage{tIdx} = createGaborImage(stimSpatialFrequency, tr.refOrientation, tr.refPhase, 0, opacityMask);
    refTextures = createGaborTextures(d.windowID, tInfo.refImage{tIdx}, relStimFrametimes(1:end-1), tr.stimContrast, s.stimMeanBrightness, s.stimContrastModulation);

    tInfo.probeImage{tIdx} = createGaborImage(stimSpatialFrequency, tr.probeOrientation, tr.probePhase, 0, opacityMask);
    probeTextures = createGaborTextures(d.windowID, tInfo.probeImage{tIdx}, relStimFrametimes(1:end-1), tr.stimContrast, s.stimMeanBrightness, s.stimContrastModulation);


    %% Present pre-stimulus flash cue
    % t.onsetFlash is negative, so we're still within the inter-trial-interval (I think?)
    Screen('DrawTexture', d.windowID, flashTexture, [], fixBb);
    Screen('Flip', d.windowID, ev{'onset', 'flash'});
    
    Screen('DrawTexture', d.windowID, fixTexture, [], fixBb);
    Screen('Flip', d.windowID, ev{'onset', 'intro'});


    %% Present first stimulus
    % Handle first flip
    Screen('DrawTexture', d.windowID, refTextures(1));
    Screen('DrawTexture', d.windowID, fixTexture, [], fixBb);
    stimOnsetTime = Screen('Flip', d.windowID, ev{'onset', 'ref'});
    absStimFrametimes = stimOnsetTime + relStimFrametimes;
    eyetracker.message(tIdx, 'STIM_ON'); % Send message to eyetracker

    for frameIdx = 2: nStimFrames
        handleQuit(k.quitKeyCode);
        Screen('DrawTexture', d.windowID, refTextures(frameIdx));
        Screen('DrawTexture', d.windowID, fixTexture, [], fixBb);
        Screen('Flip', d.windowID, absStimFrametimes(frameIdx));
    end
    Screen('Close', refTextures); % Close stimulus texture to clear up RAM


    %% Present delay
    Screen('DrawTexture', d.windowID, fixTexture, [], fixBb);
    Screen('Flip', d.windowID, absStimFrametimes(end));


    %% Present second stimulus
    Screen('DrawTexture', d.windowID, probeTextures(1));
    Screen('DrawTexture', d.windowID, fixTexture, [], fixBb);
    stimOnsetTime = Screen('Flip', d.windowID, ev{'onset', 'probe'});
    absStimFrametimes = stimOnsetTime + relStimFrametimes;

    for frameIdx = 2: nStimFrames
        handleQuit(k.quitKeyCode);
        Screen('DrawTexture', d.windowID, probeTextures(frameIdx));
        Screen('DrawTexture', d.windowID, fixTexture, [], fixBb);
        Screen('Flip', d.windowID, absStimFrametimes(frameIdx));
    end
    Screen('Close', probeTextures); % Close stimulus texture to clear up RAM

    
    %% Present response flash
    Screen('DrawTexture', d.windowID, flashTexture, [], fixBb);
    Screen('Flip', d.windowID, ev{'onset', 'flash2'});
    
    Screen('DrawTexture', d.windowID, fixTexture, [], fixBb);
    Screen('Flip', d.windowID, ev{'onset', 'resp'});


    %% Fixation
    % Prepare fixation dot
    Screen('DrawTexture', d.windowID, fixTexture, [], fixBb);
    Screen('Flip', d.windowID, absStimFrametimes(end));
    eyetracker.message(tIdx, 'STIM_OFF');

    %% Get response
    while ev{'onset', 'ITI'} > GetSecs
        [keyIsDown, pressTime, keys] = getKey();
        handleQuit(k.quitKeyCode, key);
        if ~keyIsDown || ~isscalar(keys) || ~(keys == k.leftKeyCode || keys == k.rightKeyCode); continue; end
        if keys == k.leftKeyCode; tInfo.resp(tIdx) = -1; else; tInfo.resp(tIdx) = 1; end
        tInfo.respTime(tIdx) = pressTime;
        break;
    end


    %% Finalise trial
    % Save timing table
    tInfo.timing{tIdx} = ev;  % Save timing table for this trial
end

%% Save data
tInfo.correct = tInfo.resp == tInfo.expResponse;  % Check if response was correct
saveInFolder(fileHandler.genPath(), {'tInfo'});

%% Close eyetracker and screen
% Reload the original lookup table
try if ~isnan(d.hardwareCLUT); Screen('LoadCLUT', d.windowID, d.hardwareCLUT); end
catch error; end

% eyetracker.abort();
% Reset settings
ShowCursor;
Screen('Close'); Screen('CloseAll');
if g.saveDebug; saveInFolder(fileHandler.genPath('debug.mat')); end
ListenChar; ListenChar(0);

end

function shuffledLvls = repeatAndShuffle(lvls, nTrialsPerLvl)
    % Shuffle the repeated array
    shuffledLvls = repelem(lvls, nTrialsPerLvl)';
    shuffledLvls = shuffledLvls(randperm(length(shuffledLvls)));
end

function [contrast, refOri, probeOri, expResp] = calcStimInfo(defaultOri, deltaOri, conLvls, nTrialsPerLvl)
%CALCPROBEORI Calculates the reference and probe orientations
%   [refOri, probeOri, expResp] = calcProbeOri(defaultOri, deltaOri, nT)
%
%   Calculates the reference and probe orientations for a given number of
%   trials. On each trial one stimulus has the default orientation (D) and the
%   other has the default orientation +/- deltaOri (+/-). Therefore there are 
%   four combinations of orientations: -D, D-, D+, +D. This function ensures 
%   equal numbers of each combination are presented for each contrast level.
arguments
    defaultOri (1, 1) double
    deltaOri (1, 1) double
    conLvls (1, :) double
    nTrialsPerLvl (1, 1) double
end

% nTrialsPerLvl must be divisible by 4 so each combo exists for each con level
if mod(nTrialsPerLvl, 4) ~= 0; error('nTrialsPerLvl must be divisible by 4'); end

% First we generate our (n, 3) matrix of info (contrast, ref, probe, expResp)
nT = length(conLvls) * nTrialsPerLvl;
mat = zeros(nT, 4);
mat(:, 1) = repelem(conLvls', nTrialsPerLvl, 1); % Contrast levels

% Generate the four combinations and repeat them for each contrast level
possibilities = [defaultOri - deltaOri, defaultOri, defaultOri + deltaOri];
combinations = possibilities([1, 2; 2, 1; 2, 3; 3, 2]);  % all combinations of orientations
mat(:, 2:3) = repmat(combinations, nT/4, 1);  % repeat for each contrast level
mat(:, 4) = sign(mat(:, 3) - mat(:, 2));  % expected response (-1 if probe is AC of ref, 1 if CC)

% Shuffle the rows of the matrix and return as individual variables
mat = mat(randperm(nT), :);
[contrast, refOri, probeOri, expResp] = deal(mat(:, 1), mat(:, 2), mat(:, 3), mat(:, 4));
end

function timingTable = createTimingTable(timingTable, trialOnset)
    arguments
        timingTable table
        trialOnset double = 0
    end
    timingTable.end = 0;
    durations = table2array(timingTable);
    onsets = [0, cumsum(durations(1:end-1))] + trialOnset;
    timingTable = [timingTable; num2cell(onsets)];
    timingTable.Properties.RowNames = {'dur', 'onset'};
end