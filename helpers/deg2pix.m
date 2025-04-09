function pix = deg2pix(deg, pixPerDeg)
    % Ensures the stimulus is an even number - done for pixel symmetry?
    pix = 2 * round((deg * pixPerDeg) / 2);