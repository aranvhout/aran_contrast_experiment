%%%90 TRs%%% - True dat (verified by RB on 12/03/2012)

function runFunctionalLocaliser(d, fixRadPix, responseKey, saveFile)
% roiRD_FT: Flickering Random-Dot Localizer program
% Protocol:  First fix 12s, alternating randomChecks presented in LVF and RVF (12-s, 10blocks/cond) , Last fix 12s
% Duration = 300 s (5 min 0 sec) or 150 acq (TR=2)
%
% Stimulus Conditions: Flickering random checks presented in left or right
% visual field
% Task: press button 1 whenever flickering`` checks briefly disappear.
%
% Stimulus parameters:
%		Flicker rate: 10 Hz
%
%	Stimulus window: regular or Gaussian-blurred window
%	Stimulus size = 1.5-7.5 deg for regular window
%		(inset by 1 deg compared to orientation stimulus in reg window of 1-9 deg radius)
%		By selecting a smaller retinotopic ROI, can minimize edge effects
%
%
% Created by Frank Tong on July 25, 2006, modified for OSx on July 13, 2007, by Janneke Jehee
% (And reappropriated for Donders by RB on March 12, 2012)

% TODO allow quitting

% Initialise variables
windowID = d.windowID;

%% DEFINE PARAMETERS
% Experimental Conditions and Block Times
p.block_dur = 4;	% duration of each stimulus period (seconds)
% On off sequence, starting with off
p.stim_seq = [
    0 1 0 1 0 1 0 1 0 1 0 1 0 1 0;
];	
p.stim_seq = [
    0 1;
];	
p.nblocks = length(p.stim_seq);			% number of blocks per expt

% Initialise random seed (should already be set but I guess we can save it)
rng('shuffle', 'twister');
p.randseed = rng().Seed; % stores the current state of the rand number generator


% Stimulus Parameters for hemifield Gabor gratings
s.sizeDeg = 15;
s.sizePix = round(s.sizeDeg*d.pixPerDeg); %width of rect stim
s.dimPix = [s.sizePix s.sizePix];	% width, height of stimulus
s.loc = [(round((d.windowRect(3) -s.dimPix(1))/2)), round((d.windowRect(4)-s.dimPix(2))/2)];

% Define cycles per degree?
s.checksize_cpd = 1;
s.checksize = round(d.pixPerDeg/(2*s.checksize_cpd));

s.gauss_center_in_degree = 1.5;
s.gauss_center = s.gauss_center_in_degree*d.pixPerDeg;
s.start_linear_decay_in_degree = .5;
s.start_linear_decay = round(s.start_linear_decay_in_degree*d.pixPerDeg);
s.gauss_thresh = round(s.sizePix/2);
s.numImages = 10;	% number of random check images to make

% Define stimulus durations
s.onDur = 0.10;		% duration that stimulus is on for each presentation
s.offDur = 0;		% duration between each stimulus presentation
s.onOffDur = s.onDur + s.offDur;


%% INITIALISE MONITORS
rect = [s.loc, s.loc + s.dimPix];

% Create mask
mask1 = makeLinearMaskCircleAnn(s.sizePix,s.sizePix, s.gauss_center, s.start_linear_decay, s.gauss_thresh); %create mask

mask2 = GaborHandler(s.sizePix/2, s.start_linear_decay, s.gauss_thresh)

% Create images
% Images are stored in mpimagelist which is a bit crazy
ncolors = 255;
mpimagelist = nan(s.numImages);	% index of pointer to images
for n = 1:s.numImages
    img = MakeRandomChecks(s.sizePix,s.sizePix,s.checksize, -1, 1);
    img = img.*mask1;		% make Gaussian masked grating
    img = round(img*(ncolors-1)/2 + (ncolors-1)/2);	% adjust range to meanlum-amp to meanlum+amp
    mpimagelist(n,1) = Screen('MakeTexture', windowID, img);
end

% Create fixation bounding box and texture at given pixel size
[fixBb, fixTexture] = createFixation(windowID, fixRadPix, 3, 2);


%% START EXPERIMENT
% when to switch between block types (starting at time 0)
p.block_switch_times = [0 p.block_dur * (1:p.nblocks)];	

% How many frames to show in each block (stimulus presentation)
nFramesPerBlock = floor(p.block_dur/(s.onDur+s.offDur));
p.trial_switch_times = [0 (1:nFramesPerBlock)*(s.onDur+s.offDur)]; % when to switch between block types (starting at time 0)

