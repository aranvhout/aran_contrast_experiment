function task_contrast_moa(p, windowPtr,windowRect)

% This function runs the confidence task (method-of-adjustment design with
% circular confidence scale) as implemented for testing 2017/08/04 - LG

%% Generate fixation bull's eye + stimulus cue
fixRadPixMagn = 2 * p.FixRadPix; % Increase radius by factor 2 to magnify stimulus by 4 for anti-aliasing purposes

fixRect = CenterRect([0 0 2*p.FixRadPix 2*p.FixRadPix], windowRect);
fixImg = MakeFixation(0,255,p.BackGrColor, (1/3) * fixRadPixMagn, (2/3) * fixRadPixMagn,fixRadPixMagn);
fixImg(:,:,2) = (fixImg(:,:,1)~=127) * 255; % Make everything that is background color transparent

fixTexture = Screen('MakeTexture', windowPtr, fixImg);

% Make stimulus cue (white dot)
cueImg = MakeFixation(0, 0, p.BackGrColor, (1/3) * fixRadPixMagn, (2/3) * fixRadPixMagn, fixRadPixMagn);
cueImg(:,:,2) = (cueImg(:,:,1)~=127) * 255; % Make everything that is background color transparent

cueTexture = Screen('MakeTexture', windowPtr, cueImg);

%% Prepare stimulus + mask
% Define (variable) properties of the first stimuli
trial_info = struct;
trial_info(p.nTrials).StimOri = [];
trial_info(p.nTrials).StimPhase = [];
trial_info(p.nTrials).StimImg = [];

% TODO: add variable properties of the second stimulus
trial_info(p.nTrials).SecStimOri = [];
trial_info(p.nTrials).SecStimPhase = [];
trial_info(p.nTrials).SecStimImg = [];

trial_info(p.nTrials).OrisDiff = [];
trial_info(p.nTrials).RefMap = [];
trial_info(p.nTrials).Contrast = [];

list_SinePhases = rand(p.nTrials,1) * 2 * pi; % Random phase for the first stimulus
list_SinePhasesSec = rand(p.nTrials,1) * 2 * pi; % Random phase for the second stimulus


% Pick orientations: The full range of orientations (1:180) is split
% into [Ntrials] equal-width bins. From each bin, we randomly pick one
% orientation, so that we end up with a list of 20 orientations. The
% order of the items in this list is then randomized.
% If the 180/Ntrials does not give an integer result, some bins will
% be one element larger than others. Which bins will be larger and
% which will be smaller, is decided randomly and independently in each
% run. [LG, 16/05/2017]

% list_SineOrisFir = pick_orientations(p.nTrials); % pick orientations for the first stimulus
% reference grrating: either 22.5 or 157.5 deg
% list_SineOrisRef = [ones(p.nTrials/2,1)*22.5; ones(p.nTrials/2,1)*157.5];
list_SineOrisRef = [p.run_designMat.orientation];

list_SineOrisFir = nan(p.nTrials, 1);
list_SineOrisSec = nan(p.nTrials, 1);

% reference map
list_RefMap = [p.run_designMat.ref_map];

% calculate orientations for target stimuli: updated by staircase
list_SineOrisTar = nan(p.nTrials, 1);

% prepare for recording orientation differences updated by staircase
list_OrisDiff = [p.run_designMat.OriDiff];


nStimFrames = p.StimDur * p.FrameRate/2; % Number of frames per stimulus presentation (update every other frame)
stimTextures = nan(nStimFrames,1);
frametimes = linspace(0, p.StimDur, nStimFrames+1);
frametimes = frametimes(1:end-1);

% Create the linear mask
annMask = makeLinearMaskCircleAnn(p.SineOuterRadPix * 2,p.SineOuterRadPix * 2, p.SineInnerRadPix, p.SineConDecRangePix, p.SineOuterRadPix);

%% Prepare response fixation cross
[fixX, fixY] = RectCenter(fixRect);

% % Now we set the coordinates (these are all relative to zero we will let
% % the drawing routine center the cross in the center of our monitor for us)
% xCoords = [-p.FixCrossDiamPix p.FixCrossDiamPix 0 0];
% yCoords = [0 0 -p.FixCrossDiamPix p.FixCrossDiamPix];
% allCoords = [xCoords; yCoords];

% % Set the line width for our fixation cross
% lineWidthPix = 6;

% record responses
[trial_info.RT] = deal(nan);
[trial_info.Resp] = deal(nan);
[trial_info.Correctness] = deal(nan);

