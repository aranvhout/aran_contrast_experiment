function SetupEyelink(Situation)

% SETUPEYELINK
%
% An automated pipeline for camera setup, calibration and validation via
% the EyelinkToolbox. 
%
% 2017/08/03 Updated because the current version of GetMonitorInfo outputs
% a struct rather than separate variables [LG]


if nargin < 1
    Situation = 'Prisma';
end

addpath Local_Functions/

%% Intialize

KbName('UnifyKeyNames');

info = GetMonitorInfo(Situation);        
FontSize = 20; %Font size in pixels

%% Gamma-Corrected CLUT

if Situation ~= 0
    meanLum = 0.5;
    contrast = 1;
    amp = meanLum * contrast;

    load(info.calib_file, 'gamInverse', 'dacsize');
    ncolors = 255;
    mpcmaplist = zeros(256,3);
    temptrial = linspace(meanLum-amp, meanLum+amp, ncolors)';

%    bcolor_idx = find(temptrial==.5) -1;
%    black_idx = find(temptrial==0) -1;
%    white_idx = find(temptrial==1) -2;

    mpcmaplist(1:ncolors,:) = repmat(temptrial, [1 3]);
    mpcmaplist(256, 1:3) = 1;
    mpcmaplist = round(map2map(mpcmaplist, gamInverse));

    CLUT = mpcmaplist;
end

%% Open a PTB screen

try %From this moment on we don't have control so we want the screen to be closed as soon as there's an error

ListenChar(2);
wptr = Screen('OpenWindow', 0, 127, info.bigRect); %Open a fullscreen window with medium gray background color
Screen('BlendFunction', wptr, GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);

Screen('Preference', 'DefaultFontName', 'Helvetica');
Screen('Preference', 'DefaultFontStyle', 1); %Makes it bold-faced
Screen('Preference', 'DefaultFontSize', FontSize);
Screen('TextFont', wptr, 'Helvetica');
Screen('TextSize', wptr, FontSize);

if Situation ~= 0
    HardwareCLUT = Screen('LoadCLUT', wptr);
    Screen('LoadCLUT', wptr, CLUT);
end

HideCursor;


%% Initialize EyeLink

msg = 'Initializing Eyelink Connection...';
DrawFormattedText(wptr, msg, 'center', 'center', 255);
Screen('Flip', wptr);

if ~Eyelink('IsConnected')
    r = Eyelink('Initialize');                
    KeepTrying = true;
    while KeepTrying && r~=0
        msg = ['Connection was unsuccessful (code: ', num2str(r), '). Try again (y/n)?'];
        DrawFormattedText(wptr, msg, 'center', 'center', 255);
        Screen('Flip', wptr);
        [secs, keyCode] = KbWait(-1, 2); %-1 means only keyboards
        keys = KbName(keyCode);
        if any(strcmp(keys, 'y'))
            Eyelink('ShutDown');
            r = Eyelink('Initialize');
        else
            KeepTrying = false;
        end
    end
end

msg = 'Checking for samples...';
DrawFormattedText(wptr, msg, 'center', 'center', 255);
Screen('Flip', wptr);

status=Eyelink('command','link_sample_data = LEFT,RIGHT,GAZE,AREA,GAZERES,HREF,PUPIL,STATUS,INPUT');
if status ~=0
    error(['Problem receiving samples from Eyelink. Status: ', num2str(status)]);
end

el = EyelinkInitDefaults(wptr);

%% Load camera setup

msg = 'Connection initialized. Starting camera setup...';
DrawFormattedText(wptr, msg, 'center', 'center', 255);
Screen('Flip', wptr);

Eyelink('Command', 'heuristic_filter = ON'); %CHECK WHAT THIS DOES - RB
Eyelink('StartSetup' );		
Eyelink('WaitForModeReady', el.waitformodereadytime );  

msg = ['Camera setup started. You can now make any adjustments necessary, and ', ...
    'perform calibration and validation. Pressing SPACEBAR will make this ', ...
    'message disappear and give you control over the Eyelink. Pressing APPLE + ESC ', ...
    'at any point will close all windows and return you to Matlab.'];
DrawFormattedText(wptr, msg, 'center', 'center', 255, 100);
Screen('Flip', wptr);

keyFound = false;
while ~keyFound
    [secs, keyCode] = KbWait(-1, 2);
    if sum(keyCode) == 1
        keys = KbName(keyCode);
        if strcmp(keys, 'space')
            keyFound = true;
        end
    end
end

EyelinkClearCalDisplay(el);

%% Control 
% During this time, the user is able to control the eyetracker either
% from the host computer or by pressing the right keys on the stimulus
% computer. So what we need to check continuously, in a loop, is:
%
% - Whether any keys have been pressed. 
%
% - Whether something has happened on the host pc that requires action,
% i.e. calibration or validation. 

finished = false;

while ~finished && Eyelink('IsConnected')
    %First, check for keypress:
    [key, el] = EyelinkGetKey(el);
    if key ~= 0 && key ~= el.JUNK_KEY
        switch key
            case el.TERMINATE_KEY
                finished = true;
            case el.ESC_KEY      
                    Eyelink('SendKeyButton', key, 0, el.KB_PRESS);                   
            otherwise            
                Eyelink('SendKeyButton', key, 0, el.KB_PRESS);
        end
    end
    
    %Now, check for mode change:
    mode = Eyelink('CurrentMode');
    
    if ~finished && bitand(mode,el.IN_TARGET_MODE)    
        EyelinkTargetModeDisplay(el);
        WaitSecs(0.5); %This prevents keys, particularly Esc, being sent twice (first from EyelinkTargetModeDisplay, then from this script)
    end
end

%% Error handling

catch ME
    ShowCursor;
    ListenChar(0);
    if Situation ~= 0, Screen('LoadClut', info.scrnum, HardwareCLUT); end
    Screen('Close');
    Screen('CloseAll');
    save ELDebugSaveFile
    rethrow(ME);
    
end

%% Finish up

ShowCursor;
ListenChar(0);
if Situation ~= 0, Screen('LoadClut', info.scrnum, HardwareCLUT); end
Screen('Close');
Screen('CloseAll');

end

