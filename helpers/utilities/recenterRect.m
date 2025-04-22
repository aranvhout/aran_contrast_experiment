function Bb = recenterRect(Bb, transformation)
%RECENTERRECT Modify a centered rect and then recenter it
arguments
    Bb (1, 4) {mustBeNumeric}   % Bounding box of the rect [x1, y1, x2, y2]
    transformation (1, 1)       % Function handle for the transformation to apply to the rect
end

% First we center the rect around the origin
screenCenter = [Bb(1) + (Bb(3)-Bb(1))/2, Bb(2) + (Bb(4)-Bb(2))/2];
Bb = Bb - [screenCenter, screenCenter];

% Then we apply the transformation to the rect
Bb = transformation(Bb);

% Finally we recenter the rect around the origin again
Bb = Bb + [screenCenter, screenCenter];

end