% prepare the staircase structure q
% q = struct;
% q.StopReversal = p.StopRev;
% q.nReversal = 0;
% q.iniStepSize = p.iniStepSize;
% q.StepPoint = p.StepPoint;
% % 2-down 1-up staircase
% q.nDown = 2;
% q.nUp = 1;
% q.iniDiff = p.iniOriDiff;
% q.RespList = [];
% q.OrisDiff = [];
% q.nTrial = 0;
% q.tmpDiff = nan;

% orientation judgement
fun_degangle = @(a,b) angle(exp(1i*bsxfun(@minus, b, a)/90*pi))/pi*90;


%% Start experiment

% switch p.Situation
%     case 'Prisma'
%         msg = 'Waiting for scanner...'; % TODO: change this message according to the reference mapping situation
%         sx = 50;
%         sy = 50;
%         Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
%     otherwise
        if p.runNr == 1
        % msg = ['During each trial, if the second grating is\n \n more clockwise than the first one, press k;\n',...
        %          '\n if not, press j.\n \n \n Press any key to begin'];
        [img, ~, alpha] = imread('instruction.png');
        InstructTexture = Screen('MakeTexture', windowPtr, img);
        else
            msg = 'You can take a break now... \n \n Once you are ready, Press any key to start the next run';
        end
        sx = 'center';
        sy = 'center';
% end

if p.runNr == 1
    Screen('DrawTexture', windowPtr, InstructTexture, [], windowRect);
    Screen('Flip', windowPtr); % Display fixation screen
else
    DrawFormattedText(windowPtr, msg, sx, sy, 255);
    Screen('Flip', windowPtr); % Display text
end

SessStart = waitTrigger(p.Situation); % Wait for keypress or scanner trigger signal
if p.Eyetracking, Eyelink('Message', ['RUN_', sprintf('%03d', p.runNr), '.SESSION_STARTED']); end

Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
Screen('Flip', windowPtr); % Display fixation screen

TrialOnsets = SessStart + p.PreFixDur + ((1:p.nTrials) - 1) * p.TrialDur; % Exact timing for the first stimulus onset of each trial

% exact timing for the second stimulus onset of each trial
SecTrialOnsets = TrialOnsets + p.StimDur + p.ISIDur;


flipmisscount = 0;
StimOnsetErrs = nan(p.nTrials,1);
StimOffsetErrs = nan(p.nTrials,1);
ActStimLength = nan(p.nTrials,1);

% TODO: add variables for the second stimulus
SecStimOnsetErrs = nan(p.nTrials,1);
SecStimOffsetErrs = nan(p.nTrials,1);
SecActStimLength = nan(p.nTrials,1);

%% Start trial

