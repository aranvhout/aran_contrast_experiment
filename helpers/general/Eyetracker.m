classdef Eyetracker
properties
    eyetracking;  % Flag to indicate if eyetracking is enabled
    windowID;     % Window ID flag to draw to
    runNumber;    % Run number
    d;            % Display object
    g;            % General settings
    eyelink;      % Eyetracker defaults
    filepath;     % Filename for eyetracker data
    eyeUsed       % Eye used for tracking (left/right)
    tmpFilename   % Filename used on the tracker PC (8 chars max!)
end

methods

% Constructor
function obj = Eyetracker(runNumber, d, g, isEyetracking, filepath)
    obj.windowID = d.windowID;
    obj.eyetracking = isEyetracking;
    obj.runNumber = runNumber;
    obj.d = d;
    obj.g = g;
    obj.filepath = filepath;

    obj.tmpFilename = 'tmp.edf';
end

function obj = initialize(obj)
    if ~obj.eyetracking; return; end
    Eyelink('Shutdown')  % TODO CHANGE THIS; only so we can test calibration every time we run

    % Initialise defaults and flip starting calibration screen
    el = EyelinkInitDefaults(obj.windowID);
    el.backgroundcolour = obj.g.bgColor;
    el.foregroundcolour = BlackIndex(obj.windowID);
    el.calibrationtargetcolour= WhiteIndex(el.window);
    el.calibrationtargetsize=1.5;  % size of calibration target as percentage of screen
    el.calibrationtargetwidth=0.5; % width of calibration target's border as percentage of screen
    el.feedbackbeep = 0; el.targetbeep = 0;

    % Set defaults and reference to eyelink
    EyelinkUpdateDefaults(el); obj.eyelink = el;

    % Check initialization of the connection with the Eyelink Gazetracker.
    if ~EyelinkInit(0); error('Eyelink Init aborted.'); end
    
    % Open file to write to
    Eyelink('OpenFile', obj.tmpFilename);

    % Set eyelink settings
    Eyelink('command', 'screen_pixel_coords = %ld %ld %ld %ld', 0, 0, obj.d.screenDimPx(1)-1, obj.d.screenDimPx(2)-1);
    Eyelink('command', 'calibration_type = HV5');
    Eyelink('command', 'use_ellipse_fitter = yes');
    Eyelink('command', 'recording_parse_type = GAZE');
    Eyelink('command', 'sample_rate = 1000');
    Eyelink('command', 'generate_default_targets = NO');
    Eyelink('command', 'select_parser_configuration = 0');  % ??
    
    % Set EDF file contents and link data (used for gaze cursor)
    Eyelink('command', 'file_event_filter = LEFT,RIGHT,FIXATION,SACCADE,BLINK,MESSAGE,BUTTON');
    Eyelink('command', 'file_sample_data  = LEFT,RIGHT,GAZE,HREF,AREA,GAZERES,STATUS');
    Eyelink('command', 'link_event_filter = LEFT,RIGHT,FIXATION,SACCADE,BLINK,MESSAGE,BUTTON');
    Eyelink('command', 'link_sample_data  = LEFT,RIGHT,GAZE,GAZERES,AREA,STATUS');
    
    % Modify calibration target locations using 3 degree offset
    [cx, cy] = matsplit(round(obj.d.screenDimPx/2));
    offset = round(3*obj.d.pixPerDeg);  %TODO customise offset
    
    nSamples = 6; sequence = '0,1,2,3,4,5'; 
    targets = sprintf('%d,%d %d,%d %d,%d %d,%d %d,%d',...
    cx       , cy,        ...
    cx       , cy-offset, ...
    cx       , cy+offset, ...
    cx-offset, cy,        ...
    cx+offset, cy         ...
    );
    
    Eyelink('command','calibration_samples = %d', nSamples);
    Eyelink('command','calibration_sequence = %s', sequence);
    Eyelink('command','calibration_targets = %s', targets);
    Eyelink('command','validation_samples = %d', nSamples);
    Eyelink('command','validation_sequence = %s', sequence);
    Eyelink('command','validation_targets = %s', targets);

    % Make sure we're still connected.
    if Eyelink('IsConnected') ~= 1; error('Eyelink connection failed.'); end

    % Setup the eyetracker and assign the eye used
    EyelinkDoTrackerSetup(el);
    obj.eyeUsed = Eyelink('EyeAvailable');
end
  
function abort(obj)
    if ~obj.eyetracking || ~Eyelink('IsConnected'); return; end

    Eyelink('Message', ['RUN_', sprintf('%03d', obj.runNumber), '.SESSION_ABORTED']);
    if Eyelink('CheckRecording') == 0; Eyelink('StopRecording'); end
    Eyelink('CloseFile');
    Eyelink('Command', 'clear_screen 0');
    Eyelink('Shutdown');
end

function startSession(obj); if obj.eyetracking, Eyelink('Message', ['RUN_', sprintf('%03d', obj.runNumber), '.SESSION_STARTED']); end; end

function checkConnection(obj, tIdx)
    if ~obj.eyetracking; return; end
    if ~Eyelink('IsConnected'); error('Eyetracker disconnected.');
    elseif Eyelink('CheckRecording') == -1; error('Eyetracker recording interrupted.'); end

    % Doesn't get into the recording afaik, just shows an informative message on the host pc
    Eyelink('command', ['record_status_message "Confidence, RUN: ', num2str(obj.runNumber), ', TRIAL: ', num2str(tIdx), '"']);
end

function message(obj, tIdx, message)
    if ~obj.eyetracking; return; end
    Eyelink('Message', ['TRIAL_', num2str(tIdx), '.', message]);
end

function endSession(obj, filepath)
    if ~obj.eyetracking; return; end
    Eyelink('Message', ['RUN_', sprintf('%03d', obj.runNumber), '.SESSION_ENDED']);
    Eyelink('StopRecording');
    Eyelink('CloseFile');
    Eyelink('Command', 'clear_screen 0');

    % Now we get the file from the host PC (log failure)
    fprintf('\nRetrieving eyetracker data file from host pc...');
    if Eyelink('ReceiveFile', obj.tmpFilename, obj.filepath) < 0
        fprintf('\nWARNING: Transfer of eyetracker file from host pc to %s failed!\nPlease make sure you have a secure copy of this file before continuing with the experiment.\n\n', filepath)
    end

    % transfer edf to asc file
    fprintf('\nStart transferring EDF file to ASCII...');
    [stats, cmdout] = unix(['edf2asc -p ', p.savepath, ' ' fullfile(p.savepath, [p.filename, '.edf'])]);
    if contains(cmdout, 'Converted successfully')
        fprintf('Converted sucessfully.');
    else
        fprintf('\nWarning: edf file maybe corrupt or not properly transferred.\n');
    end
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