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

% Sequences of stimulus blocks
p.stim_seq = [
    % CENTRAL~HACK, (original: LVF) 0 = fixation rest, 1=flickering checks
    0 1 0 0 0 1 0 0 0 1 0 0 0 1 0;

    % CENTRAL (original: RVF)
    0 0 0 1 0 0 0 1 0 0 0 1 0 0 0
];		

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
mid_cmap_idx = ceil((ncolors)/2)-1;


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

% s.fixRadius_in_degree = .25;
% s.fixRadius_in_pixels = round([1/3 2/3 1]*s.fixRadius_in_degree*d.pixPerDeg);
% s.fixSize = [max(s.fixRadius_in_pixels) max(s.fixRadius_in_pixels)]*2;	%image size, width, height
% s.fixLoc = round([(d.windowRect(3:4)-s.fixSize)]/2);	% fixation point at center of screen;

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
    mpimagelist = [];	% index of pointer to images
    for n = 1:s.numImages
        img = MakeRandomChecks(s.width_in_pixels,s.width_in_pixels,s.checksize, -1, 1);
        img = img.*mask1;		% make Gaussian masked grating
        img = round(img*(ncolors-1)/2 + (ncolors-1)/2);	% adjust range to meanlum-amp to meanlum+amp
        mpimagelist(n,1) = Screen('MakeTexture', windowID, img);
    end

    % Create fixation bounding box and texture at given pixel size
    [fixBb, fixTexture] = createFixation(windowID, fixRadPix, 3, 2);


    %% START EXPERIMENT
    p.block_switch_times = [0 p.block_dur * (1:p.nblocks)];	% when to switch between block types (starting at time 0)
    stimPerMovie = floor(p.block_dur/(s.onDur+s.offDur));
    p.trial_switch_times = [0 (1:stimPerMovie)*(s.onDur+s.offDur)]; % when to switch between block types (starting at time 0)

    p.lvf_list = zeros(stimPerMovie, p.nblocks);	% list of LVF images to be shown in each stimulus block
    p.rvf_list = zeros(stimPerMovie, p.nblocks);	% list of RVF images to be shown in each stimulus block
    p.task_list = zeros(stimPerMovie, p.nblocks);	%
    p.probe_Trange = [2, 8]; % time interval between probes

    % Loop through each sequence?
    for i = 1:length(p.stim_seq)
        if p.stim_seq(i)
            a = rand(stimPerMovie,1)*(p.probe_Trange(2)-p.probe_Trange(1)) + p.probe_Trange(1);	% random intervals between probes
            a = round(cumsum(a) / s.onOffDur); % when to present probe`, by image number in movie
            a = a(a<stimPerMovie);
            p.task_list(a,i) = 1;	% present probe for these images in the movielist

            p.lvf_list(:,i) = randSamp([1:s.numImages], stimPerMovie, 'n');	% select random sequence of images
        end
    end

    % Initialise response arrays per block
    resp.rt = zeros(stimPerMovie, p.nblocks);	%  response time on each block
    resp.key = zeros(stimPerMovie, p.nblocks);	%  response key (1 or 2) on each block


    % Start Experiment: prepare presentation screen, color table, and clear
    %% WAIT FOR TRIGGER AND PRESENT TEXT ON SCREEN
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

    Screen('DrawTexture', windowID, fixTexture, [], fixBb);
    flip_time_stamp = Screen('Flip', windowID);% draw fixation point
    T.start_time = flip_time_stamp;
    for i = 1:length(p.stim_seq) %% i = block

        % If in a stimulus block
        if p.stim_seq(i)

            keyboard_response_detected = 0;
            for n = 1:stimPerMovie
                if n == 1

                    if p.task_list(n,i)
                        Screen('DrawTexture', windowID, fixTexture, [], fixBb); % draw fixation point
                        flip_time_stamp = Screen('Flip', windowID);

                    elseif p.task_list(n,i) == 0

                        if p.lvf_list(n,i)
                            Screen('DrawTextures', windowID, [mpimagelist(p.lvf_list(n,i),1) fixTexture], [], [rect; fixBb]');	% draw central image
                            flip_time_stamp = Screen('Flip', windowID);
                        end
                    end

                    T.start_block(i) = flip_time_stamp - T.start_time;

                elseif n > 1
                    flip_time_stamp = Screen('Flip', windowID);
                    %                 T.stim_dur(i,n-1) = flip_time_stamp- T.stim_dur(i,n-1); %%DEBUG
                end

                T.start_trial(i,n) = flip_time_stamp - T.start_time - T.start_block(i);

                % prepare the next video page
                if n < stimPerMovie
                    if p.task_list(n,i)

                        Screen('DrawTexture', windowID, fixTexture); % draw fixation point

                    elseif p.task_list(n,i) == 0

                        if p.lvf_list(n+1,i)
                            Screen('DrawTextures', windowID, [mpimagelist(p.lvf_list(n+1,i),1) fixTexture], [], [rect; fixBb]');	% draw central image
                        end

                        if p.rvf_list(n+1,i)
                            Screen('DrawTextures', windowID, [mpimagelist(p.rvf_list(n+1,i),1) fixTexture], [], [rect; fixBb]');	% draw central image
                        end
                    end

                elseif n == stimPerMovie
                    Screen('DrawTexture', windowID, fixTexture); % draw fixation point
                end %end prep next screen

                %             T.stim_dur(i,n) = flip_time_stamp; %%DEBUG

                FlushEvents('keyDown');

                while GetSecs -p.block_switch_times(i)-T.start_time < s.onOffDur*(n-1) + s.onDur - half_flip_interval	% wait for end of time for given stimulus
                    if Windows
                        [keyIsDown, secs, keyCode] = KbCheck;
                        if (keyIsDown && keyboard_response_detected == 0)
                            key = KbName(keyCode);
                            if ~iscell(key(1))
                                if (key(1) == '1')
                                    resp.rt(n,i) =  secs-T.start_time;	% record time of keypress
                                    resp.key(n,i) = str2num(key(1));
                                    keyboard_response_detected = 1;
                                elseif key == KbName(EscCode), error('Experiment aborted by user.');
                                end
                            end
                        elseif (~keyIsDown && keyboard_response_detected == 1)
                            keyboard_response_detected = 0;
                        end
                    end
                    if ~Windows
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
                            FlushEvents('keyDown');		% discard all characters from the Event Manager queue
                        end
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
    probetimes = find(p.task_list(:,n)>0) * s.onOffDur - s.onOffDur;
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
