% Modified version of runMatch.m that runs a single practice trial
function continuePractice = runPracticeTrial(configs, stim, showIntro)
arguments
    configs cell;                                           % Cell array of configurations
    stim struct;                                            % Struct of preinitialised stimuli
    showIntro (1,1) logical = true
end

%% Set up parameters
[g, d, t, s, pix, k] = configs{:}; % Unpack parameters
windowID = d.windowID;  % Get the window ID from the parameters

% Initialise keyhandler
keyhandler = KeyHandler(k.quit);

% Generate the relative times of each frame of the stimulus display (used when generating textures)
% Note that stimFrametimes includes the predicted offset time (which should not be rendered)
[relStimFrametimes, nStimFrames] = getRelativeFrames(t.durStim, d.framerate);

% Initialise ResponseHandlers and tables to store response information efficiently across trials
rHandler = ResponseHandler("practice", g.nResponseRows, k, k.left, k.right);


%% Display initial experiment screen
% Draw fixation and flip
textY = d.windowRect(4)/2 + (0.1*d.windowRect(4));
feedbackY = d.windowRect(4)/2 + (0.2*d.windowRect(4));
if showIntro
    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB, s.introStimOrientation);
    Screen('Flip', windowID);

    % Now we draw the rest of the intro screen
    DrawFormattedText(windowID, 'Press a response key to begin', 'center', textY, 0);
    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
    Screen('Flip', windowID);

    % Handle second wait until trigger
    keyhandler = keyhandler.update(true);  % update before new waits to reset any held down keys
    while true
        keyhandler = keyhandler.update(); % Reset so we need a new keypress
        if (keyhandler.downThisFrame(k.left) || keyhandler.downThisFrame(k.right)); break; end
    end
end
sessionStart = GetSecs();

% Flip the initial fixation screen (displays once per run)
Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
Screen('Flip', windowID);


%% Start single trial (so don't need a loop)
% Randomly generate stim orientation and phase
tr.stimOrientation = randi([0,179]);
tr.stimPhase = 2*pi * rand();
tr.initialResponseVal = randi([0, 179]);
tr.trialOnset = (sessionStart + t.durPreFix)';
tr.responseOnset = tr.trialOnset + t.durStim + t.durDelay;

tr.responseOffset = tr.responseOnset + t.durResp;
tr.responseDimOnset = tr.responseOffset + t.onsetRespDim;

% Prepare the stimulus textures that will be needed during the current trial in the inter-trial interval
% Note we exclude offset frame when calling createTextures
stimImage = stim.gabor.imageFromMask(pix.stimSpatialFrequency, tr.stimOrientation, tr.stimPhase);
stimTextures = stim.gabor.createTextures(windowID, stimImage, relStimFrametimes(1:end-1), s.stimContrast, g.bgColor, s.stimContrastModulation);

% Initialise response handlers
rHandler = rHandler.startResponse(1, tr.responseOnset, tr.initialResponseVal);

%% Present pre-stimulus flash cue
% t.onsetCue is negative, so we're still within the previous inter-trial-interval at this point
Screen('DrawTexture', windowID, stim.flash.texture, [], stim.fix.BB);
Screen('Flip', windowID, tr.trialOnset + t.onsetFlash);

Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
Screen('Flip', windowID, tr.trialOnset + t.onsetFlash + t.durFlash);
    
    
%% Present stimulus
firstFlip = true;
for frameIdx = 1: nStimFrames
    handleQuit(k.quit);
    Screen('DrawTexture', windowID, stimTextures(frameIdx));
    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);

    if firstFlip
        stimOnsetTime = Screen('Flip', windowID, tr.trialOnset);
        absStimFrametimes = stimOnsetTime + relStimFrametimes;
        firstFlip = false;
    else
        Screen('Flip', windowID, absStimFrametimes(frameIdx));
    end
end
Screen('Close', stimTextures); % Close stimulus texture to clear up RAM
    
    
%% Fixation
% Prepare fixation dot
Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
Screen('Flip', windowID, absStimFrametimes(end));


%% Orientation response 
% Initial flip one frame before response onset to record timing
orientation = tr.initialResponseVal;  % Initialise in case response time set to 0
Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
tPreviousFlip = Screen('Flip', windowID, tr.responseOnset - 1/d.framerate);
    
% Main while loop (once per frame) to get responses
while (tPreviousFlip + 1/d.framerate) < tr.responseOffset
    tNextFlip = tPreviousFlip + 1/d.framerate;
    [rHandler, orientation] = rHandler.updateResponse(); % Update the response handler object, and handle quit

    % Calculate contrast and draw texture
    contrast = max(0, 1 - max(0,(tNextFlip - tr.responseDimOnset)) / (tr.responseOffset - tr.responseDimOnset));
    Screen('DrawTexture', windowID, stim.resp.texture, [], stim.resp.BB, orientation, [], contrast);
    Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);

    % Flip screen and check how far we are from the predicted flip time (tNextFlip)
    tPreviousFlip = Screen('Flip', windowID);
end
        
% Record the final response
% If key was still pressed down, record response timeout
tr.respOrientation = orientation;

% Also calculate the behavioural error to use for feedback
tr.behavioralError = circOriDistance(tr.stimOrientation, tr.respOrientation);


%% Show feedback immediately using green overlay

Screen('DrawTexture', windowID, stim.resp.texture, [], stim.resp.BB, tr.respOrientation);
Screen('DrawTexture', windowID, stim.resp.feedbackTexture, [], stim.resp.BB, tr.stimOrientation, [], [], [s.corrFeedbackColor]);
Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
Screen('Flip', windowID);

% Get any response key
continuePractice = true;

% Small wait in case they were still trying to respond
WaitSecs(0.5);
Screen('DrawTexture', windowID, stim.resp.texture, [], stim.resp.BB, tr.respOrientation);
Screen('DrawTexture', windowID, stim.resp.feedbackTexture, [], stim.resp.BB, tr.stimOrientation, [], [], [s.corrFeedbackColor]);
Screen('DrawTexture', windowID, stim.fix.texture, [], stim.fix.BB);
DrawFormattedText(windowID, 'Press "c" to begin the main task\nResponse key to keep practicing', 'center', feedbackY, 0);
Screen('Flip', windowID);

keyhandler = keyhandler.update(true);
while true
    keyhandler = keyhandler.update(); % Reset so we need a new keypress
    if keyhandler.downThisFrame(k.continue); continuePractice = false; return; end
    if (keyhandler.downThisFrame(k.left) || keyhandler.downThisFrame(k.right)); return; end
end


end