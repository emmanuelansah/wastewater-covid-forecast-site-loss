# M2: rolling stage 1, 31 Oct 2026

Stan v2 refitted for 45 states at each of 139 weekly forecast dates (7 Oct 2023 to 30 May 2026), twice: real time (only samples published by the forecast day, D16) and oracle (every sample collected by the end of the last admissions week, D19). 12,510 fits, no errors, 32 s per fit on average. Scripts 09 (inputs), 10 (fits, Modal), 11 (report, local). Results: `stage1/rolling/<mode>/<state>.rds` (every fit's weekly levels and diagnostics), `stage1/rolling_signal.csv` (the latest-week estimate at each forecast date: the stage 2 input), tables in `stage1/tables/`, figures 22a to 22c and 23 with captions in `stage1/FIGURES.md`.

The fits ran on a cloud computing service (Modal).

## Findings

1. The real-time signal follows admissions in most states (figures 22a to 22c). The match between weekly changes of the latest-week signal and of admissions is typically 0.22 in real time and 0.27 with instant results (figure 23), far below the 0.47 seen when the whole history is smoothed after the fact (pilot): the estimate for the newest week is the weakest part of the curve, which is what a forecaster has to use.
2. The reporting delay lowers that match in 29 of 45 states. In the rest the real-time signal does slightly better, possibly because the newest samples are few and noisy and the delay leaves them out (not tested).
3. The real-time signal matches next week's admissions change less well than this week's (typical 0.15 against 0.22): little head start on its own, consistent with finding 18 and the feasibility checks.
4. Weak states: MT (negative in real time), CO, WV, AK, OR, NV, ME, TN. Best: WI, PA, AZ, IN, NC, NY, IL.

## Convergence

Fits whose weekly level has a maximum R-hat above 1.05: 549 of 6,255 real time, 510 of 6,255 oracle (about 8 percent), concentrated in small states (UT 91 of 139, DE 82, TN 69, ME 42, AR 39, ID 35). About 4 percent of all weekly estimates, and about 4 percent of the latest 4 weeks, exceed 1.05. Divergences in 149 and 143 fits, mostly SD, AK, AR, TN.

Fix: the flagged fits were refitted with 4 chains of 1,000 warm-up and 1,000 sampling draws and adapt_delta 0.99 (script 10 in mode `flagged`, output `stage1/rolling_refit/`). After refitting, and after the design was extended to 183 forecast dates from December 2022 (S2-D1), a level R-hat above 1.05 remained in 205 real-time and 198 oracle state-weeks of 8,235 (2.5 percent).

