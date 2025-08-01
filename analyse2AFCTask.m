function analyse2AFCTask()
%  Plot psychometric curve for a given participant in the 2AFC task
%  using maximum likelihood estimation (MLE) for the cumulative distribution function (CDF).

%% INITAILISE VARIABLES 
addpath(genpath('helpers'))
beep off
close all

% TODO put this in a config file, and then streamline this file and load it automatically at the end of initialise2AFC. Have it just generate the figure automatically.
% Then you can even pass in a filehandler.
% Then we can move the eyetracking extraction logic in a separate function and call it with a list of files?
% Talk to Tom about the .JSON and the like documenting the order of operations bascially.
% Also want to check Luis' 2AFC data and see if it's consistent / i.e. how many no responses did we get?
ppN = 2;
rootFolder = 'data';
baseFolder = '2AFC';
fileSuffix = '2afc.mat';
projectName = 'exp1Pilot';

saveSuffix = config().g.fit2AFCSuffix;  % where to save the file to from general settings 
plotData = true;
saveData = false;


%% LOAD FILEHANDLER and get data
fileHandler = BIDSFileHandler(rootFolder, baseFolder, projectName, fileSuffix, ppN);
filePaths = fileHandler.allPathsInSubject();
T = loadDataAsTable(filePaths);


%% investigate different contrast level
% Calculate the miss rate
missRate = sum(isnan(T.respClockwise))/length(T.respClockwise);
fprintf('Total miss rate = %.3f\n', missRate);

levels = unique(T.intervalOriDiff);
nL = length(levels);

% Calculate nCorrect for each level
isCorrect = (T.isClockwise == T.respClockwise);
% NOT PLOTTING IN THE RIGHT DIRECTION 

nPerLvl = zeros(nL, 1);
nCorrectPerLvl = zeros(nL, 1);
nClockwisePerLvl = zeros(nL, 1);
for i = 1:nL
    nPerLvl(i) = sum(T.intervalOriDiff == levels(i));
    nCorrectPerLvl(i) = sum(isCorrect(T.intervalOriDiff == levels(i)));
    nClockwisePerLvl(i) = sum(T.respClockwise(T.intervalOriDiff == levels(i)));
end
pCorrect = nCorrectPerLvl ./ nPerLvl;
pClockwise = nClockwisePerLvl ./ nPerLvl;

% Fit the data using MLE
f0 = [0, 1];  % initial guess for [mu, sigma]
[params, sigmaCI, MLE] = MLECDF(levels, nClockwisePerLvl, nPerLvl, f0);
mu = params(1); sigma = params(2);
 
fprintf('mle fitted sigma = %.3f, fitted mu = %.3f\n', sigma, mu);
fprintf('95%% CI for sigma: [%.3f, %.3f]\n', sigmaCI(1), sigmaCI(2));


%% Save the results
if saveData
    savePath = fileHandler.genSubjectPath(suffix=saveSuffix);
    save(savePath, 'mu', 'sigma', 'sigmaCI', 'MLE', 'levels', 'pClockwise', 'nPerLvl', 'nClockwisePerLvl', 'pCorrect', 'nCorrectPerLvl', 'T');
end


%% Plot the data
if plotData
    nexttile;
    xVals = -12:0.1:12;
    plot(xVals, normcdf(xVals, mu, sigma));

    hold on
    scatter(levels, pClockwise, 30*nPerLvl, 'filled');
    xlim([xVals(1), xVals(end)]);
    xlabel('Orientation difference');
    ylabel('Proportion of report target stimulus more clockwise');
    title(sprintf(...
        'sigma_{fitted} = %.3f, \\mu_{fitted} = %.3f', sigma, mu ...
    ));
    sgtitle(['Subject ' ppN]);
end


%% EXTRACT EYETRACKING DATA
extractEdf = false;
eyetrackerSuffix = 'ET-2AFC.edf';
saveFolder = 'raw';

if extractEdf
    outFolder = fullfile(rootFolder, projectName, saveFolder, 'asc-ET');
    % Only continue if the output folder does not exist, because if it does & contains files the script will run forever
    if ~exist(outFolder, 'dir')
        mkdir(outFolder)

        eyetrackerHandler = BIDSFileHandler(rootFolder, baseFolder, projectName, eyetrackerSuffix, ppN);
        eyetrackerFilePaths = eyetrackerHandler.allPathsInSubject();
        
        % Iterate through each eyetracker file path and write to .asc file
        for path = eyetrackerFilePaths
            % Get the subject, sesion and run number from the file path
            [~, name, ~] = fileparts(path);
            tokens = regexp(name, 'sub-(\d+)|_ses-(\d+)|_run-(\d+)', 'tokens');
            codes = [tokens{:}];
            idStr = sprintf('sub-%s, ses-%s, run-%s', codes(1), codes(2), codes(3));  % Assuming single session and run for simplicity
            
            % Run the conversion command (must have edf2asc.exe installed and in PATH)
            [~, cmdout] = unix(['edf2asc -p ', outFolder, ' ', char(path)]);
        
            if contains(cmdout, 'Converted successfully')
                fprintf([idStr, ' converted sucessfully.\n']);
            else
                fprintf(['\nWarning: ', idStr, ' edf file not properly transferred.\n']);
            end
        end
    end
end