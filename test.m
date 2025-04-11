t.nTrials = 20;
tInfo = struct( ...
    ... % Stimulus values
    'stimOrientation', num2cell(calcStimAngles(t.nTrials)), ...  % Gabor orientations (0-180 degrees)
    'stimPhase', num2cell(2*pi * rand(t.nTrials, 1)), ...  % Gabor phases
    'stimImage', [], ...
    ...
    ... % Response values
    'initialResponseVal', num2cell(180 * rand(t.nTrials,1)), ...  % initial orientation of the response line
    'tFirstResponse', NaN, ...  % first keypress time (wrt trial onset)
    'tLastResponse', NaN, ...  % last keypress time (wrt trial onset)
    'respOrientation', NaN, ...  % final orientation of the response line (wrt trial onset)
    ...
    ... % Confidence values
    'confOrientation', num2cell(360 * rand(t.nTrials, 1)), ...  % starting orientation of the confidence wedge
    'confDirection', num2cell(round(rand(t.nTrials, 1))), ...  % 0 = clockwise, 1 = counterclockwise
    'initialConfVal', num2cell(360 * rand(t.nTrials, 1)), ...  % starting confidence value
    'tStartConfResponse', NaN, ...  % first keypress time (wrt trial onset)
    'tLastConfResponse', NaN, ...  % last keypress time (wrt trial onset)
    'confResponseVal', NaN ...  % final confidence value (wrt trial onset)
);
