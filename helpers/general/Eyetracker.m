classdef Eyetracker
properties
    eyetracking;  % Flag to indicate if eyetracking is enabled
    windowID;     % Window ID flag to draw to
    p;            % Parameters object
    d;            % Display object
    g;            % General settings
    eyelink;     % Eyetracker defaults
end

methods

% Constructor
function obj = Eyetracker(p, d, g, windowID, isEyetracking)
    obj.windowID = windowID;
    obj.eyetracking = isEyetracking;
    obj.p = p;
    obj.d = d;
    obj.g = g;

    % Initialise the eyetracker calibration
    obj = obj.initialize;
end

function obj = initialize(obj)
    if ~obj.eyetracking || Eyelink('IsConnected'); return; end
    edf_filename = "test.edf";

    % Initialise defaults and flip starting calibration screen
    el = EyelinkInitDefaults(obj.windowID);
    el.backgroundcolour = obj.g.bgColor;
    el.foregroundcolour = BlackIndex(obj.windowID);
    el.calibrationtargetcolour= WhiteIndex(el.window);
    el.calibrationtargetsize=1.5;  % size of calibration target as percentage of screen
    el.calibrationtargetwidth=0.5; % width of calibration target's border as percentage of screen


    Screen('Flip', obj.windowID);
    EyelinkUpdateDefaults(el); obj.eyelink = el;

    % Initialization of the connection with the Eyelink Gazetracker.
    % exit program if this fails.
    if ~EyelinkInit(0)
        fprintf('Eyelink Init aborted.\n')
        Eyelink('Shutdown');
        return;
    end
    
    % Get the tracker version
    [v, vs]=Eyelink('GetTrackerVersion');
    fprintf('Running experiment on a ''%s'' tracker.\n', vs );
    % Eyelink('Openfile', edf_filename);

    % Send screen coordinates
    Eyelink('command','screen_pixel_coords = %ld %ld %ld %ld', 0, 0, obj.d.screenDimPx(1)-1, obj.d.screenDimPx(2)-1);
    Eyelink('command', 'calibration_type = HV5');
    Eyelink('command', 'use_ellipse_fitter = yes');
    Eyelink('command', 'recording_parse_type = GAZE');
    Eyelink('command', 'sample_rate = 1000');
    
    % you must send this command with value NO for custom calibration
    % you must also reset it to YES for subsequent experiments
    Eyelink('command', 'generate_default_targets = NO');

    % Modify calibration target locations
    % Use a 3 degree offset
    [w, h] = matsplit(obj.d.screenDimPx);
    offset = round(3*obj.d.pixPerDeg);
    
    nSamples = 6; sequence = '0,1,2,3,4,5'; 
    targets = sprintf('%d,%d %d,%d %d,%d %d,%d %d,%d',...
    round(w/2),round(h/2),  ...
    round(w/2),round(h/2-offset),  ...
    round(w/2),round(h/2 + offset),  ...
    round(w/2 -offset),round(h/2),  ...
    round(w/2 +offset),round(h/2)');
    
    Eyelink('command','calibration_samples = %d', nSamples);
    Eyelink('command','calibration_sequence = %s', sequence);
    Eyelink('command','calibration_targets = %s', targets);

    Eyelink('command','validation_samples = %d', nSamples);
    Eyelink('command','validation_sequence = %s', sequence);
    Eyelink('command','validation_targets = %s', targets);

    % What does this do? 
    Eyelink('command', 'select_parser_configuration = 0');
    
    % set EDF file contents
    Eyelink('command', 'file_event_filter = LEFT,RIGHT,FIXATION,SACCADE,BLINK,MESSAGE,BUTTON');
    Eyelink('command', 'file_sample_data  = LEFT,RIGHT,GAZE,HREF,AREA,GAZERES,STATUS');
    % set link data (used for gaze cursor)
    Eyelink('command', 'link_event_filter = LEFT,RIGHT,FIXATION,SACCADE,BLINK,MESSAGE,BUTTON');
    Eyelink('command', 'link_sample_data  = LEFT,RIGHT,GAZE,GAZERES,AREA,STATUS');

    % make sure we're still connected.
    if Eyelink('IsConnected')~=1
        Eyelink( 'Shutdown');
        return;
    end

    % Hide the mouse cursor;
    % Screen('HideCursorHelper', w);
    EyelinkDoTrackerSetup(el);
    eyeUsed = Eyelink('EyeAvailable');
end
  
function abort(obj)
    if ~obj.eyetracking || ~Eyelink('IsConnected'); return; end

    Eyelink('Message', ['RUN_', sprintf('%03d', obj.p.runNumber), '.SESSION_ABORTED']);
    if Eyelink('CheckRecording') == 0; Eyelink('StopRecording'); end
    Eyelink('CloseFile');
    Eyelink('Command', 'clear_screen 0');
end

function sendOverlay(obj, gabor, fixTexture)
    % TODO Originally set to only call if obj.inScanner... figure out if you still need this
    if ~obj.eyetracking; return; end
    if ~Eyelink('IsConnected'); error('Eyetracker is not connected!'); end
    
    % Initialise LOCAL eyetracker file name (not name used by us to save it)
    % Drift correction code at bottom
    obj.p.eyetrackerfile = 'ET_tmp';
    el = EyelinkInitDefaults(obj.windowID); el.callback = [];
    
    % Create the texture and draw to offscreen window
    tmpWindowID = Screen('OpenOffscreenWindow', obj.d.screenNumber, obj.g.bgColor, obj.d.windowRect);
    gaborTexture = Screen('MakeTexture', tmpWindowID, gabor);  % TODO Originally used windowID as id, might need to change back? 
    Screen('DrawTexture', tmpWindowID, gaborTexture);
    Screen('DrawTexture', tmpWindowID, fixTexture, [], fixBb);
    eyetrackerOverlay = Screen('GetImage', tmpWindowID);
    Screen('Close', [et_stim_tex, tmpWindowID]);
    
    imwrite(eyetrackerOverlay, 'etimg.bmp', 'bmp');
    % For some reason this only works if we put the ./
    status = Eyelink('ImageTransfer', './etimg.bmp', [], [], [], [], [], [], 16); 
    if status ~= 0, fprintf('\nWARNING: Failed to transfer target image to Eyelink display Pg.\n'); end
end

function startSession(obj); if obj.eyetracking, Eyelink('Message', ['RUN_', sprintf('%03d', obj.p.runNumber), '.SESSION_STARTED']); end; end

function checkConnection(obj, tIdx)
    if ~obj.eyetracking; return; end
    if ~Eyelink('IsConnected'); error('Eyetracker disconnected.');
    elseif Eyelink('CheckRecording') == -1; error('Eyetracker recording interrupted.'); end

    % Doesn't get into the recording afaik, just shows an informative message on the host pc
    Eyelink('command', ['record_status_message "Confidence, RUN: ', num2str(obj.p.runNumber), ', TRIAL: ', num2str(tIdx), '"']);
end

function message(obj, tIdx, message)
    if ~obj.eyetracking; return; end
    Eyelink('Message', ['TRIAL_', num2str(tIdx), '.', message]);
end

function endSession(obj)
    if ~obj.eyetracking; return; end
    Eyelink('Message', ['RUN_', sprintf('%03d', obj.p.runNumber), '.SESSION_ENDED']);
    Eyelink('StopRecording');
    Eyelink('CloseFile');
    Eyelink('Command', 'clear_screen 0');
end

function transfer(obj, filepath)
    %TODO this shouldn't rely on savepath! we need new BIDS arguments for eyetracker file
    if ~obj.eyetracking; return; end
    
    % Retrieve, exit if worked correctly
    fprintf('\nRetrieving eyetracker data file from host pc...');
    s = Eyelink('ReceiveFile', obj.p.eyetrackerfile, filepath);
    if s >= 0; fprintf('done.\n'); return; end
    
    % Log failure
    fprintf('\nWARNING: Transfer of eyetracker file from host pc to %s failed!\nPlease make sure you have a secure copy of this file before continuing with the experiment.\n\n', filepath);
end

end
end




%         msg = 'Eyetracker detected. Press ''D'' to perform Drift Correction, or any other key to skip this step.';
%         DrawFormattedText(wptr, msg, sx, sy, 255, wa);
%         if Parameters.Situation==1, Screen('DrawTexture', wptr, fixTexture, [], fixRect); end
%         Screen('Flip', wptr);
%         [s, keyCode] = KbWait(-1, 2); %-1 ensures only keyboard responses are listened to
%         if any(strcmp(KbName(keyCode), 'd'))
%             Screen('DrawTexture', wptr, fixTexture, [], fixRect);
%             Screen('Flip', wptr);
%             [fixX, fixY] = RectCenter(fixRect);
%             EyelinkDoDriftCorrection(el, fixX, fixY, 0); %draw = 0 i.e. we're drawing our own target
%         end