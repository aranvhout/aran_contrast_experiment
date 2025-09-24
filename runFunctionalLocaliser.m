%%%90 TRs%%% - True dat (verified by RB on 12/03/2012)

function runFunctionalLocaliser(d, fixRadPix)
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

% Initialise variables
windowID = d.windowID;

EscCode = 41;
Windows = false;


%% Initialise experimental parameters
% Experimental Conditions and Block Times
p.block_dur = 12;	% duration of each stimulus period (seconds)
% On off sequence, starting with off
p.stim_seq = [
    0 1 0 1 0 1 0 1 0 1 0 1 0 1 0;
];	

% TODO change back
p.stim_seq = [
    1 1 0 1 0 1 0 1 0 1 0 1 0 1 0;
];	
p.nblocks = length(p.stim_seq);			% number of blocks per expt

p.trialsPerBlock = 1;
resp.rt = zeros(p.trialsPerBlock, p.nblocks);
resp.key = zeros(p.trialsPerBlock, p.nblocks);

% Initialise random seed (should already be set but I guess we can save it)
rng('shuffle', 'twister');
p.randseed = rng().Seed; % stores the current state of the rand number generator

% Define colors
ncolors = 255;


%% DEFINE STIMULUS PARAMETERS FOR HEMIFIELD GABOR GRATINGS
% Stimulus Parameters for hemifield Gabor gratings
s.size_in_degree = 15; % outer radius = 7.5 deg
s.width_in_pixels = round(s.size_in_degree*d.pixPerDeg); %width of rect stim
s.size_in_pixels = [s.width_in_pixels s.width_in_pixels];	% width, height of stimulus
s.radius = round(s.width_in_pixels/2);

s.loc = [(round((d.windowRect(3) -s.size_in_pixels(1))/2)), round((d.windowRect(4)-s.size_in_pixels(2))/2)];

s.checksize_cpd = 1;
s.checksize = round(d.pixPerDeg/(2*s.checksize_cpd));

s.gauss_center_in_degree = 1.5;
s.gauss_center = s.gauss_center_in_degree*d.pixPerDeg;
s.gauss_sd = round(s.width_in_pixels/4);
s.start_linear_decay_in_degree = .5;
s.start_linear_decay = round(s.start_linear_decay_in_degree*d.pixPerDeg);
s.gauss_thresh = round(s.width_in_pixels/2);
s.numImages = 10;	% number of random check images to make

s.onDur = 0.10;		% duration that stimulus is on for each presentation
s.offDur = 0;		% duration between each stimulus presentation
s.onOffDur = s.onDur + s.offDur;


