% Pilot experiment - wrap up version

% Created on Mon Feb 26 10:11:03 2024

% @author: yuxdai


%% set environment
addpath('Local_Functions')
addpath('Calibration')
addpath('/home/viscomp/matlab_toolboxes/stats/stats')

if ~exist('tmp','dir')
    mkdir('tmp')
end

n_run = 18; % number of runs

%% input parameters
subjID = input('Subject Number?: ', 's');
% training = input('Training? (y/n): ', 's');
ref_orientation = input('Reference Orientation? (22.5/157.5): ', 's');
situation = input('Experiment situation? (MyPC/Rembrandt/Blab2/Prisma): ', 's');
contrast = input('Contrast Level? (3 level in decimal form, seperate by comma(,)): ', 's');
% sess = input('Session? (1-6): ', 's'); % each session has 5 runs
% sess = str2double(sess);

% convert contrast to list
contrast = contrast(~isspace(contrast));
contrast_level = strsplit(contrast, ',');
contrast_level = str2double(contrast_level);

%% construct design matrix
sub_designMat = sprintf('tmp/design_matrix_sub%s.mat', subjID);
if exist(sub_designMat, 'file')
    load(sub_designMat);
else
designMat = gen_designMat(contrast_level, 30, str2double(ref_orientation));
save(sub_designMat, 'designMat');
end

%% run experiment
% for runNr = (sess-1)*5+1:sess*5
for runNr = 1:n_run
    % construct structure
    p = struct;
    p.runNr = runNr;
    p.SubjectID = subjID;
    p.Situation = situation;
    p.contrast_level = contrast_level;

    p.designMat = designMat;
    p.run_designMat = p.designMat([p.designMat.run] == p.runNr);
    % random seed
    rng('shuffle');
    p.RandSeed = rng;
    
    monitorInfo = GetMonitorInfo(p.Situation);

    p.ScrNum = monitorInfo.scrnum;
    p.FrameRate = monitorInfo.frameHz;
    p.ScrPixPerDeg = monitorInfo.pixPerDeg;
    windowRect = monitorInfo.bigRect;
    p.CalibFile = monitorInfo.calib_file;

    % run experiment
    run_exp_contrast(p)

end
