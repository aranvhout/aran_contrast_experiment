% EYETRACKER class for managing an Eyelink eyetracker session when running an experiment.
%
% INSTRUCTIONS FOR USE
%   1. Create an instance of the Eyetracker class with et = Eyetracker(params). This will also initialize the eyetracker.
%   2. Call et.startRun(runN) at the start of each run to set the run number and start recording.
%   3. At the start of each trial, call et.checkConnection(tIdx) to ensure the eyetracker is connected and recording.
%   4. Use et.sendMessage(message, tIdx) to send messages to the eyetracker during the trial.
%   5. At the end of each run, call et.endRun(filepath) to close the file and transfer the data.
%   6. Call et.shutdown() to stop recording and close the eyetracker session when the experiment ends, or in 'catch' blocks if an error occurs.

classdef Eyetracker
properties
    % Manually set properties
    isEyetracking               % Flag to enable eyetracking. Set this to false and functions can be called as usual without doing anything.
    windowID                    % Window ID flag to draw to
    runText = "INIT"            % Current run number text. Assigned in startRun() method at start of each run
    bgColor                     % Background color for the calibration screen

    % Automatically assigned properties
    eyelink                     % Eyetracker default values. Assigned in initialize()
    tmpFilename = 'tmp.edf'     % Filename used on the tracker PC (8 chars max!). NOT the filepath on the host PC. Defaults to 'tmp.edf'
end

methods
% Constructor
function obj = Eyetracker(isEyetracking, bgColor, windowID, screenDimensions, calibrationTargetsOffset)
    arguments
        isEyetracking (1, 1) logical            % Flag to indicate if eyetracking is enabled. Functions will not run if false
        bgColor (1, 1) double                   % Background color for the eyetracker calibration screen

        windowID (1, 1) double                  % PTB Window ID to draw the calibration screen to
        screenDimensions (1, 2) double          % Screen dimensions of window to draw calibration to (pixels)
        calibrationTargetsOffset (1, 1) double  % Offset from center for the horizontal/vertical calibration targets (pixels)
    end
    obj.isEyetracking = isEyetracking;
    obj.windowID = windowID;
    obj.bgColor = bgColor;

    % Initialise the eyetracker
    obj = obj.initialize(screenDimensions, calibrationTargetsOffset);
end


% --- USER METHODS ---
function obj = startRun(obj, runN)
    if ~obj.isEyetracking; return; end
    obj.runText = sprintf("RUN-%02d", runN);

    % Now we open the file to write to and start recording
    % Will overwrite any existing files, which is what we want
    Eyelink('OpenFile', obj.tmpFilename);
    Eyelink('StartRecording');
    
    % Mod this so it always sends a command too!
    msg = sprintf("%s_RUN-STARTED", obj.runText);
    obj.sendMessage(msg);
end
  
function shutdown(obj)
    if ~obj.isEyetracking || ~Eyelink('IsConnected'); return; end
    obj.sendMessage('EYETRACKER-SHUTDOWN');

    if Eyelink('CheckRecording') == 0; Eyelink('StopRecording'); end
    Eyelink('CloseFile');
    Eyelink('Shutdown');
end

function checkConnection(obj)
    if ~obj.isEyetracking; return; end
    if ~Eyelink('IsConnected'); error('Eyetracker disconnected.');
    elseif Eyelink('CheckRecording') == -1; error('Eyetracker recording interrupted.'); end
end

function sendMessage(obj, message, tIdx, asCommand, asMessage)
    arguments
        obj (1, 1) Eyetracker
        message (1, :) char {mustBeTextScalar}  % 
        tIdx (1, 1) double {mustBeInteger} = 0  % Trial index, default is 0
        asCommand (1, 1) logical = true  % Whether to send the command to the tracker PC
        asMessage (1, 1) logical = true  % Whether to save the message to the eyetracking file
    end
    if ~obj.isEyetracking; return; end

    % If tIdx is 0, we don't send the trial index in the message
    if tIdx > 0; msgText = sprintf("%s_TRIAL-%02d_%s", obj.runText, tIdx, message);
    else; msgText = sprintf("%s_%s", obj.runText, message); end

    % If asCommand is true, we send a command that will be visible to the experimenter
    if asCommand
        commandText = sprintf('record_status_message "%s"', msgText);
        Eyelink('command', commandText);
    end
    
    % Send the message to the eyelink recording file
    if asMessage; Eyelink('Message', char(msgText)); end
end