for trial_idx  = 0:p.nTrials

    if trial_idx > 0

        if p.Eyetracking
            %Check that Eyetracker is connected and we're recording
            if ~Eyelink('IsConnected')
                error('Eyetracker disconnected.');
            elseif Eyelink('CheckRecording') == -1
                error('Eyetracker recording interrupted.');
            end

            Eyelink('command', ['record_status_message "RUN: ', num2str(p.runNr), ', TRIAL: ', num2str(trial_idx), '"']); %Doesn't get into the recording afaik, just shows an informative message on the host pc
        end

        %% Present stimulus cue
        CueOnset = TrialOnsets(trial_idx) + p.StimCueOnset;
        CueOffset = CueOnset + p.StimCueDur;

        Screen('DrawTexture', windowPtr, cueTexture, [], fixRect);
        Screen('Flip', windowPtr, CueOnset);
        Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
        Screen('Flip', windowPtr, CueOffset);

        %% Present first stimulus
        Screen('DrawTexture', windowPtr, stimTextures(1));
        Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
        FirstFrameTime = Screen('Flip', windowPtr, TrialOnsets(trial_idx)); % First frame for the first stimulus % TODO: change variable name

        if p.Eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.FIRST_STIMULUS_ON']); end

        TrialFrameTimes = FirstFrameTime + frametimes; % Get timings of other frames

        for frame_idx = 2:nStimFrames % Loop over rest of frames
            Screen('DrawTexture', windowPtr, stimTextures(frame_idx))
            Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
            Screen('Flip', windowPtr, TrialFrameTimes(frame_idx));

        end

        % Present inter-stimuli fixation
        Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
        FirstOffsetFrameTime = Screen('Flip', windowPtr, TrialFrameTimes(end) + 2 * 1 / p.FrameRate);

        % TODO: add eye-tracking message


        % Compute actual stimulus length for the first stimulus
        StimOnsetErrs(trial_idx) = FirstFrameTime - TrialOnsets(trial_idx);
        StimOffsetErrs(trial_idx) = FirstOffsetFrameTime - (TrialFrameTimes(end) + 2 * 1 / p.FrameRate);
        ActStimLength(trial_idx) = FirstOffsetFrameTime - FirstFrameTime;


        %% Present second stimulus
        Screen('DrawTexture', windowPtr, SecStimTextures(1));
        Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
        SecFirstFrameTime = Screen('Flip', windowPtr, SecTrialOnsets(trial_idx)); % First frame for the second stimulus % TODO: change variable name

        if p.Eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.SECOND_STIMULUS_ON']); end

        SecTrialFrameTimes = SecFirstFrameTime + frametimes; % Get timings of other frames

        for frame_idx = 2:nStimFrames % Loop over rest of frames
            Screen('DrawTexture', windowPtr, SecStimTextures(frame_idx))
            Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
            Screen('Flip', windowPtr, SecTrialFrameTimes(frame_idx));

        end
 

        %% Fixation
        % We will use this fixation window to prepare the match stimulus
        % (bar) for the response window, as well as the grating stimulus
        % for the next trial

        % Display fixation dot
        Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);

        % change variables according to the second stimulus
        SecOffsetFrameTime = Screen('Flip', windowPtr, SecTrialFrameTimes(end) + 2 * 1 / p.FrameRate);

        if p.Eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.SECOND_STIMULUS_OFF']); end

        % Compute actual stimulus length for the second stimulus
        SecStimOnsetErrs(trial_idx) = SecFirstFrameTime - SecTrialOnsets(trial_idx);
        SecStimOffsetErrs(trial_idx) = SecOffsetFrameTime - (SecTrialFrameTimes(end) + 2 * 1 / p.FrameRate);
        SecActStimLength(trial_idx) = SecOffsetFrameTime - SecFirstFrameTime;

        Screen('Close', stimTextures); % Close stimulus texture to clear up RAM

        %% Prepare Response window
        RespOnset = TrialOnsets(trial_idx) + p.RespOnset;
        RespOffset = RespOnset + p.RespDur;


    end

    % Remove any keypresses that occured before response window
    FlushEvents('keyDown');

    % Response window: record response
    if trial_idx > 0

        % red cross fixation for response window (only for debugging)
        % Screen('DrawLines', windowPtr, allCoords, lineWidthPix, p.FixCrossColor, [fixX, fixY], 2);
        % Screen('Flip', windowPtr, RespOnset); % Display fixation cross

        if p.Eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.RESPONSE_ON']); end
        % NextFlip = LastFlip + 1/p.FrameRate; % Update every frame
        % currTime = LastFlip;

        while GetSecs < RespOffset
            % Continue until end of response window

            [keyIsDown,respTime,keyCode]=KbCheck(-3); % only keep the last response
            if keyIsDown
                if keyCode(p.LeftKeyCode)
                    trial_info(trial_idx).Resp = 1; % the first stimulus is more clockwise than the second one
                    trial_info(trial_idx).RT = respTime - RespOnset;
                    % break;
                elseif keyCode(p.RightKeyCode)
                    trial_info(trial_idx).Resp = 2; % the second stimulus is more clockwise than the first one
                    trial_info(trial_idx).RT = respTime - RespOnset;
                    % break;
                elseif keyCode(p.EscCode)
                    error('Experiment aborted by user.');
                else % if any other key is pressed, treat as null response
                    trial_info(trial_idx).Resp = nan;
                    trial_info(trial_idx).RT = nan;
                end
            end

        end

        % record clock-wise correctness
        % tmp_stc_idx = find([q_list.contrast] == p.run_designMat(trial_idx).contrast &...
        %                    [q_list.iniOriDiff] == p.run_designMat(trial_idx).iniOriDiff &...
        %                    [q_list.stc_rep] == p.run_designMat(trial_idx).stc_rep);

        acute_ang = fun_degangle(list_SineOrisFir(trial_idx), list_SineOrisSec(trial_idx));
        % record the response from the last trial and update the staircase
        if (acute_ang > 0 && trial_info(trial_idx).Resp == 2) || (acute_ang < 0 && trial_info(trial_idx).Resp == 1)
            trial_info(trial_idx).Correctness = 1;
            % q_list(tmp_stc_idx).RespList(q_list(tmp_stc_idx).nTrial-1) = 1;
        elseif (acute_ang > 0 && trial_info(trial_idx).Resp == 1) || (acute_ang < 0 && trial_info(trial_idx).Resp == 2)
            trial_info(trial_idx).Correctness = 0;
            % q_list(tmp_stc_idx).RespList(q_list(tmp_stc_idx).nTrial-1) = 0;
        else
            trial_info(trial_idx).Correctness = nan;
            % q_list(tmp_stc_idx).RespList(q_list(tmp_stc_idx).nTrial-1) = 0; % if no response, treat as incorrect
        end

        % End trial
        Screen('DrawTexture', windowPtr, fixTexture, [], fixRect);
        Screen('Flip', windowPtr, RespOffset); % Display fixation screen
        if p.Eyetracking, Eyelink('Message', ['TRIAL_', num2str(trial_idx), '.RESP_OFF']); end

    end % if trial_idx > 0


    if trial_idx ~= p.nTrials

        trial_info(trial_idx+1).Contrast = p.run_designMat(trial_idx+1).contrast;

        % calculate orientations for the second stimulus
        % list_OrisDiff(trial_idx+1) = q_list(next_stc_idx).tmpDiff;
        list_SineOrisTar(trial_idx+1) = list_SineOrisRef(trial_idx+1) + list_OrisDiff(trial_idx+1);

        if list_RefMap(trial_idx+1) == 1
            list_SineOrisFir(trial_idx+1) = list_SineOrisRef(trial_idx+1);
            list_SineOrisSec(trial_idx+1) = list_SineOrisTar(trial_idx+1); % first stimulus is the reference
        elseif list_RefMap(trial_idx+1) == 2
            % second stimulus is the reference
            list_SineOrisSec(trial_idx+1) = list_SineOrisRef(trial_idx+1);
            list_SineOrisFir(trial_idx+1) = list_SineOrisTar(trial_idx+1);
        end

        trial_info(trial_idx+1).OrisDiff = list_OrisDiff(trial_idx+1);
        trial_info(trial_idx+1).RefMap = list_RefMap(trial_idx+1);

        % Create the first stimulus for the next trial  % TODO: change variable names

        SineImg = makeSineGrating(p.SineOuterRadPix * 2, p.SineOuterRadPix * 2, p.SineSpatFreqDeg, -pi/180 * list_SineOrisFir(trial_idx+1), list_SinePhases(trial_idx+1), 0, 1, p.ScrPixPerDeg);
        trial_info(trial_idx+1).StimImg = SineImg;
        trial_info(trial_idx+1).StimOri = list_SineOrisFir(trial_idx + 1);
        trial_info(trial_idx+1).StimPhase = list_SinePhases(trial_idx + 1);
        stim = SineImg .* annMask;

        for frame_idx = 1:nStimFrames
            ftime = frametimes(frame_idx);
            contrast = sin(2*pi*ftime*p.SineConModTempFreq); %Range [-1, 1] rather than [0, 1] is good because we want counterphasing.
            this_stim = stim * p.SineAmp(trial_idx+1) * contrast + p.SineMean; %Note that sine contrast is determined by Parameters.SineContrast.
            stimTextures(frame_idx) = Screen('MakeTexture', windowPtr, this_stim);
        end

        % Create the second stimulus for the next trial
        % TODO: add staircase
        SecSineImg = makeSineGrating(p.SineOuterRadPix * 2, p.SineOuterRadPix * 2, p.SineSpatFreqDeg, -pi/180 * list_SineOrisSec(trial_idx+1), list_SinePhasesSec(trial_idx+1), 0, 1, p.ScrPixPerDeg);
        trial_info(trial_idx+1).SecStimImg = SecSineImg;
        trial_info(trial_idx+1).SecStimOri = list_SineOrisSec(trial_idx + 1);
        trial_info(trial_idx+1).SecStimPhase = list_SinePhasesSec(trial_idx + 1);
        SecStim = SecSineImg .* annMask;

        for frame_idx = 1:nStimFrames
            ftime = frametimes(frame_idx);
            contrast = sin(2*pi*ftime*p.SineConModTempFreq); %Range [-1, 1] rather than [0, 1] is good because we want counterphasing.
            this_stim = SecStim * p.SineAmp(trial_idx+1) * contrast + p.SineMean; %Note that sine contrast is determined by Parameters.SineContrast.
            SecStimTextures(frame_idx) = Screen('MakeTexture', windowPtr, this_stim);
        end

    end

    % if q.nReversal >= q.StopReversal
    %     break;
    % end

