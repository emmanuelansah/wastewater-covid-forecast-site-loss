# Review fixes (3 to 4 Nov 2026, laptop)

A review of the finished analysis (after the Tulane PC run) raised five problems. Two were fixed by re-scoring the saved forecasts (no new model fits); decisions S2-D12 and S2-D13 in `STAGE2_NOTES.md` were written before re-scoring. Scripts changed: 14, 17, 19, 20, 21; new `scripts/lib_boot.R` and `scripts/22_block_sensitivity.R`.

## Fix 1: block bootstrap (S2-D12)

All intervals now come from a moving-block bootstrap over forecast dates, 6-week blocks. `stage2/tables/block_sensitivity.csv` shows the main intervals for blocks of 1 (the old method), 4, 6, 8 and 12 weeks: they widen up to about 4 weeks and then stay put, so 6 is on the plateau.

| result | old interval | new interval | conclusion |
|---|---|---|---|
| RQ1 real time, 2 weeks (0.953) | 0.940 to 0.966 | 0.933 to 0.969 | holds at every horizon |
| RQ1a share lost, 2 weeks (35%) | 27 to 44 | 26 to 44 | holds |
| RQ1b blackout, 2 weeks (0.839) | 0.816 to 0.864 | 0.799 to 0.880 | holds |
| Site loss, ordered vs random | 11 of 36 exclude zero | the same 11 | holds (paired within date) |
| RQ3 published / final | all exclude 1 | all exclude 1 | holds |
| RQ3 gain larger in real time, 3 weeks | 0.003 to 0.019 | minus 0.001 to 0.023 | now includes zero at 3 weeks |
| Brier, secondary threshold, normal reporting, 1 week (1.022) | 0.988 to 1.058 | 1.004 to 1.048 | sewage very slightly worse one week ahead |

## Fix 2: fallback for stale wastewater input (S2-D13)

The "no wastewater information" coding (level 0, change 0, level sd 0.001) is not neutral. With the fallback rule (hospital-only forecast when the input is stale): RQ1 changes by under 0.001 (`relative_wis_main_fallback.csv`); the 90 percent random-removal points change by 0.002 or less; the no-sites point goes from 1.013 to 1.016 to 1 by construction (`siteloss_curves_fallback.csv`). H2c is "supported as stated", not "worse than stated"; the operational advice is to switch to a hospital-only model when a network is lost.

## Fix 3 (partial): per-state table

`siteloss_by_state_h2_intervals.csv` puts block-bootstrap intervals and the full model's ratio next to the light one. The 7 states whose verdict differs between light and full fits all have intervals including 1 in both. Full model: 18 of 38 states clearly helped, none clearly harmed. Report per-state results in three groups using the full model, not as a ranking.

## Fix 5: calibration rerun with state-level dispersion (S2-D14), done 4 to 5 Nov 2026 on the Tulane PC

Stage 2 refitted for A and WR (normal reporting, h 1 to 3, all 109, 107 and 105 scored dates) with a separate, partially pooled dispersion per state (`scripts/stan/stage2_v2.stan`, output `stage2/fc_v2/`, scored by `scripts/23_calib_score.R`, figure 35). 642 fits, no errors, no divergences, largest R-hat 1.046. Result: coverage did not improve (80 percent ranges further from 80 percent in 5 of 6 model and horizon cells, for example sewage model 2 weeks ahead 0.748 to 0.741); WIS very slightly better (v2/v1 0.996 to 0.998). Under the rule fixed in advance, v1 stays for RQ1 and v2 is a sensitivity analysis. The sewage gain is unchanged (WR/A 0.964, 0.952, 0.948 under v2 against 0.966, 0.953, 0.948 under v1). Details in `CALIB_RESULTS.md`. The remaining cause is most likely the stage 1 uncertainty that is not carried into stage 2; state it as a limitation and do not make absolute coverage claims.

## Not fixed (still open)

- Fix 4, checked 4 Nov 2026 (wording done, no refits). (a) The RQ1 "real time" model uses final hospital counts; RESULTS_NOTES now says so in the RQ1 definition and points to RQ3. (b) Release day: the release notes in the saved metadata of `ua7e-t2fy` (`data/raw/2026-10-30/meta_ua7e-t2fy.json`) list a weekly report every Friday (for example, data for the week ending Saturday 17 Oct 2026 released Friday 23 Oct 2026), and the CDC HRD dashboard page says the data are updated on Fridays. So the latest admissions week ending on Saturday t is public at about t + 6 days, not t + 4 as assumed (`PUBLISH_LAG <- 4`, "Wednesday"). Whether a preliminary Wednesday release exists (dataset `mpgq-jmmr`) is unverified. Reading of the existing results: they describe a forecast made on the Friday with the newly released hospital week, using sewage results published by the Wednesday before. The sewage side is 2 days staler than it needs to be, so the RQ1 gain is, if anything, slightly understated and the RQ1a delay cost slightly overstated. Not refitted (stage 1 at t + 6 would need about 8,000 new rolling fits); state it in Methods and as a limitation.
- Fix 5: done (section above). Still open within it: carrying the stage 1 uncertainty of the sewage change into stage 2 (needs stage 1 reruns).
- Figure 29's horizontal axis is not to scale between 25, 10 and 0 percent (now stated in the caption). Phases are defined from realised admissions (say so in Methods). Stale rows still enter stage 2 training with the old coding (limitation).
