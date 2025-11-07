function runFunctionalLocaliser(v)
arguments 
    v.stimuli struct
    v.windowID (1,1) double
    v.pixelsPerDegree (1,1)
    v.responseKey (1,1) double
    v.quitKeyCode (1,1) double
    v.triggerKeyCode (1,1) = nan
    v.savePath (1,1) string = ""
end
% Task:
%   Checkerboard stimulus will be displayed. Press `responseKey` button whenever it flashes off.
%
% Stimulus parameters (hardcoded):
%   Block length: 12s    
%   Flicker rate: 10Hz (duration of each frame)
%   Check size: 1 cpd
%   Number of blocks: 10
%   Total duration = ??
%   Number of distinct 'frames': 10, alternated randomly without replacement (repeated only after all have been presented).
%
% Created by Frank Tong on July 25, 2006
% Modified for OSx on July 13, 2007, by Janneke Jehee
% Reappropriated for Donders by RB on March 12, 2012
% Streamlined for use within a bigger experiment by Rio Raimundo, 25.09.2025

% If triggerKeyCode not given, use responseKey
if isnan(v.triggerKeyCode); v.triggerKeyCode = v.responseKey; end

% Unpack desired stimuli from struct of stimulus objects
gaborMask = v.stimuli.gabor.opacityMask;
fixTexture = v.stimuli.fix.texture;
fixBb = v.stimuli.fix.BB;


%% DEFINE PARAMETERS
% Experimental Conditions and Block Times
% 0 is blank, 1 is stimulus presentation
p.block_dur = 12;	% duration of each stimulus period (seconds)
p.stim_seq = [
    0 1 0 1 0 1 0 1 0 1 0 1 0 1 0;
];		
p.nblocks = length(p.stim_seq);			% number of blocks per expt

% Initialise random seed (should already be set but I guess we can save it)
% TODO figure out if we should keep this; random seed is already set in the experiment itself. 
% TODO figure out how random seeds work more generally -> probably generate a new one for every block! Consider where randomness is used -> is it all in block? Manage these better
rng('shuffle', 'twister');
p.randseed = rng().Seed; % stores the current state of the rand number generator

% Stimulus Parameters for hemifield Gabor gratings
% Define the size of the checkerboard elements
s.numImages = 10;	% number of random check images to make
s.checksize_cpd = 1;
s.checksize = round(v.pixelsPerDegree/(2*s.checksize_cpd));

% Define stimulus durations
s.duration = 0.10;		% duration that stimulus is on for each presentation
s.sizePix = size(gaborMask, 1);     % size of stimulus in pixels (assumed square)


% when to switch between block types (starting at time 0)
p.blockStartTimes = [0 p.block_dur * (1:p.nblocks)];	

% How many frames to show in each block (stimulus presentation)
nFramesPerBlock = floor(p.block_dur/(s.duration));
p.trial_switch_times = [0 (1:nFramesPerBlock)*(s.duration)]; % when to switch between block types (starting at time 0)

% List of images to be shown in each stimulus block
p.frameIdxs = zeros(nFramesPerBlock, p.nblocks);
p.probeIdxs = zeros(nFramesPerBlock, p.nblocks);

% Info about probes
p.probe_Trange = [2, 8]; % time interval between probes


%% Define set of checkerboard frames which can be displayed
ncolors = 255;
framesList = NaN(s.numImages, 1);	% index of pointer to images
for n = 1:s.numImages
    % Create the (square) checkerboard
    img = createChecks(s.sizePix, s.sizePix, s.checksize, -1, 1);

    % Mask it based on the stimulus mask
    img = img.*gaborMask;

    % Scale it to have a mean of gray and an intensity of 255 (black and white)
    img = round(img*(ncolors-1)/2 + (ncolors-1)/2);

    % Save integer pointer in framesList
    framesList(n,1) = Screen('MakeTexture', v.windowID, img);
end


%% START EXPERIMENT
%Loop through each sequence and initialise the stimuli and probes
for blockN = 1:length(p.stim_seq)
    % Skip no-stim blocks
    if ~p.stim_seq(blockN); continue; end
    
    % Populate all frames for this block with idxs corresponding to images
    % Use no replacement so that all images are shown once before any are repeated
    % TODO CHECK THIS WORKS AS INTENDED
    randlist = zeros(nFramesPerBlock, 1);
	nSets = ceil(nFramesPerBlock / s.numImages);  % number of sets of stimuli

    % Iterate through each set of unique images, shuffle and append
	for setN = 1:nSets
		setIdxs = (setN-1)*(s.numImages) + 1 : (setN*s.numImages);
		[~, ord] = sort(rand(1,s.numImages));
		randlist(setIdxs,:) = framesList(ord, :);
	end
    p.frameIdxs(:, blockN) = randlist;
    
    % Randomly select times to present probes
    randIntervals = rand(nFramesPerBlock,1) * diff(p.probe_Trange) + p.probe_Trange(1);
    probeFrameIdxs = round(cumsum(randIntervals) / s.duration);  % convert to frame indices
    probeFrameIdxs = probeFrameIdxs(probeFrameIdxs < nFramesPerBlock); % remove out-of-bounds frames
    p.probeIdxs(probeFrameIdxs, blockN) = 1;  
end

% Initialise response arrays per block
resp.rt = zeros(nFramesPerBlock, p.nblocks);	%  response time on each block


