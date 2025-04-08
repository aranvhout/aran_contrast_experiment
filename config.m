% Configuration file listing experimental variables, including for specific machines.
% All paths should be given as relative to the current working directory

function c = config()
    % --- DEFAULT VARIABLES ---
    c.savepath = "data/test";  % Parent save folder for data
    c.tmpSavepath = "data/tmp-data";  % Path to save temporary data for experiment if script closes
    c.LeftKeyCode = 9;  % Key for 'rotate left' - F on most keyboards
    c.RightKeyCode = 13;  % Key for 'rotate right' - J on most keyboards
    c.EscKeyCode = 41;  % Key to quit the experiment
    

    % --- MACHINE-SPECIFIC OVERRIDES  ---
    machineConfigs = containers.Map();
    % Rio home PC
    machineConfigs('DESKTOP-PKES4IQ') = struct(...
        ...
    );
    % Prisma test machine
    machineConfigs('prisma') = struct(...
        'LeftKeyCode', 35, ...
        'RightKeyCode', 30 ...
    );
    % Apply overrides
    c = applyOverrides(c, machineConfigs);
    
end


% --- HELPER FUNCTIONS ---
function c = applyOverrides(c, machineConfigs)
    computerName = getenv('COMPUTERNAME');
    if isKey(machineConfigs, computerName)
        machineSettings = machineConfigs(computerName);
        fields = fieldnames(machineSettings);
        for i = 1:numel(fields)
            c.(fields{i}) = machineSettings.(fields{i});
        end
    end
end