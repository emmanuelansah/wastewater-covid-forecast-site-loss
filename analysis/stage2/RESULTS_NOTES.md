# Stage 2 results (RQ1, RQ1a, RQ1b)

Produced by `scripts/14_stage2_score.R` (tables in `stage2/tables/`, figures 24 to 28 with captions in `stage2/FIGURES.md`). All 15 stage 2 jobs finished: 1,581 Stan fits, no errors, one divergent fit (A, blackout 4, 1 week ahead), no R-hat above 1.05 (`fit_diagnostics.csv`). Scored: 45 states and 109 forecast weeks from October 2023 to May 2026, leaving out weeks touched by the 2024 NHSN reporting gap (D1). Error is the weighted interval score (WIS) on the log scale. Ratios are the wastewater model's error over the admissions-only model's error on the same rows, with 90 percent intervals from a moving-block bootstrap over forecast weeks (6-week blocks, S2-D12). With the fallback rule for stale wastewater inputs (S2-D13) the ratios change by less than 0.001.

## RQ1: does the wastewater signal help?

"Real time" refers to the wastewater input, which uses only samples published by the Wednesday after the last admission week. NHSN publishes preliminary hospital counts on that Wednesday, so the setting matches a forecast made on that day. The hospital counts used for fitting and scoring are the final, revised values. RQ3 (`VINTAGE_RESULTS.md`) shows that errors are 5 to 13 percent larger when models are fitted on counts as first published, while the wastewater gain is slightly larger.

The wastewater signal helps modestly, and the intervals exclude no effect at every horizon.

| Weeks ahead | Real time (WR) | Oracle (WO) | Flat baseline (P) |
|---|---|---|---|
| 1 | 0.966 (0.954 to 0.976) | 0.944 (0.931 to 0.955) | 1.067 |
| 2 | 0.953 (0.933 to 0.969) | 0.928 (0.906 to 0.949) | 1.038 |
| 3 | 0.948 (0.918 to 0.971) | 0.924 (0.894 to 0.951) | 1.028 |

On the count scale the real-time ratios are 0.972, 0.951 and 0.930. The Bayesian model gives slightly more gain than the screening regressions of the feasibility checks (0.96 to 0.98 in real time), within the range the checks predicted. The gain grows with horizon.

By phase (real time): rising weeks 0.97, 0.90 and 0.90; falling weeks 0.97, 0.92 and 0.92; flat weeks 0.97, 0.99 and 0.97 at 1, 2 and 3 weeks ahead. The gain at 2 and 3 weeks is concentrated in rising and falling weeks, as the feasibility checks suggested.

By state: the point estimate favours wastewater in 40 of 45 states at 2 weeks. The gain barely depends on population coverage (rank correlation of the error ratio with coverage -0.04; grouped 0.96, 0.95 and 0.95 for coverage under 25, 25 to 50 and over 50 percent) or on agreement between sites within a state (low agreement 0.96 to 0.98, middle and high 0.94 to 0.96). Both stratifiers were fixed before scoring (D12 and D18).

## RQ1a: cost of the reporting delay

Share of the oracle gain lost because wastewater results reach the public data about 12 days after collection: 39 percent at 1 week (90 percent interval 30 to 48), 35 percent at 2 weeks (26 to 44) and 32 percent at 3 weeks (20 to 45). This matches the 30 to 40 percent of the feasibility checks. Shortening the delay would therefore recover part of the gain.

## RQ1b: backup value in a hospital reporting blackout

With the latest 4 weeks of admissions missing, the wastewater signal cuts error by 17, 16 and 15 percent (ratios 0.835, 0.842 and 0.851; intervals between 0.79 and 0.90), against 3 to 5 percent with normal reporting. On the count scale the ratio is about 0.82 at every horizon. In rising weeks of a blackout the 1-week ratio is 0.75. This is the largest effect in the study, and it is larger than in the feasibility screening (about 10 percent). These values come from the corrected blackout runs (S2-D16); the earlier ones were 0.829, 0.839 and 0.847.

## Calibration

The 80 percent intervals contain 74 to 75 percent of outcomes for the wastewater model and 75 to 76 percent for the admissions-only model, and the 50 percent intervals 44 to 48 percent. Both models are slightly overconfident to the same degree, so the comparison between them is fair, but neither reaches nominal coverage. Under a blackout the admissions-only model's 80 percent coverage stays near 76 percent while its WIS rises sharply. A rerun with state-specific dispersion did not improve coverage (`CALIB_RESULTS.md`).

## Interpretation

1. The two-stage Bayesian model gives a small but consistent real-time gain of 3 to 5 percent. This is compatible with the CDC Center for Forecasting and Outbreak Analytics (CFA) and New York State studies that reported no clear gain, because the gain is small and a third of it is lost to the reporting delay.
2. The strongest case for wastewater surveillance is resilience. When hospital reporting fails, as it did in 2024, wastewater cuts forecast error by 15 to 17 percent.
3. Population coverage does not predict the gain, consistent with the site-loss result (RQ2) that many sites can be lost before the gain changes.
