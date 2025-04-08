function img = makeDecDot(im_r,dot_ecc,dot_r,dot_col,bgr_col)

% This function creates a grid containing a dot at a given eccentricity, by
% default in a straight line to the left of the center of the grid
%
% Usage: img = makeDecDot(im_r,dot_ecc,dot_r,dot_col,bgr_col)
% im_r: radius (half width) of the full image/grid, in pixels
% dot_ecc: eccentricity at which the dot should appear, in pixels
% dot_r: radius of the dot, in pixels
% dot_col: color of the dot
% bgr_col: color of the background

range_x = linspace(-im_r + dot_ecc, im_r + dot_ecc, im_r); % Shift the grid so that zero is where you want to center the dot
range_y = linspace(-im_r, im_r, im_r);

[x,y] = meshgrid(range_x, range_y);

[th,r] = cart2pol(x,y); 

dot = r <= dot_r;

img = ones(size(x)) * bgr_col;
img(dot) = dot_col;

end