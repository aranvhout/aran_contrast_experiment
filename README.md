
## User commands for initialising new participants
- To set up each participant you should first ensure that `g.projectName` in `config.m` is set correctly.

- For each new participant you should use the `ppJson` class functions. For Rio's current experiments:
    - To create a behavioral pilot participant file (1 session of 16 practice blocks, 2 sessions of 16 performance thresholded blocks), you should use `ppJson.createBeh(subID)`.
    - To create an fMRI participant file (1 behavioral session, 1 retinotopy session, 3 fMRI sessions), use `ppJson.createMRI(subID)`.
- To add a performance threshold value to either type of participant file, use `ppJson.genThreshold(subID, sesID)`. Ensure the project name is correctly set before calling this function as it will update that participant number for that project. Also ensure that the `g.pCorrect` structure is set to contain the desired precentage correct for the narrow and wide thresholds.