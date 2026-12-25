# Stage 1 pilot (M1), 30 to 31 Oct 2026

Five states (AR, CA, GA, MN, NY), full study window Oct 2022 to May 2026, one fit per state and engine, run on a cloud computing service (Modal, 4 CPUs per job). Code: `scripts/lib_stage1.R`, `scripts/stan/stage1.stan`, `scripts/07_stage1_pilot.R`, report `scripts/08_stage1_pilot_report.R`. Results: `stage1/pilot/` (final), `stage1/pilot_v1/` (first attempt, kept for the record), `stage1/pilot_summary.csv`, figure 21 with its caption in `stage1/FIGURES.md`.

## What happened

First attempt (v1):

- INLA: four states fitted in 9 to 80 seconds; New York failed (Newton-Raphson did not converge; 38,782 samples, 43 percent below detection).
- Stan: ran 14 to 59 minutes per state and did not converge anywhere (R-hat 2 to 4, every draw at maximum tree depth). Cause: the state level and the mean of the site-method offsets were not separately identified, and the non-centred RW2 made the geometry worse.

Fixes:

- Stan v2: site-method offsets as a `sum_to_zero_vector`, weekly level written directly (centred RW2), since every week has many samples.
- INLA: logs centred before fitting (raw concentrations run into the millions), and a fallback setting (gaussian strategy, empirical Bayes) if the default optimiser fails.

Second attempt (v2), final:

| state | samples | below detection | series | INLA min | Stan min | Stan max R-hat (level) | INLA vs Stan correlation | Stan a1 |
|---|---|---|---|---|---|---|---|---|
| AR | 3,306 | 4 percent | 52 | 0.2 | 1.4 | 1.08 | 0.994 | -0.34 |
| CA | 22,053 | 3 percent | 148 | 0.9 | 3.2 | 1.01 | 0.9996 | -0.06 |
| GA | 4,637 | 6 percent | 57 | 0.2 | 2.1 | 1.05 | 0.9985 | -0.12 |
| MN | 11,450 | 14 percent | 71 | 7.1 | 1.0 | 1.01 | 0.903 | -0.20 |
| NY | 38,782 | 43 percent | 366 | 7.0 | 3.4 | 1.01 | 0.986 | -0.19 |

Stan v2 had no divergences and no tree-depth hits in any state. Effective sample size for the smoothness and offset scales was 51 to 337 with 4 x 500 draws, so the main runs need longer chains (about 4 x 1,000).

## Findings

1. The Bayesian state level is much better than the rough signal used in the feasibility checks: week-to-week jumpiness falls from 0.43 to about 0.15, and the correlation between weekly changes in the signal and in admissions rises from 0.29 to about 0.47 (averages over the five states).
2. Handling non-detects properly matters most at low COVID levels: in 2026 the rough signal flattens in MN and NY when most samples are below detection, while the censored model keeps tracking the fall in admissions.
3. Bigger sites are less noisy in every state (a1 below zero in all five, from -0.06 to -0.34), which confirms decision D10. INLA's version does not include this.
4. INLA is not reliable here. NY failed outright in v1. In v2 the MN fit ran with optimiser warnings and gave a visibly wrong curve (wiggly start, stops falling in 2026), although the same model fitted fine in v1. A method that breaks silently cannot be refitted unattended thousands of times.
5. After the fix, Stan is fast enough: 1 to 3.5 minutes per state for the full history.

## Decision

E1 (AGREED by Emmanuel 31 Oct 2026): use Stan (v2) as the stage 1 engine everywhere, with INLA dropped for stage 1. This reverses the modelling plan, which chose INLA for speed, because the speed gap has closed and INLA failed in two of ten fits. Stage 2 engine to be decided in M3.

Rough cost of the rolling stage 1 (M2): 45 states, refits every 4 weeks (about 35 forecast dates), about 2 to 6 minutes each with longer chains, about 100 to 200 container-hours at 4 CPUs. To be measured on a few states before launching the full run.

## M2 launch (31 Oct 2026, about 01:30)

Timing test (6 states x 3 forecast dates, realtime): 36 s per fit on average, max R-hat of the level 1.04, minimum level ESS 120; a few divergences in small early fits (AK, AR Oct 2023), so adapt_delta raised to 0.95.

Design: `scripts/09_stage1_inputs.R` (local; one publication date per sample, seed 20261030; 45 states x 139 forecast dates in `stage1/rolling_design.csv`), `scripts/10_stage1_rolling.R` (one state and mode per job, trailing 104-week window, saves after every date and resumes). Full M2 is about 12,500 fits, about 125 container-hours, about $46.

Split: the real-time and oracle fits ran as two separate cloud jobs of 12 containers each. Script 10 saves after every fit, so an interrupted run resumes by relaunching the same command.
