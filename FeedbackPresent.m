function FeedbackPresent(p, h)
% FeedbackPresent: Present feedback image to the participant and YES/NO button for
% recieving the input from participants. If input image is null, then only YES/NO for
% inter-runs interactive.

[windowPtr,windowRect] = Screen('OpenWindow', p.ScrNum, p.BackGrColor); % Open grey screen
Screen('BlendFunction', windowPtr, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');

if nargin < 2
    h = [];
end

%% prepare the keyboard
KbName('UnifyKeyNames'); % Provide a consistent mapping of keyCodes to key names on all operating systems

% switch p.Situation
%     case 'MyPC'
%         LeftKeyCode = 74; % J
%         RightKeyCode = 75; % K
%         EscCode = 27; % Escape button
% 
%     case 'Prisma'
%         LeftKeyCode = 16; % Left buttonbox blue button (index finger)
%         RightKeyCode = 11; % Right buttonbox blue button (index finger)
%         EscCode = 10; % Escape button
% end

%% prepare the feedback image

[screenXpixels, screenYpixels] = Screen('WindowSize', windowPtr);
xCenter = screenXpixels/2;
yCenter = screenYpixels/2;

if ~isempty(h)
    
    fd_img = getframe(h);
    fd_img = fd_img.cdata;
    [img_h, img_w,~] = size(fd_img);

    % if the image is too large, then resize it
    if img_h > screenYpixels/2 -10
        img_h = screenYpixels/2 -10;
        img_w = img_w * img_h/size(fd_img,1);
        fd_img = imresize(fd_img, [img_h, img_w]);
    end

    img_rect = [xCenter-img_w/2, 10, xCenter+img_w/2, img_h+10];

    % draw the image
    fd_imgTexture = Screen('MakeTexture', windowPtr, fd_img);
    Screen('DrawTexture', windowPtr, fd_imgTexture, [], img_rect);
end

%% preparing the feedback messages

% find the location for text: below center of the screen
if ~isempty(h)
   ins_y = yCenter + 100;
   choice_y = yCenter + 250;
else
    ins_y = yCenter - 150;
    choice_y = yCenter + 100;
end

ins_msg = ['Now is the break time...\n\n' ...
    'Press your left hand button to indicate YES, right hand button to indicate NO.'];
ys_msg = 'YES';
no_msg = 'NO';

% draw text
if strcmp(p.Situation, 'Prisma')
    Screen('TextSize', windowPtr, 35);
else
    Screen('TextSize', windowPtr, 20);
end
[~, ~, textBounds] = DrawFormattedText(windowPtr, ins_msg, 'center', ins_y, 255);
ins_msg_x = textBounds(1);
ins_msg_y = textBounds(2);

% find the location for YES button
% Screen('TextSize', windowPtr, 30);
[~, ~, textBounds] = DrawFormattedText(windowPtr, ys_msg, xCenter-200, choice_y, 255);
ys_msg_x = textBounds(1);
ys_msg_y = textBounds(2);
% get the bounding box for YES button
ys_rect = [ys_msg_x-10, ys_msg_y-10, textBounds(3)+10, textBounds(4)+10];
% draw the YES button
% Screen('FrameRect', windowPtr, 255, ys_rect, 2);

[~, ~, textBounds] = DrawFormattedText(windowPtr, no_msg, xCenter+200, choice_y, 255);
no_msg_x = textBounds(1);
no_msg_y = textBounds(2);
% get the bounding box for NO button
no_rect = [no_msg_x-10, no_msg_y-10, textBounds(3)+10, textBounds(4)+10];
% draw the NO button
% Screen('FrameRect', windowPtr, 255, no_rect, 2);

Screen('Flip', windowPtr);

%% get the response from the participant
Response_start = GetSecs;
response = -1;
while true
    [keyIsDown, ~, keyCode] = KbCheck(-3);
    
    if keyIsDown
        keyPress_time = GetSecs;

        if keyCode(p.LeftKeyCode)
            response = 1;
        elseif keyCode(p.RightKeyCode)
            response = 0;
            
        elseif keyCode(p.EscCode)
            break;
        end

        % re-draw the feedback image
        if ~isempty(h)
            Screen('DrawTexture', windowPtr, fd_imgTexture, [], img_rect);
        end

        % re-draw the text
        DrawFormattedText(windowPtr, ins_msg, 'center', ins_y, 255);
        DrawFormattedText(windowPtr, ys_msg, xCenter-200, choice_y, 255);
        DrawFormattedText(windowPtr, no_msg, xCenter+200, choice_y, 255);

        % draw the YES/NO button
        if response == 1
            Screen('FrameRect', windowPtr, [0 255 0], ys_rect, 2);
        elseif response == 0
            Screen('FrameRect', windowPtr, [0 255 0], no_rect, 2);
        end

        ButtonStartSec = Screen('Flip', windowPtr);

    end

    % if the response is given, green box back to gray after 2 sec
    if response >=0
        CurrTime = GetSecs;
        if CurrTime - ButtonStartSec > 2
            % re-draw the feedback image
            if ~isempty(h)
                Screen('DrawTexture', windowPtr, fd_imgTexture, [], img_rect);
            end

            % re-draw the text
            DrawFormattedText(windowPtr, ins_msg, 'center', ins_y, 255);
            DrawFormattedText(windowPtr, ys_msg, xCenter-200, choice_y, 255);
            DrawFormattedText(windowPtr, no_msg, xCenter+200, choice_y, 255);

            % draw the YES/NO button
            if response == 1
                Screen('FrameRect', windowPtr, 127, ys_rect, 2);
            elseif response == 0
                Screen('FrameRect', windowPtr, 127, no_rect, 2);
            end

            Screen('Flip', windowPtr);
        end
    end
end

Screen('CloseAll');