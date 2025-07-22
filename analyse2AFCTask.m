function analyse2AFCTask()
%  Plot psychometric curve for a given participant in the 2AFC task
%  using maximum likelihood estimation (MLE) for the cumulative distribution function (CDF).

%% INITAILISE VARIABLES 
addpath(genpath('helpers'))
beep off
close all

ppN = 1;
plotData = true;
saveSuffix = config().g.fit2AFCSuffix;  % general settings
saveData = false;


%% LOAD IN THE DATA USING THE FILEHANDLER INTO ONE BIG TABLE
fileHandler = BIDSFileHandler('data', '2AFC', 'selfTesting', '2afc.mat', ppN);
filePaths = fileHandler.allPathsInSubject(ppN);
nFiles = length(filePaths);
if nFiles == 0; error('No files found for the specified participant.'); end

T = table();
for pathIdx = 1:nFiles
    % TODO check equality of config structs across files
    c = load(filePaths{pathIdx});

    if pathIdx == 1
        % If first path, intialise config variables and table structure
        T1 = c.tInfo;
        nRows = height(T1);

        % TODO remove once you collect new data
        T1.refImage = T1.refImage(:, 1);

        % Preallocate table using columns
        T = table(size=[nRows*nFiles, width(T1)], VariableTypes=T1.Properties.VariableTypes, VariableNames=T1.Properties.VariableNames);
        T(1:nRows, :) = T1;
    else
        startIdx = nRows*(pathIdx-1)+1;
        T(startIdx:startIdx+nRows-1, :) = c.tInfo;
    end
end
T.refImage = [];  % remove because it takes up too much space
T.probeImage = [];  % remove because it takes up too much space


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

