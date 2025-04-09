
n = 18; 
allOrientations = zeros(10, n); % Preallocate array for orientations
for i = 1:10
    allOrientations(i, :) = calcStimAngles(n); % Get a list of n stimulus orientations
end
disp(allOrientations)