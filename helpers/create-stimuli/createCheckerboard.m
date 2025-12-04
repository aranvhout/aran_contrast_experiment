function img = createCheckerboard(radius, checkSizePolarCoords, sector)
arguments
    radius
    checkSizePolarCoords
    sector = [-180, 180]
end
%img = createCheckerboard(radius, sector, checkSizePolarCoords)
% Returns a bitmap image of a radial checkerboard pattern.
% The image is a square of 2*OuterRadius pixels.
%
% Parameters of wedge:
%   radius :    eccentricity of radii in pixels = [outer, inner] 
%   sector :    polar angles in degrees = [start, end] from -180 to 180
%   checkSizePolarCoords :      size of checks in log factors & degrees respectively = [eccentricity, angle]
%

radius = [radius 0];  % not sure why it's like this? 
checkerboard = [0 255; 255 0];
img = ones(2*radius(1), 2*radius(1)) * 127;

% Loop through grid and generate pixels
for x = -radius : radius 
    for y = -radius : radius 
        [th r] = cart2pol(x,y);
        th = th * 180/pi;     
        if th >= sector(1) && th < sector(2) && r < radius(1) && r > radius(2)
            img(y+radius(1)+1, x+radius(1)+1) = ...
            checkerboard(mod(floor(log(r)*checkSizePolarCoords(1)),2) + 1, mod(floor((th + sector(1))/checkSizePolarCoords(2)),2) + 1); 
        end
    end
end

img = flipud(img);

img = uint8(img);

end