% List of images to be shown in each stimulus block
p.frameIdxs = zeros(nFramesPerBlock, p.nblocks);
p.probeIdxs = zeros(nFramesPerBlock, p.nblocks);

% Info about probes
p.probe_Trange = [2, 8]; % time interval between probes

%Loop through each sequence and initialise the stimuli and probes
for i = 1:length(p.stim_seq)
    % Skip no-stim blocks
    if ~p.stim_seq(i); continue; end
    
    % Populate all frames for this block with idxs corresponding to images
    % Use no replacement so that all images are shown once before any are repeated
    p.frameIdxs(:, i) = randSamp(1:s.numImages, nFramesPerBlock, 'n');
    
    % Randomly select times to present probes
    randIntervals = rand(nFramesPerBlock,1) * diff(p.probe_Trange) + p.probe_Trange(1);
    cumFrames = round(cumsum(randIntervals) / s.onOffDur);  % convert to frame numbers
    cumFrames = cumFrames(cumFrames < nFramesPerBlock); % remove out-of-bounds frames
    p.probeIdxs(cumFrames, i) = 1;  
end

% Initialise response arrays per block
resp.rt = zeros(nFramesPerBlock, p.nblocks);	%  response time on each block


%% WAIT FOR TRIGGER AND PRESENT TEXT ON SCREEN
% Start Experiment: prepare presentation screen, color table, and clear
Screen(windowID,'TextSize',14);
Screen(windowID,'TextStyle', 1);
txt = 'Waiting for trigger to begin';		% draw text message, reader for exp't
txtloc = [50 50];
Screen('DrawTexture', windowID, fixTexture, [], fixBb);
Screen('DrawText',windowID,txt,txtloc(1), txtloc(2), 255); %add text to fixation point
Screen('Flip', windowID);% draw text message, reader for exp't

half_flip_interval = 0.5*Screen('GetFlipInterval',windowID); % Create value in seconds that is half the frame period.

% Wait for the trigger
% TODO fix this
while true
    [~, ~, key] = getKey();
    if (isscalar(key) && key == 15); break; end

    % FOR NOW JUST GET ANY KEY
    if (isscalar(key)); break; end
    WaitSecs(0.1);
end
fprintf('Trigger received, starting experiment...\n')

% Draw initial fixation and flip screen
Screen('DrawTexture', windowID, fixTexture, [], fixBb);
flip_time_stamp = Screen('Flip', windowID);
T.start_time = flip_time_stamp;


% Iterate through all blocks and display stimuli
for i = 1:length(p.stim_seq)
    % If in a stimulus block
    if p.stim_seq(i)
        for n = 1:nFramesPerBlock

            % Draw image if not a probe
            if ~p.probeIdxs(n,i)
                Screen('DrawTexture', windowID, mpimagelist(p.frameIdxs(n,i),1), [], rect);
            end

            % Draw fixation
            Screen('DrawTexture', windowID, fixTexture, [], fixBb);

            % Flip screen and record time
            flip_time_stamp = Screen('Flip', windowID);
            if n == 1; T.start_block(i) = flip_time_stamp - T.start_time; end
            T.start_trial(i,n) = flip_time_stamp - T.start_time - T.start_block(i);

            
            % Record all frames when key is down
            % Only do this for first half of frame for timing reasons
            while GetSecs -p.block_switch_times(i)-T.start_time < s.onOffDur*(n-1) + s.onDur - half_flip_interval
                [~, ~, keys] = getKey();
                if isscalar(keys) && keys == responseKey; resp.rt(n, i) = 1; end
                WaitSecs(0.001);
            end
        end
    else
        Screen('DrawTexture', windowID, fixTexture, [], fixBb); % draw fixation point
        flip_time_stamp = Screen('Flip', windowID);
        T.start_block(i) = flip_time_stamp - T.start_time;

        while (GetSecs - T.start_time) < (p.block_switch_times(i+1)- half_flip_interval)
            WaitSecs(0.001);
        end
    end
end
flip_time_stamp = Screen('Flip', windowID);
T.end_time = flip_time_stamp;
T.expt_duration = T.end_time - T.start_time;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
if ~isempty(saveFile)
    save(saveFile, 'resp', 'p', 'T', 's', 'd');
end

%% Print table giving basic feedback
probesPerBlock = sum(p.probeIdxs, 1);
respsPerBlock = sum(diff(resp.rt) == 1);  % how many contiguous blocks of keydown
disp(table((1:size(resp.rt,2))', probesPerBlock', respsPerBlock', ...
    'VariableNames', {'Block','NumProbes','NumRespBlocks'}))

end