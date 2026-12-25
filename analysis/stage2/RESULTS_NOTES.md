# Stage 2 results (RQ1, RQ1a, RQ1b)

Written 1 Nov 2026 from `scripts/14_stage2_score.R` (tables in `stage2/tables/`, figures 24 to 28 with captions in `stage2/FIGURES.md`). All 15 stage 2 jobs finished: 1,581 Stan fits, no errors, one divergent fit (A, blackout 4, 1 week ahead), no R-hat above 1.05 (`fit_diagnostics.csv`). The six hospital-only (A) runs were done on Modal, except A blackout 0 at 1 week ahead, which the lab machine also completed and whose copy is the one used. Scored: 45 states, 109 forecast weeks from Oct 2023 to May 2026, leaving out weeks touched by the 2024 NHSN reporting gap (D1). Error is WIS on the log scale; ratios are sewage model over hospital-only model, with 90 percent intervals from a bootstrap over forecast weeks.

Update 4 Nov 2026 (review fixes, `REVIEW_FIXES.md`): intervals are now from a moving-block bootstrap (6-week blocks, S2-D12), which widens them by about 1.5 to 1.8 times; every conclusion below still holds. The table shows the new intervals. With the fallback rule for stale wastewater inputs (S2-D13) the ratios change by less than 0.001.

## RQ1: does the sewage signal help?

Definition (added 4 Nov 2026): "real time" refers to the sewage input only, which uses samples published by the Wednesday after the last admissions week. The hospital counts are the final, revised values for every week, not the counts as first published; RQ3 (`VINTAGE_RESULTS.md`) shows that errors are 5 to 13 percent larger on first-published counts while the sewage gain is slightly larger. The hospital data are released on Fridays (`REVIEW_FIXES.md`, fix 4), so the setting is a Friday forecast with sewage results two days staler than necessary, which is conservative for RQ1.

Yes, modestly, and the intervals exclude no effect at every horizon.

| weeks ahead | real time (WR) | oracle (WO) | flat baseline (P) |
|---|---|---|---|
| 1 | 0.966 (0.954 to 0.976) | 0.944 (0.931 to 0.955) | 1.067 |
| 2 | 0.953 (0.933 to 0.969) | 0.928 (0.906 to 0.949) | 1.038 |
| 3 | 0.948 (0.918 to 0.971) | 0.924 (0.894 to 0.951) | 1.028 |

On the count scale the real-time ratios are 0.972, 0.951 and 0.930. The full Bayesian model gives slightly more gain than the screening regressions of the feasibility checks (0.96 to 0.98 real time), in the range the checks predicted. The gain grows with horizon.

By phase (real time): rising weeks 0.97, 0.90, 0.90; falling weeks 0.97, 0.92, 0.92; flat weeks 0.97, 0.99, 0.97. The 2 and 3 week gain is concentrated in turning periods, as the checks suggested (about 10 percent).

By state: 40 of 45 states helped at 2 weeks. Gain barely depends on population coverage (rank correlation -0.04; grouped 0.96, 0.95, 0.95 for under 25, 25 to 50 and over 50 percent) or on within-state site agreement (low 0.96 to 0.98, middle and high 0.94 to 0.96). The stratifiers were fixed in advance (H2d, D13) and show no strong gradient.

## RQ1a: cost of the reporting delay

Share of the oracle gain lost because sewage results reach the public data about 12 days after collection: 39 percent at 1 week (90 percent interval 30 to 48), 35 percent at 2 weeks (26 to 44), 32 percent at 3 weeks (20 to 45). This matches the 30 to 40 percent of the feasibility checks. Halving the delay would plausibly recover a meaningful part of a small gain, which is the policy-relevant reading.

## RQ1b: backup value in a hospital reporting blackout

With the latest 4 weeks of admissions missing, the sewage signal cuts error by 17, 16 and 15 percent (ratios 0.829, 0.839, 0.847; block-bootstrap intervals 0.79 to 0.89), against 3 to 5 percent with normal reporting. On the count scale 0.81 at every horizon. In rising weeks of a blackout the 1-week ratio is 0.75. This is the strongest result and confirms the feasibility screening (about 10 percent, now larger).

## Calibration

80 percent intervals contain 74 to 75 percent of outcomes for the sewage model and 75 to 76 percent for the hospital-only model, 50 percent intervals 44 to 48 percent: both models are slightly overconfident to the same degree, so the comparison is fair, but the paper should report it and not claim nominal coverage. Under blackout the hospital-only model's 80 percent coverage stays near 77 percent while its WIS rises sharply.

## Reading for the paper

1. Headline: a properly propagated Bayesian two-stage model gives a small, real gain (3 to 5 percent) in real time, which is consistent with CFA and New York reporting "no net gain" with cruder comparisons: the gain is small and a third of it is eaten by the reporting delay.
2. The case for sewage surveillance is resilience: when hospital reporting fails, as it did in 2024, it cuts forecast error by about 15 to 19 percent.
3. Coverage does not predict the gain, which anticipates the site-loss result (RQ2): many sites can be lost before the gain moves.
