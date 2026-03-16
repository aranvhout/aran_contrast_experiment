function [windowID, windowRect, hardwareCLUT] = loadScreen(screenNumber, CLUT, bgColor, displayFont, textSize, verbosity, rect)
arguments
    screenNumber (1, 1) {mustBeNonnegative, mustBeInteger}
    CLUT (:, :)
    bgColor (1, 1) {mustBeNonnegative, mustBeInteger}
    displayFont (1, :) char
    textSize (1, 1) {mustBePositive, mustBeInteger}
    verbosity (1, 1) {mustBeNonnegative, mustBeInteger}
    rect (1, 4) double = []
end

%% Assign screen settings and load the screen
% Set properties for future windows BEFORE creating the screen
KbName('UnifyKeyNames'); % Provide a consistent mapping of keyCodes to key names on all operating systems
Screen('Preference', 'DefaultFontName', displayFont);
Screen('Preference', 'DefaultFontSize', textSize);
Screen('Preference', 'DefaultFontStyle', 1);  % Bold font
Screen('Preference', 'Verbosity', verbosity);  % 0 = no info, 1 = errors only, 2 = warnings, 3 = info

% Open screen
[windowID, windowRect] = Screen('OpenWindow', screenNumber, bgColor, rect);

% Specify alpha blending functions (third and fourth args) allowing for transparent objects to be superimposed
Screen('BlendFunction', windowID, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');

% Set text properties for the screen
% I think these don't do anything?
% Screen('TextFont', d.windowID, displayFont);
% Screen('TextSize', d.windowID, textSize);

% Get gamma-corrected colour lookup table (CLUT) if exists, and load it
hardwareCLUT = Screen('LoadCLUT', windowID);
if ~isscalar(CLUT); Screen('LoadCLUT', windowID, CLUT); end

% Hide cursor and turn off keyboard input to the MATLAB console (not anything else)
% ListenChar doesn't seem to work, not sure
HideCursor;
ListenChar(2);

end