end % for trial_idx = 0:p.nTrials

%% Feedback on Performance   % TODO: change to clock-wise judgement
ShowCursor;


%% feedback output
% fprintf('while run finished, current time is %f\n', GetSecs);

% calculate the performance
acc_list = [trial_info.Correctness];
acc = sum(acc_list(~isnan(acc_list)))/length(acc_list(~isnan(acc_list)));
fprintf('\n\nThe accuracy of the task is %.3f.\n\n', acc);

% calculate miss rate
miss_rate = sum(isnan(acc_list))/length(acc_list);
fprintf('\n\nThe miss rate of the task is %.3f.\n\n', miss_rate);

% add performance feedback here
% run_OrisDiff = abs([trial_info.OrisDiff]);
% run_threshold = mean(run_OrisDiff);

fd_msg = sprintf('You accuracy in this run is %.2f.', acc);
DrawFormattedText(windowPtr, fd_msg, sx, sy, 255);
fbmsgTime = Screen('Flip', windowPtr); % Display text


% Now it's time to wrap things up and save our data
Screen('Close');    %This closes all textures (should be done before CloseAll to prevent PTB whining)

% Calculate
StimOnsetMisses = sum(StimOnsetErrs(:) > 1/p.FrameRate); %It's only a miss when Flip picked the wrong frame, not when the next frame happened to be far away.
StimOffsetMisses = sum(StimOffsetErrs(:) > 1/p.FrameRate);
AvgStimLength = mean(ActStimLength(:))*1000; %Converted to ms
StimLengthErr = mean(abs(ActStimLength(:)-p.StimDur))*1000; %Wrsp to requested stimulus length

