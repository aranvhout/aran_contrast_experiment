function tr = textRect(pos)
%%%TEXTRECT Create a rectangle for centring text within. Rectangle is created with size 0, so that text is centred within the rectangle.
tr = repmat(pos, 1, 2);  % we repeat it to create one with size 0, so the center = the coordinates we give
end