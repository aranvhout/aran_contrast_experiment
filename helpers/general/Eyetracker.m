classdef Eyetracker
methods (Static)

function abort()
    if ~g.eyetracking; return; end

    Eyelink('Message', ['RUN_', sprintf('%03d', p.runNumber), '.SESSION_ABORTED']);
    if Eyelink('CheckRecording') == 0; Eyelink('StopRecording'); end
    Eyelink('CloseFile');
    Eyelink('Command', 'clear_screen 0');
end

function sendOverlay(gabor, fixTexture)
    % TODO Originally set to only call if g.inScanner... figure out if you still need this
    if ~g.eyetracking; return; end
    if ~Eyelink('IsConnected'); error('Eyetracker disconnected.'); end
    
    % Initialise LOCAL eyetracker file name (not name used by us to save it)
    % Drift correction code at bottom
    p.eyetrackerfile = 'ET_tmp';
    el = EyelinkInitDefaults(windowID); el.callback = [];
    
    % Create the texture and draw to offscreen window
    tmpWindowID = Screen('OpenOffscreenWindow', p.ScrNum, d.bgColor, d.windowRect);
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

function startSession(); if g.eyetracking, Eyelink('Message', ['RUN_', sprintf('%03d', p.runNumber), '.SESSION_STARTED']); end; end

function checkConnection(tIdx)
    if ~g.eyetracking; return; end
    if ~Eyelink('IsConnected'); error('Eyetracker disconnected.');
    elseif Eyelink('CheckRecording') == -1; error('Eyetracker recording interrupted.'); end

    % Doesn't get into the recording afaik, just shows an informative message on the host pc
    Eyelink('command', ['record_status_message "Confidence, RUN: ', num2str(p.runNumber), ', TRIAL: ', num2str(tIdx), '"']);
end

function message(tIdx, message)
    if ~g.eyetracking; return; end
    Eyelink('Message', ['TRIAL_', num2str(tIdx), '.', message]);
end

function endSession()
    if ~g.eyetracking; return; end
    Eyelink('Message', ['RUN_', sprintf('%03d', p.runNumber), '.SESSION_ENDED']);
    Eyelink('StopRecording');
    Eyelink('CloseFile');
    Eyelink('Command', 'clear_screen 0');
end

function transfer()
    %TODO this shouldn't rely on savepath! we need new BIDS arguments for eyetracker file
    if ~g.eyetracking; return; end
    
    % Retrieve, exit if worked correctly
    fprintf('\nRetrieving eyetracker data file from host pc...');
    s = Eyelink('ReceiveFile', p.eyetrackerfile, [p.savepath, p.filename, '.edf']);
    if s >= 0; fprintf('done.\n'); return; end
    
    % Log failure
    fprintf(['\nWARNING: Transfer of eyetracker file from host pc to ', p.savepath, p.filename, '.edf failed!\nPlease make sure you have a secure copy of this file before continuing with the experiment.\n\n']);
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