function endRun(obj, filepath)
    arguments
        obj (1, 1) Eyetracker
        filepath (1, :) {mustBeTextScalar}
    end
    % Filepath must be a char array for the eyetracker function to work so we convert it if it is a string
    filepath = char(filepath);

    % Ensure the folder exists so we can save to it
    [f,~,~] = fileparts(filepath);
    if ~isempty(f) && ~exist(f,'dir'); mkdir(f); end

    % Close file WITHOUT stopping recording
    if ~obj.isEyetracking; return; end
    obj.sendMessage('RUN-ENDED');

    % We stop recording, THEN we close the file, THEN transfer, then start recording again
    % TODO Not sure if this is all necessary - test it once you can live analyse the data
    Eyelink('StopRecording');
    Eyelink('CloseFile');

    % Now we get the file from the host PC (log failure)
    fprintf('\nRetrieving eyetracker data file from host pc... ');
    if Eyelink('ReceiveFile', obj.tmpFilename, char(filepath)) < 0
        error([
            'Transfer of eyetracker file "%s" from Eyelink pc to %s failed!' ...
            '\nPlease make sure you have a secure copy of this file before continuing with the experiment.' ...
            '\n\n'], obj.tmpFilename, filepath ...
        );
    end
    fprintf('Eyelink data retrieved successfully.\n');

    % Finally we can convert the file to .asc format
    convertToAsc(filepath);
end

function obj = runCalibration(obj, windowID)
    if ~obj.isEyetracking; return; end

    % First we save the current screen so we can redraw it after calibration 
    tmpTexture = Screen('MakeTexture', windowID, Screen('GetImage', windowID));
    
    % Handle the actual calibration
    EyelinkDoTrackerSetup(obj.eyelink);

    % After doing the setup, we have to redraw the original screen
    Screen('DrawTexture', windowID, tmpTexture)
    Screen('Flip', windowID);
    Screen('Close', tmpTexture);  % close texture since we don't need
end


% --- INTERNAL METHODS ---
function obj = initialize(obj, screenDimensions, calibrationTargetsOffset)
    if ~obj.isEyetracking; return; end

    % Initialise default values for the eyetracker structure
    el = EyelinkInitDefaults(obj.windowID);
    el.backgroundcolour = obj.bgColor;
    el.foregroundcolour = BlackIndex(obj.windowID);
    el.calibrationtargetcolour= WhiteIndex(el.window);
    el.calibrationtargetsize = 1.5;  % size of calibration target as percentage of screen
    el.calibrationtargetwidth = 0.5; % width of calibration target's border as percentage of screen
    el.feedbackbeep = 0; el.targetbeep = 0;  % disable beeps
    el.helptext = 'Calibrating...';  % disable text during startup, which is hidden by monitor plastic circle anyway

    % Assign default values and store them in the class if needed
    obj.eyelink = el; EyelinkUpdateDefaults(obj.eyelink); 

    % Check initialization of the connection with the Eyelink Gazetracker.
    if ~EyelinkInit(0); error('Eyelink failed to initialize.'); end

    % Set eyelink settings now that we have initialised
    Eyelink('command', 'screen_pixel_coords = %ld %ld %ld %ld', 0, 0, screenDimensions(1)-1, screenDimensions(2)-1);
    Eyelink('command', 'calibration_type = HV5');  % 'horizontal/vertical' 5 point calibration
    Eyelink('command', 'use_ellipse_fitter = yes');  %  ellipse and centroid are filters used to calculate the pupil center
    Eyelink('command', 'recording_parse_type = GAZE');
    Eyelink('command', 'sample_rate = 1000');  % max sample rate, 1000 times a second
    %Eyelink('command', 'generate_default_targets = NO');  % use custom targets which are closer to the center
    Eyelink('command', 'select_parser_configuration = 0');  % the way that it writes the files I think, but hard to get info on this online
    
    % Set EDF file contents and link data (used for gaze cursor)
    Eyelink('command', 'file_event_filter = LEFT,RIGHT,FIXATION,SACCADE,BLINK,MESSAGE,BUTTON');
    Eyelink('command', 'file_sample_data  = LEFT,RIGHT,GAZE,HREF,AREA,GAZERES,STATUS');
    Eyelink('command', 'link_event_filter = LEFT,RIGHT,FIXATION,SACCADE,BLINK,MESSAGE,BUTTON');
    Eyelink('command', 'link_sample_data  = LEFT,RIGHT,GAZE,GAZERES,AREA,STATUS');
    
    
    % Modify calibration target locations using 3 degree offset
    [cx, cy] = matsplit(round(screenDimensions/2));
    offset = calibrationTargetsOffset;
    
    nSamples = 5; sequence = '0,1,2,3,4'; 
    targets = sprintf('%d,%d %d,%d %d,%d %d,%d %d,%d, %d,%d', ...
    cx       , cy,          ...
    cx       , cy-offset,   ...
    cx       , cy+offset,   ...
    cx-offset, cy,          ...
    cx+offset, cy           ...
    );

    Eyelink('command','calibration_samples = %d', nSamples);
    Eyelink('command','calibration_sequence = %s', sequence);
    Eyelink('command','calibration_targets = %s', targets);
    Eyelink('command','validation_samples = %d', nSamples);
    Eyelink('command','validation_sequence = %s', sequence);
    Eyelink('command','validation_targets = %s', targets);

    % Make sure we're still connected.
    if Eyelink('IsConnected') ~= 1; error('Eyelink connection failed.'); end
end

end
end