%% INITIALISE MONITORS
try
    rect = [s.loc, s.loc + s.size_in_pixels];

    % Create mask
    mask1 = makeLinearMaskCircleAnn(s.width_in_pixels,s.width_in_pixels, s.gauss_center, s.start_linear_decay, s.gauss_thresh); %create mask

    % Create images
    % Images are stored in mpimagelist which is a bit crazy
    mpimagelist = nan(s.numImages);	% index of pointer to images
    for n = 1:s.numImages
        img = MakeRandomChecks(s.width_in_pixels,s.width_in_pixels,s.checksize, -1, 1);
        img = img.*mask1;		% make Gaussian masked grating
        img = round(img*(ncolors-1)/2 + (ncolors-1)/2);	% adjust range to meanlum-amp to meanlum+amp
        mpimagelist(n,1) = Screen('MakeTexture', windowID, img);
    end

    % Create fixation bounding box and texture at given pixel size
    [fixBb, fixTexture] = createFixation(windowID, fixRadPix, 3, 2);


    %% START EXPERIMENT
    % TODO figure out how the blinks are calculated
    p.block_switch_times = [0 p.block_dur * (1:p.nblocks)];	% when to switch between block types (starting at time 0)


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
    resp.key = zeros(nFramesPerBlock, p.nblocks);	%  response key (1 or 2) on each block


    %% WAIT FOR TRIGGER AND PRESENT TEXT ON SCREEN
    % Start Experiment: prepare presentation screen, color table, and clear
    Screen(windowID,'TextSize',14);
    Screen(windowID,'TextStyle',[1]);
    txt = 'Waiting for trigger to begin';		% draw text message, reader for exp't
    txtloc = [50 50];
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    Screen('DrawText',windowID,txt,txtloc(1), txtloc(2), 255); %add text to fixation point
    Screen('Flip', windowID);% draw text message, reader for exp't

    half_flip_interval = 0.5*Screen('GetFlipInterval',windowID); % Create value in seconds that is half the frame period.


    % Wait for the trigger
    % TODO fix this
    while true
        [keyIsDown, ~, key] = getKey();
        if isscalar(key); disp(key); end
        if (isscalar(key) && key == 15); break; end

        % FOR NOW JUST GET ANY KEY
        if (isscalar(key)); break; end
        WaitSecs(0.1);
    end
    fprintf('Tigger received, starting experiment...\n')

    % Draw initial fixation and flip screen
    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    T.start_time = Screen('Flip', windowID);
    
    % Iterate through all blocks and display stimuli
    for i = 1:length(p.stim_seq)
        % If in a stimulus block
        if p.stim_seq(i)
            keyboard_response_detected = 0;
            for n = 1:nFramesPerBlock
                % Record start of each block
                if n == 1; T.start_block(i) = flip_time_stamp - T.start_time; end

                % Draw fixation
                Screen('DrawTexture', windowID, fixTexture, [], fixBb);

                % If NOT a probe, draw the stimulus image
                if p.probeIdxs(n,i) == 0
                    Screen('DrawTexture', windowID, mpimagelist(p.frameIdxs(n,i),1), [], rect);
                end
                    
                Screen('Flip', windowID);
                T.startFrame(i,n) = flip_time_stamp - T.start_time - T.start_block(i);


                
                % Get responses during the stimulus presentation
                FlushEvents('keyDown');
                while (GetSecs - p.block_switch_times(i) - T.start_time) < (s.onOffDur*(n-1) + s.onDur - half_flip_interval)	% wait for end of time for given stimulus
                    [keyIsDown, secs, keyCode] = KbCheck;
                    if (keyIsDown && keyboard_response_detected == 0)
                        key = KbName(keyCode);
                        if ~iscell(key(1))
                            if (key(1) == '1')
                                resp.rt(n,i) =  secs-T.start_time;	% record time of keypress
                                resp.key(n,i) = str2num(key(1));
                                keyboard_response_detected = 1;
                            elseif key(1) == KbName(EscCode), error('Experiment aborted by user.');
                            end
                        end
                        FlushEvents('keyDown');
                    end

                end %while
            end %n = 1:stimPerMovie

            flip_time_stamp = Screen('Flip', windowID); % n==stimPerMovie, draw fixation

        else	% otherwise, a fixation rest period
            Screen('DrawTexture', windowID, fixTexture); % draw fixation point
            flip_time_stamp = Screen('Flip', windowID);

            T.start_block(i) = flip_time_stamp - T.start_time;
            while (GetSecs - T.start_time < p.block_switch_times(i+1)- half_flip_interval)
                WaitSecs(0.001);
            end
            FlushEvents('keyDown');		% discard 5all characters from the Event Manager queue
        end
    end

    flip_time_stamp = Screen('Flip', windowID);
    T.end_time = flip_time_stamp;


    % close presentation screen
    Screen('LoadCLUT', windowID, hardwareclut);
    Screen('CloseAll');
    ShowCursor;


    disp('Experiment done');
    T.expt_duration = T.end_time - T.start_time;
    disp(['Expt duration: ' num2str([T.expt_duration]) ' secs']);

catch
    %this "catch" section executes in case of an error in the "try" section
    %above.  Importantly, it closes the onscreen window if its open.
    %    Screen('LoadCLUT', wptr, hardwareclut);
    Priority(0);
    Screen('CloseAll');
    ShowCursor;
    psychrethrow(psychlasterror);
end %try..catch..


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Safe Save Data File
% varNames = ['p s T resp info.calib_file d.windowRect subName theDate ']; 	% list of variables to save
SaveDataFile;	% script saves all variables in datafile, prepends "TEMP" to filename if file already exists

% Code to analyze behavorial performance, detection of probes in movielist
numProbes = 0;
numResp = 0;
numHits = 0;
numFA = 0;
% numCorr = sum(resp.key(temp)==p.task_list(p.task_list>0)); 	% number of correct responses
rtWin = [0.25 1.25];	% window for analyzing RT data

for n = 1:p.nblocks
    probetimes = find(p.probeIdxs(:,n)>0) * s.onOffDur - s.onOffDur;
    resptimes = resp.rt(resp.rt(:,n)>0,n) - T.start_block(n);
    numResp = numResp + length(resptimes);
    numProbes = numProbes + length(probetimes);

    for n2 = 1:length(probetimes)
        boolean = resptimes > probetimes(n2) + rtWin(1) ....
            & 	resptimes < probetimes(n2) + rtWin(2);
        if sum(boolean) > 0
            numHits = numHits + 1;
        end
    end
end

numFA = numResp - numHits;
propHits = numHits/numProbes;
propFA = numFA/numProbes;

disp(['Number of correct responses = ' num2str(numHits) '/' num2str(numProbes) ]);
disp(['Number of false alarms = ' num2str(numFA) '/' num2str(numProbes) ]);
disp(['Percent correct (Hits - FA) = ' num2str(round((propHits-propFA)*100)) '%']);


%%%%%%%%
% T.start_block
% p.block_switch_times
% fprintf('Mean difference between ideal and actual block start times: %0.6f\n',mean(T.start_block(2:2:end)-p.block_switch_times(2:2:end-1)));
% fprintf('Standard deviation of those differences:                    %0.6f\n',std(T.start_block(2:2:end)-p.block_switch_times(2:2:end-1)));

% mean(T.start_trial(2:2:end,:))-p.trial_switch_times(1:end-1) %check this
% std(T.start_trial(2:2:end,:))-p.trial_switch_times(1:end-1)
