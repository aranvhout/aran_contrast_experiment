function showResponseScreen(windowID, pixPerDeg, continueKey, yesKey, noKey, quitKey)
    %% Initialise keyhandler
    keyhandler = KeyHandler(quitKey);

    %% Prepare text and shapes
    rect = Screen('Rect', windowID);
    dim = rect(3:4);
    centre = dim/2;

    % Define instruction text
    topText = ['This is the response screen.\n\n' ...
        'Use the left and right buttons to respond. \n\n'];
    bottomText = 'You can press again to change your response.';
    topY = dim(2)*0.2;
    bottomY = dim(2)*0.8;

    % Define yes/no text
    yesText = 'YES\n(left)';
    noText = 'NO\n(right)';
    spread = 0.3 * centre(1);
    lCentre = [centre(1)-spread, centre(2)];
    rCentre = [centre(1)+spread, centre(2)];
    lRect = textRect(lCentre);
    rRect = textRect(rCentre);

    % Define text buttons
    radius = dim(2)/100 * 20;
    lCircRect = [lCentre - radius, lCentre + radius];
    rCircRect = [rCentre - radius, rCentre + radius];
    col = [20, 210, 20];

    % Define reverse softmax fade function
    fadeMidpoint = 1; fadeSteepness = 3;
    reverseSoftmax = @(t) 1 ./ (1 + exp(fadeSteepness * (t - fadeMidpoint)));


    %% Handle responses
    response = nan;
    recentPressTime = -inf;
    keyhandler = keyhandler.update(true);  % reset once to not allow holding down keys
    while true
        % Update key handler
        keyhandler = keyhandler.update();

        % Change response if new key down this frame
        if isKey(keyhandler.keys, noKey) && keyhandler.keys(noKey).thisFrame; response = 0;
        elseif isKey(keyhandler.keys, yesKey) && keyhandler.keys(yesKey).thisFrame; response = 1; end
        
        % Update time if key held down
        if (response==0 && isKey(keyhandler.keys, noKey)) || (response==1 && isKey(keyhandler.keys, yesKey)); recentPressTime = GetSecs; end
        
        % Handle continue
        if isKey(keyhandler.keys, continueKey) && keyhandler.keys(continueKey).thisFrame; return; end

        % Redraw text
        DrawFormattedText(windowID, topText, 'center', topY, 0);
        DrawFormattedText(windowID, yesText, 'center', 'center', [0 0 0], [], [], [], 1.5, [], lRect);
        DrawFormattedText(windowID, noText, 'center', 'center', [0 0 0], [], [], [], 1.5, [], rRect);
        DrawFormattedText(windowID, bottomText, 'center', bottomY, 0);

        % Draw YES/NO outline
        % Get fadetime
        fadeAmount = reverseSoftmax((GetSecs - recentPressTime));
        Screen('FrameOval', windowID, col*(fadeAmount*response), lCircRect, 20);
        Screen('FrameOval', windowID, col*(fadeAmount*(1-response)), rCircRect, 20)

        Screen('Flip', windowID);
    end
end
