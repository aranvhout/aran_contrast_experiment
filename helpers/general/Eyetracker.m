classdef Eyetracker
properties
    eyetracking;  % Flag to indicate if eyetracking is enabled
    windowID;     % Window ID flag to draw to
    runNumber;    % Run number
    d;            % Display object
    g;            % General settings
    eyelink;      % Eyetracker defaults
    eyeUsed       % Eye used for tracking (left/right)
    tmpFilename   % Filename used on the tracker PC (8 chars max!)
end

methods

% Constructor
function obj = Eyetracker(d, g, isEyetracking)
    obj.windowID = d.windowID;
    obj.eyetracking = isEyetracking;
    obj.d = d;
    obj.g = g;

    obj.tmpFilename = 'tmp.edf';  % TODO check if overwriting is a problem for this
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
    % I think this function is what calls the calibration / validation etc.
    % screen
    EyelinkDoTrackerSetup(el);
    obj.eyeUsed = Eyelink('EyeAvailable');

    % Now we open the file to write to and start recording
    % Will overwrite any existing files, which is what we want
    Eyelink('OpenFile', obj.tmpFilename);
    Eyelink('StartRecording');
end
  
function abort(obj)
    if ~obj.eyetracking || ~Eyelink('IsConnected'); return; end

    Eyelink('Message', ['RUN_', sprintf('%03d', obj.runNumber), '.SESSION_ABORTED']);
    if Eyelink('CheckRecording') == 0; Eyelink('StopRecording'); end
    Eyelink('CloseFile');
    Eyelink('Command', 'clear_screen 0');  % TODO FIGURE THIS OUT
    Eyelink('Shutdown');
end

function obj = startSession(obj, runN)
    if ~obj.eyetracking; return; end
    obj.runNumber = runN;
    Eyelink('Message', ['RUN_', sprintf('%03d', runN), '.SESSION_STARTED']);
end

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

% TODO change the name of this function to endRun
function endSession(obj, filepath)
    % Close file WITHOUT stopping recording
    if ~obj.eyetracking; return; end
    Eyelink('Message', ['RUN_', sprintf('%03d', obj.runNumber), '.RUN_ENDED']);

    % We stop recording, THEN we close the file, THEN transfer, then start
    % recording again
    Eyelink('StartRecording');
    Eyelink('CloseFile');
    % Eyelink('Command', 'clear_screen 0');  % not sure if this does
    % anything?

    % Now we get the file from the host PC (log failure)
    fprintf('\nRetrieving eyetracker data file from host pc...');
    % TODO make it so it saves to the object as a char
    if Eyelink('ReceiveFile', obj.tmpFilename, char(filepath)) < 0
        error(sprintf('Transfer of eyetracker file from host pc to %s failed!\nPlease make sure you have a secure copy of this file before continuing with the experiment.\n\n', filepath))
    end

    Eyelink('OpenFile', obj.tmpFilename);
    Eyelink('StartRecording');

    % transfer edf to asc file
    % fprintf('\nStart transferring EDF file to ASCII...');
    % [~, cmdout] = unix(['edf2asc -p ', p.savepath, ' ' fullfile(p.savepath, [p.filename, '.edf'])]);
    % if contains(cmdout, 'Converted successfully')
    %     fprintf('Converted sucessfully.');
    % else
    %     fprintf('\nWarning: edf file maybe corrupt or not properly transferred.\n');
    % end
end

end
end