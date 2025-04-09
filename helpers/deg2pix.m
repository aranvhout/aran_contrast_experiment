function pix = deg2pix(deg, pixPerDeg)
    % Divide by 2 before rounding off and then mulitplying by two again to make sure we end up with an even number
    % This is needed to position the line exactly in the center of the screen (which also has an even number of pixels)
    pix = 2 * round((deg * pixPerDeg) / 2);