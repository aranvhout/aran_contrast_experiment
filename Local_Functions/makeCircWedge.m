function img = makeCircWedge(im_r,wdg_w_min,wdg_w_max,wdg_col,bgr_col,symmetric)

% This function creates a circular wedge image
% There are two options:
% - either the outline of the wedge is a perfect circle and as the wedge
% becomes wider the inner radius decreases (as in Hebart & Haynes, 2014)
% - or the center of the wedge is a perfect circle and both the outer
% radius increases while the inner radius decreases as the width increases
% (so the wedge increases symmetrically with a circle as its midline)
% 
% Usage: img = makeCircWedge(im_r,wdg_w_min,wdg_w_max,wdg_col,bgr_col,symmetric)
% - im_r: radius (half width) of the total image (in pixels)
% - wdg_w_min: width of the wedge at its narrowest point (diameter, pix)
% - wdg_w_max: width of the wedge at its widest point (diameter, pix)
% - wdg_col: wedge color
% - bgr_col: background color
% - symmetric: whether the wedge increases symmetrically or asymmetrically
% (i.e. whether its midline or its outline is equal to a circle)
%
% Created by Laura Geurts, 2017/06/20

if nargin < 6; symmetric = 0; end

xy_range = linspace(-im_r, im_r, 2 * im_r);
[x,y] = meshgrid(xy_range, xy_range);

[th,ecc] = cart2pol(x,y); % compute polar angle (th) and eccentricity

th = th + pi; % rescale th from -pi:pi to 0:2*pi

wdg_w_diff = wdg_w_max - wdg_w_min;

 if symmetric
     outer_lim = im_r + (th/(2*pi) - 1) * wdg_w_diff/2;
     inner_lim = im_r - (wdg_w_min + wdg_w_max)/2 - th/(2*pi) * wdg_w_diff/2;
     
 else
     outer_lim = im_r;
     inner_lim = outer_lim - wdg_w_min - wdg_w_diff * th/(2 * pi);
 end

wedge = ecc <= outer_lim & ecc >= inner_lim;

img = ones(size(x)) * bgr_col;
img(wedge) = wdg_col;

end