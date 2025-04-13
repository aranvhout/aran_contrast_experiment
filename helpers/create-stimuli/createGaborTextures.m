function [stimTextures] = createGaborTextures(windowID, gabor, s, frametimes)

    % Intialise stimTextures
    nFrames = length(frametimes);
    stimTextures = zeros(1, nFrames); % Preallocate the stimTextures array
    
    % Iterate through each frame and create a texture for it
    % Range [-1, 1] rather than [0, 1] is good because we want counterphasing.
    % Contrast changing by frame? drifting?
    for frameIdx = 1 : nFrames
        % Generate the contrast
        contrast = sin((2*pi) * frametimes(frameIdx) * s.stimContrastModulation); 
        currentStim = gabor * s.stimAmplitude * contrast + s.stimMeanBrightness;
        stimTextures(frameIdx) = Screen('MakeTexture', windowID, currentStim);
    end
    
    end