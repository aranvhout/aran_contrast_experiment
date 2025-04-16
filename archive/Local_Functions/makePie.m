function img = makePie(r_img,w_sl,c_pie,c_sl,c_bgr,ang,fill_ccw)

% img = makePie(r_img,w_sl,c_pie,c_sl,c_bgr,ang,ori,fill_ccw)
%
% This function generates a pie shaped texture. One end of the "pie" is
% marked with a line to indicate that this is the edge that stays fixed
% (location-wise) as the size (angle) of the pie increases. This starting
% line will be oriented as specified by the variable ori. By default the
% pie extends clockwise or counter-clockwise from the starting line, though
% this can be changed by setting 'fill_cw' to 1.
%
% Created by Laura Geurts, 2017/06/15
%
% r_img = radius of the total image in pixels
% w_sl = width of the start line of the pie in degrees
% c_pie = color of the pie
% c_sl = color of the start line of the pie
% c_bgr = background color
% ang = angular size (in degrees) of the filled part of the pie
% fill_ccw = if set to 1, the pie will be filled in the counter-clockwise direction
% (default is clockwise)

if nargin < 7; fill_ccw = 0; end

range_xy = linspace(-r_img, r_img, 2*r_img); 
[x,y] = meshgrid (range_xy,range_xy); % create a meshgrid as large as the desired output image

[th,r] = cart2pol(x,y); % get cartesian coordinates (theta/angle and r/eccentricity)

th = th / pi * 180;

th = mod(th, 360); % transform th to have zero at the desired orientation and make it range from 0 to 2pi

if fill_ccw
    th = 360 - th; % invert the direction in which the pie is filled (w.r.t. the start line)
    th = mod(th, 360);
end

img = c_bgr * ones(2 * r_img); % make image grid, background color

pie = th <= ang & r <= r_img; % define the pie (filled part) (pixels)
img(pie) = c_pie; % change color of the pie pixels to c_pie

sl = abs(y)<=w_sl & x >= 0 & r <= r_img; % define pie start line (pixels)
img(sl) = c_sl; % change color of start line pixels to c_sl


end