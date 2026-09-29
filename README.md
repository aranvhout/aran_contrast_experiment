
## User commands for initialising new participants
- For each new participant you should use the `ppJson` class functions. For Rio's current experiments:
    - To create a behavioral pilot participant file (1 session of 16 practice blocks, 2 sessions of 16 performance thresholded blocks), you should use `ppJson.createBeh(subID)`.
    - To create an fMRI participant file (1 behavioral session, 1 retinotopy session, 3 fMRI sessions), use `ppJson.createMRI(subID)`.
