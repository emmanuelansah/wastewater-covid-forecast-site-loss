# Review of the finished analysis (3 to 5 Nov 2026)

A review of the finished analysis raised five problems. Fixes 1 and 2 were made by re-scoring the saved forecasts (no new model fits), under decisions S2-D12 and S2-D13 in `STAGE2_NOTES.md`, which were written before re-scoring. Scripts changed: 14, 17, 19, 20 and 21, with new `scripts/lib_boot.R` and `scripts/22_block_sensitivity.R`.

## Fix 1: block bootstrap (S2-D12)

All intervals come from a moving-block bootstrap over forecast dates with 6-week blocks. `stage2/tables/block_sensitivity.csv` shows the main intervals for blocks of 1 (the earlier method), 4, 6, 8 and 12 weeks. The intervals widen up to about 4 weeks and then stay stable, so 6 weeks lies on the plateau.

| Result | Earlier interval | Block-bootstrap interval | Conclusion |
|---|---|---|---|
| RQ1 real time, 2 weeks (0.953) | 0.940 to 0.966 | 0.933 to 0.969 | holds at every horizon |
| RQ1a share lost, 2 weeks (35%) | 27 to 44 | 26 to 44 | holds |
| RQ1b blackout, 2 weeks (0.839; 0.842 after the S2-D16 correction) | 0.816 to 0.864 | 0.799 to 0.880 (0.802 to 0.884 corrected) | holds |
| Site loss, ordered vs random | 11 of 36 exclude zero | the same 11 | holds (paired within date) |
| RQ3 published / final | all exclude 1 | all exclude 1 | holds |
| RQ3 gain larger with counts as published, 3 weeks | 0.003 to 0.019 | minus 0.001 to 0.023 | includes zero at 3 weeks |
| Brier, secondary threshold, normal reporting, 1 week (1.022) | 0.988 to 1.058 | 1.004 to 1.048 | wastewater model very slightly worse one week ahead |

## Fix 2: fallback for stale wastewater input (S2-D13)

The "no wastewater information" coding (level 0, change 0, level sd 0.001) is not neutral. With the fallback rule, which uses the admissions-only forecast when the input is stale, RQ1 changes by under 0.001 (`relative_wis_main_fallback.csv`), the 90 percent random-removal points change by 0.002 or less, and the no-sites point moves from between 1.013 and 1.018 to 1 by construction (`siteloss_curves_fallback.csv`). H2c is therefore supported as stated, and the operational advice is to switch to an admissions-only model when a network is lost.

## Fix 3: per-state table

`siteloss_by_state_h2_intervals.csv` puts block-bootstrap intervals and the full model's ratio next to the light-fit ratio. The 7 states whose verdict differs between light and full fits all have intervals that include 1 in both. With the full model, 19 of 38 states have an interval below 1 (Delaware only just) and none has an interval above 1. Per-state results are reported in three groups using the full model, not as a ranking.

## Fix 4: wording of the real-time setting

(a) The RQ1 "real time" setting refers to the wastewater input, and the hospital counts are final values. `RESULTS_NOTES.md` states this in the RQ1 definition and points to RQ3. (b) The final weekly data of `ua7e-t2fy` are released on Fridays, but NHSN also publishes a preliminary release every Wednesday (dataset `mpgq-jmmr`, "updates weekly on Wednesdays", checked 3 Dec 2026). The assumed publication lag of 4 days (`PUBLISH_LAG <- 4`, the Wednesday after the admission week) therefore matches the information available on that Wednesday, and no refits were needed.

## Fix 5: calibration rerun with state-level dispersion (S2-D14)

Stage 2 refitted for A and WR (normal reporting, h 1 to 3, all 109, 107 and 105 scored dates) with a separate, partially pooled dispersion per state (`scripts/stan/stage2_v2.stan`, output `stage2/fc_v2/`, scored by `scripts/23_calib_score.R`, figure 35). 642 fits, no errors, no divergences, largest R-hat 1.046. Result: coverage did not improve (80 percent ranges further from 80 percent in 5 of 6 model and horizon cells, for example wastewater model 2 weeks ahead 0.748 to 0.741); WIS very slightly better (v2/v1 0.996 to 0.998). Under the rule fixed in advance, v1 stays for RQ1 and v2 is a sensitivity analysis. The wastewater gain is unchanged (WR/A 0.964, 0.952, 0.948 under v2 against 0.966, 0.953, 0.948 under v1). Details in `CALIB_RESULTS.md`. The narrow ranges are therefore reported as a limitation, and no claims of absolute coverage are made.

## Remaining limitations

- The stage 1 uncertainty of the wastewater change is not carried into stage 2, because that would need stage 1 reruns.
- The horizontal axis of figure 29 is not to scale between 25, 10 and 0 percent, as stated in its caption.
- Phases are defined from realised admissions.
- Stale rows enter stage 2 training with the registered coding.