% calculate for the second stimulus
SecStimOnsetMisses = sum(SecStimOnsetErrs(:) > 1/p.FrameRate); %It's only a miss when Flip picked the wrong frame, not when the next frame happened to be far away.
SecStimOffsetMisses = sum(SecStimOffsetErrs(:) > 1/p.FrameRate);
SecAvgStimLength = mean(SecActStimLength(:))*1000; %Converted to ms
SecStimLengthErr = mean(abs(SecActStimLength(:)-p.StimDur))*1000; %Wrsp to requested stimulus length

TotalAvgStimLength = mean([AvgStimLength, SecAvgStimLength]);
TotalStimLengthErr = mean([StimLengthErr, SecStimLengthErr]);

% feedback message
fprintf(['\nBy my own estimate, the first stimulus on- and offsets were missed a total of ', num2str(StimOnsetMisses), ' and ', num2str(StimOffsetMisses), ' times, respectively.', ...
    '\n The Second stimulus on- and offsets were missed a total of ', num2str(SecStimOnsetMisses), ' and ', num2str(SecStimOffsetMisses), ' times, respectively.', ...
    '\nOn average, the time actually spent on screen by the stimulus was ', num2str(TotalAvgStimLength, '%2.2f'), ' ms. The average error was ', num2str(TotalStimLengthErr, '%3.2f'), ' ms.\n\n']);

save(fullfile(p.savepath, p.filename)); %save *everything*
% save staircase file
% stc_file = sprintf('tmp/stc_sub%s.mat', p.SubjectID);
% save(stc_file, 'q_list');

% Post fixation time
LastTrialEnd = TrialOnsets(end) + (p.TrialDur + p.ITIDur);
currTime = GetSecs;
while currTime < LastTrialEnd + p.PostFixDur
    WaitSecs(0.001);
    currTime = GetSecs;
end

if p.Eyetracking
    Eyelink('Message', ['RUN_', sprintf('%03d', p.runNr), '.SESSION_ENDED']);
    Eyelink('StopRecording');
    Eyelink('CloseFile');
    Eyelink('Command', 'clear_screen 0');
end

% if mod(p.runNr,5) == 0
if p.runNr == 18
    if ~isempty(p.CalibFile)
        Screen('LoadCLUT', p.ScrNum, p.HardwareCLUT);
    end
    Screen('CloseAll');
end
ShowCursor;
ListenChar(0);

% if ~isempty(h)
%     set(h,'PaperPosition',[0 0 20 10]);
%     saveas(h, fullfile(p.savepath, [p.filename, '_staircase.png'])); %Save the feedback figure so that we can easily look back at the participant's performance later
%     figure(h); %Put feedback window on screen
% end

% if p.Eyetracking
%     fprintf('\nRetrieving eyetracker data file from host pc...');
%     s = Eyelink('ReceiveFile', p.eyetrackerfile, [p.savepath, p.filename, '.edf']);
%     if s < 0
%         fprintf(['\nWARNING: Transfer of file ', p.eyetrackerfile, ' from host pc to ', p.savepath, p.filename, '.edf failed!', ...
%             '\nPlease make sure you have a secure copy of this file before continuing with the experiment.\n\n']);
%     else
%         fprintf('done.\n\n');
%     end
% end

% if ~isempty(h)
%     uiwait(h); %Wait for operator to close feedback figure before finishing (everything's already saved at this point so no risk involved).
% end
