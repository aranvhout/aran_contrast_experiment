% Configuration file listing experimental variables, including for specific machines.
% All paths should be given as relative to the current working directory

function c = config()
    % --- DEFAULT VARIABLES ---
    c.savepath = "data/test";  % Parent save folder for data
    c.tmpSavepath = "data/tmp-data";  % Path to save temporary data for experiment if script closes
    c.LeftKeyCode = 9;  % Key for 'rotate left' - F on most keyboards
    c.RightKeyCode = 13;  % Key for 'rotate right' - J on most keyboards
    c.EscKeyCode = 41;  % Key to quit the experiment
    c.initialDialogue = false;  % Whether to open the initial dialogue
    c.eyetracking = false;
    
    % --- DEFAULT DISPLAY VARIABLES ---
    % Most of these should really be overwritten for every monitor
    c.disp.screenNumber = 1;
    c.disp.Hz = 60;
    c.disp.screenWidthCm = 60;
    c.disp.screenHeightCm = 40;
    c.disp.pixPerDeg = 30;
    c.disp.calibrationFilepath = "";
    c.disp.bgColor = 127;  % Set background color to grey
    
    % --- APPLY MACHINE-SPECIFIC OVERRIDES --- 
    c.computerName = getenv('COMPUTERNAME');
    machineConfigs = genMachineConfigs();
    if isKey(machineConfigs, c.computerName); c = applyOverrides(c, machineConfigs(c.computerName)); end

    % --- AUTOMATICALLY GENERATED VARIABLES (may rely on machine overrides) --- 
    c.disp.windowRect = Screen('Rect', c.disp.screenNumber);  % size of presentation screen in local coords
    c.disp.centre = c.disp.windowRect(3:4)/2;
end

function machineConfigs = genMachineConfigs()
    % --- MACHINE-SPECIFIC OVERRIDES  ---
    
    % Rio home PC
    rioHome.eyetracking = false;
    rioHome.disp.Hz = 120;
    rioHome.disp.screenNumber = 2;
    
    % Prisma test machine
    prisma.LeftKeyCode = 35;
    prisma.RightKeyCode = 30;
    
    % Define machine conf
    machineConfigs = containers.Map();
    machineConfigs('DESKTOP-PKES4IQ') = rioHome;
    machineConfigs('prisma') = prisma;
end

% --- HELPER FUNCTIONS ---
function c = applyOverrides(c, machineSettings)
    fields = fieldnames(machineSettings);
    for i = 1:numel(fields)
        fieldName = fields{i};
        if ~isfield(c, fieldName); error(['Machine-specific field ', fieldName ' does not exist in default config.']); end
        if isstruct(machineSettings.(fieldName)) && ~isstruct(c.(fieldName)); error(['Trying to assign machine-specific struct ', fieldName, ' to non-struct default value.']); end

        % If the field is a struct in both machineSettings and c, recursively apply overrides
        if isstruct(machineSettings.(fieldName))
            c.(fieldName) = applyOverrides(c.(fieldName), machineSettings.(fieldName));
        else
            c.(fieldName) = machineSettings.(fieldName);
        end
    end
end