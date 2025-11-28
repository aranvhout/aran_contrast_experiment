function showInstructions()
% Load in helper packages from folders
addpath(genpath('helpers'))
beep off
close all

% Unload the settings variables from the config file
c = config();
[g, d, pix, k] = deal(c.g, c.d, c.pix, c.k);

% Assign screen settings and load the screen
[d.windowID, d.windowRect, d.hardwareCLUT] = loadScreen(d.screenNumber, d.CLUT, g.bgColor, g.displayFont, pix.textSize);

% Once the screen has been made, keep everything within a try loop and graceful quit on error
try
    % Display the initial instructions image
    if g.showInstructions
        img = imread(d.instrImgFilepath);
        tex = Screen('MakeTexture', d.windowID, img);
        Screen('DrawTexture', d.windowID, tex, [], Screen('Rect', d.windowID));
        Screen('Flip', d.windowID);

        while true
            [~, ~, key] = getKey();
            try handleQuit(k.quit, key); catch expError; gracefulQuit(d, [], expError); end
        end
    end
    % Catch errors and gracefully quit
    catch expError
        gracefulQuit(d, [], expError);
        return;
end

end