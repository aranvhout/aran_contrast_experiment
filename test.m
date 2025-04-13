width = 10;
frequency = 2;
angle = 0;
phase = 0;

[X,Y] = meshgrid(0:(width-1), 0:(width-1));

% Convert frequency from cycles/pixel to cycles/image
frequency = frequency * width;

% Calculate orientation of each point
orientation = X*sin(angle) + Y*cos(angle);

img = (sin((frequency * orientation) - phase));