% Configuration file listing experimental variables, including for specific machines.
% All paths should be given as relative to the current working directory

function [c, d] = config()

% --- DEFAULT VARIABLES ---
% Path variables
c.savepath = "data/test";  % Parent save folder for data
c.tmpSavepath = "data/tmp-data";  % Path to save temporary data for experiment if script closes
c.debugSavepath = "data/debug-files";  % Path for the debug save files to be stored

% Keycode variables
c.leftKeyCode = 9;  % Key for 'rotate left' - F on most keyboards
c.rightKeyCode = 13;  % Key for 'rotate right' - J on most keyboards
c.escKeyCode = 41;  % Key to quit the experiment

c.font = 'Verdana';
c.degTextSize = 0.75;

% Options when running
c.skipDialogue = true;  % Whether to open the initial dialogue
c.skipSync = 0;
c.eyetracking = false;
c.inScanner = false;
c.trainingMode = true;
c.askConfidence = true;

% --- DEFAULT DISPLAY VARIABLES ---
% Most of these should really be overwritten for every monitor
d.screenNumber = 1;
d.framerate = 60;
d.screenWidthCm = 60;
d.screenHeightCm = 40;
d.pixPerDeg = 30;
d.calibrationFilepath = "";
d.bgColor = 127;  % Set background color to grey


% --- APPLY MACHINE-SPECIFIC OVERRIDES --- 
c.computerName = getenv('COMPUTERNAME');
machineConfigs = genMachineConfigs();
if isKey(machineConfigs, c.computerName); c = applyOverrides(c, machineConfigs(c.computerName)); end


% --- AUTOMATICALLY GENERATED VARIABLES (may rely on machine overrides) --- 
c.pixTextSize = round(c.degTextSize * d.pixPerDeg);
if c.skipSync > 0; Screen('Preference', 'SkipSyncTests', c.skipSync); end

rng('shuffle');
c.RandSeed = rng;

end



function machineConfigs = genMachineConfigs()
    % --- MACHINE-SPECIFIC OVERRIDES  ---
    
    % Rio home PC
    rioHome.eyetracking = false;
    rioHome.disp.framerate = 120;
    rioHome.disp.screenNumber = 2;
    rioHome.skipSync = 2;
    rioHome.escKeyCode = 27;
    rioHome.leftKeyCode = 70;
    rioHome.rightKeyCode = 74;
    
    % Prisma test machine
    prisma.leftKeyCode = 35;
    prisma.rightKeyCode = 30;
    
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