function image = regenerateGaborImageFromData(trialTable, pix)
    arguments
        trialTable (:, :) table     % Table slice containing the trial that you want to recreate the Gabor image for
        pix (1, 1) struct           % Structure containing pixel settings for the run you're analying
    end

    gHandler = GaborHandler(pix.stimOuterRad, pix.stimInnerRad, pix.stimFadeRange);
    image = gHandler.imageFromMask(pix.stimSpatialFrequency, trialTable.stimOrientation, trialTable.stimPhase);