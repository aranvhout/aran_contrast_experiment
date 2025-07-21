function RunWrap_wFeedback(task_type)
% task type 0 for Functionlocalizer, 1 for estimation task, 2 for
% retinotopy

% run experiment
switch task_type
    case 0
        FunctionalLocalizer;
        
        p.Situation = situation;
        monitorInfo = GetMonitorInfo(situation);
        p.ScrNum = monitorInfo.scrnum;
        p.BackGrColor = 127;
        switch p.Situation
            case 'MyPC'
                p.LeftKeyCode = 74; % J
                p.RightKeyCode = 75; % K
                p.EscCode = 27; % Escape button
    
            case 'Blab2'
                p.LeftKeyCode = 45; % J
                p.RightKeyCode = 46; % K
                p.EscCode = 10; % Escape button
    
            case 'Blab1' % for eyelink testing
                p.LeftKeyCode = 45; % J
                p.RightKeyCode = 46; % K
                p.EscCode = 10; % Escape button
    
            case 'Prisma'
                p.LeftKeyCode = 16; % Left buttonbox blue button (index finger)
                p.RightKeyCode = 11; % Right buttonbox blue button (index finger)
                p.EscCode = 10; % Escape button
    
            case 'Rembrandt'
                p.LeftKeyCode = 45; % J
                p.RightKeyCode = 46; % K
                p.EscCode = 10; % Escape button
        end

        Eyelink('Initialize');

        % feedback
        FeedbackPresent(p);

    case 1
        run_exp_estimation;
        % feedback
        FeedbackPresent(p,h);

    case 2
        pRF;
        
        p.Situation = input('Experiment situation? (MyPC/Rembrandt/Blab2/Blab1/Prisma): ', 's');
        monitorInfo = GetMonitorInfo(p.Situation);
        p.ScrNum = monitorInfo.scrnum;
        p.BackGrColor = 127;
        switch p.Situation
            case 'MyPC'
                p.LeftKeyCode = 74; % J
                p.RightKeyCode = 75; % K
                p.EscCode = 27; % Escape button
    
            case 'Blab2'
                p.LeftKeyCode = 45; % J
                p.RightKeyCode = 46; % K
                p.EscCode = 10; % Escape button
    
            case 'Blab1' % for eyelink testing
                p.LeftKeyCode = 45; % J
                p.RightKeyCode = 46; % K
                p.EscCode = 10; % Escape button
    
            case 'Prisma'
                p.LeftKeyCode = 16; % Left buttonbox blue button (index finger)
                p.RightKeyCode = 11; % Right buttonbox blue button (index finger)
                p.EscCode = 10; % Escape button
    
            case 'Rembrandt'
                p.LeftKeyCode = 45; % J
                p.RightKeyCode = 46; % K
                p.EscCode = 10; % Escape button
        end

        % feedback
        FeedbackPresent(p);

end

close all;