%% WAIT FOR TRIGGER AND PRESENT TEXT ON SCREEN
% Add text in upper left corner about waiting for trigger
Screen(v.windowID,'TextSize',14);
Screen(v.windowID,'TextStyle', 1);
txt = 'Waiting for trigger to begin';
txtloc = [50 50];
Screen('DrawText',v.windowID, txt, txtloc(1), txtloc(2), 255);

% Draw texture and flip screen
Screen('DrawTexture', v.windowID, fixTexture, [], fixBb);
Screen('Flip', v.windowID);% draw text message, reader for exp't

% Get half frame interval
halfFlipInterval = 0.5*Screen('GetFlipInterval', v.windowID); % Create value in seconds that is half the frame period.

% Wait for the trigger
% TODO fix this
while true
    [~, ~, key] = getKey();
    if (isscalar(key) && key == v.triggerKeyCode); break; end
    WaitSecs(0.01);
end
fprintf('Trigger received, starting experiment...\n')

% Draw initial fixation and flip screen
Screen('DrawTexture', v.windowID, fixTexture, [], fixBb);
flipTimeStamp = Screen('Flip', v.windowID);
T.start_time = flipTimeStamp;


% Iterate through all blocks and display stimuli
for blockN = 1:length(p.stim_seq)
    % If in a stimulus block
    if p.stim_seq(blockN)
        for n = 1:nFramesPerBlock

            % Draw image if not a probe
            if ~p.probeIdxs(n,blockN)
                Screen('DrawTexture', v.windowID, framesList(p.frameIdxs(n,blockN),1));
            end

            % Draw fixation
            Screen('DrawTexture', v.windowID, fixTexture, [], fixBb);

            % Flip screen and record time
            flipTimeStamp = Screen('Flip', v.windowID);
            if n == 1; T.startBlock(blockN) = flipTimeStamp - T.start_time; end
            T.start_trial(blockN,n) = flipTimeStamp - T.start_time - T.startBlock(blockN);

            
            % Record all frames when key is down
            % Only do this for first half of frame for timing reasons
            while GetSecs -p.blockStartTimes(blockN)-T.start_time < s.duration*(n-1) + s.duration - halfFlipInterval
                [~, ~, keys] = getKey();
                handleQuit(v.quitKeyCode, keys);
                if isscalar(keys) && keys == v.responseKey; resp.rt(n, blockN) = 1; end
                WaitSecs(0.001);
            end
        end

    % If in a break block
    else
        Screen('DrawTexture', v.windowID, fixTexture, [], fixBb);
        flipTimeStamp = Screen('Flip', v.windowID);
        T.startBlock(blockN) = flipTimeStamp - T.start_time;

        % Wait until end of block, allowing quits
        while (GetSecs - T.start_time) < (p.blockStartTimes(blockN+1)- halfFlipInterval)
            handleQuit(v.quitKeyCode);
            WaitSecs(0.001);
        end
    end
end

% Flip empty and load timestamps
flipTimeStamp = Screen('Flip', v.windowID);
T.end_time = flipTimeStamp;
T.expt_duration = T.end_time - T.start_time;


%% Save the data
if ~isempty(v.savePath); save(v.savePath, 'resp', 'p', 'T', 's'); end


%% Print table giving basic feedback
probesPerBlock = sum(p.probeIdxs, 1);
respsPerBlock = sum(diff(resp.rt) == 1);  % how many contiguous blocks of keydown
disp(table((1:size(resp.rt,2))', probesPerBlock', respsPerBlock', ...
    'VariableNames', {'Block','NumProbes','NumRespBlocks'}))

end

% HELPER FUNCTIONS
function [img] = createChecks(ih,iw,checksize,color1,color2,r1,r2,bcolor)
% [img] = createChecks(ih,iw,checksize,color1,color2,r1,r2,bcolor)
%
% Function makes a pattern of random checks in a rectangular, circular or annulus aperature.
% ih = image height, iw = image width (in pixels)
% checksize = width of checks (pixels)
% color1, color2 = color of checks
% r1 and r2 = inner and outer radii of annulus (r1=0 makes circle), 
% if r1,r2 not specified, program makes rectangle 
% bcolor = background color (default = (color1 + color2)/2)

% Created on 2006/07/24 by Frank Tong
% based partly on function MakeChecks by FT

checksize = round(checksize);	% line added on 2002/07/24 to eliminate non-integer indices
temp_iw = ceil(iw/checksize);
temp_ih = ceil(ih/checksize); 

img = rand(temp_ih, temp_iw);
med = median(img(:));
img(img<=med) = color1;
img(img>med) = color2;

img = kron(img,ones(checksize));											% magnify to given checksize

crop = [round((size(img,1)-ih)/2), round((size(img,2)-iw)/2)];				% crop edges of img to desired size (ih x iw)
img = img(1+crop(1):ih+crop(1),1+crop(2):iw+crop(2));						
% img = img*(color1-color2)+color2;											% replace with color1 and color2


if nargin > 6
	if nargin < 8; bcolor = round((color1+color2)/2); end		% bcolor = mean intensity if not specified
	[X,Y] = meshgrid(1:iw,1:ih);								% specify range of grid (or image size)
	eccen=sqrt((X-(iw+1)/2).^2+(Y-(ih+1)/2).^2); 				% calculate eccentricity map of grid (relative to center, units= pixels)
	img(eccen < r1 | eccen > r2) = bcolor;						% fill regions outside r1 and r2 (annulus) with background color	
end
end
