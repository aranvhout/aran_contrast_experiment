function img = makeTriangle(side_length,c_tri,c_bgr)

% This function generates a (filled) equilateral triangle with the
% specified side length and fill color. By default, the triangle points up.
%
% side_length = length of sides in pixels
% c_tri = color of triangle
% c_bgr = color of background
%
% Created by Laura Geurts 2017/06/21 

x_range = linspace(-side_length/2, side_length/2, side_length);

y_length = sqrt(side_length.^2 - (side_length/2).^2);
y_range = linspace(0, y_length, y_length);

[x,y] = meshgrid(x_range, y_range);

th = cart2pol(x,y);

tri = th <= 2 * pi/3 & th >= pi/3;

img = tri * c_tri;
img(~tri) = c_bgr;

end