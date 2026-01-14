
## Setting up participants
- To set up each participant you should first ensure that `g.projectName` in `config.m` is set correctly.
- For each new participant you should use the `ppJson` class functions. For Rio's current experiments:
    - To create a behavioral pilot participant file (1 session of 16 practice blocks, 2 sessions of 16 performance thresholded blocks), you should use `ppJson.createBeh(n)` where `n` is your participant number.
    - To create an fMRI participant file (1 beh session, 1 retinotopy session, 3 fMRI sessions), use `ppJson.createMRI(n)` where `n` is again the participant number.
- To add a performance threshold value to either participant file, use `ppJson.update(n)` where `n` is the participant number. Ensure the project name is correctly set before calling this function as it will update that participant number for that project.