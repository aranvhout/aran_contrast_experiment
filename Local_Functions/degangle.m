function degang = degangle(ori, IsDirection)
 
% Returns the acute angle in degrees between each pair of orientations in a 
% matrix <ori> (or directions, if IsDirection is turned on), which must
% have 2 colums or 2 rows. If the matrix is 2 x 2, it will be assumed that
% each row contains a pair of orientations.
%
% The function returns signed angles, relative to the orientations in the
% first column/angle. Thus, the pair [10 -70] has an angle between it of
% -80 degrees, whereas the pair [160 40] has an angle of 60 degrees.

if nargin < 2, IsDirection = false; end

if ~any(size(ori)==2) || length(size(ori)) > 2
    error('Input matrix must be 2D and have either 2 rows or 2 colums.');
else
    if size(ori, 1) == 2 && ~(size(ori,2)==2)
        transpose = true; 
    else
        transpose = false;
    end
end

thetas = ori / (180+180*IsDirection) * 2*pi;

radang = angle(exp(1i * diff(thetas, [], 2 - transpose))); %If transpose is true, the difference will be taken along the rows rather than the columns
degang = radang / (2*pi) * (180+180*IsDirection);


end

