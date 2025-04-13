function [stimTextures] = generateStimTextures(windowID, stimImage, opacityMask, s, frametimes)

    % Intialise stimTextures
    nFrames = length(frametimes);
    stimTextures = zeros(1, nFrames); % Preallocate the stimTextures array
    
    % Not sure what this first step does
    stim = stimImage .* opacityMask;
    
    % Iterate through each frame and create a texture for it
    % Range [-1, 1] rather than [0, 1] is good because we want counterphasing. % contrast changing by frame? drifting?
    % Note that sine contrast is determined by Parameters.SineContrast.
    for frameIdx = 1 : nFrames
        % Generate the contrast
        contrast = sin((2*pi) * frametimes(frameIdx) * s.stimContrastModulation); 
        currentStim = stim * s.stimAmplitude * contrast + s.stimMeanBrightness;
        stimTextures(frameIdx) = Screen('MakeTexture', windowID, currentStim);
    end
    
    end