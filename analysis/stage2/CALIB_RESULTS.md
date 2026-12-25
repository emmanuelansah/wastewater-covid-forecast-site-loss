# Calibration rerun: results (decision S2-D14)

Run on the Tulane PC, 4 to 5 Nov 2026. Scored by `scripts/23_calib_score.R`. Tables: `stage2/tables/calib_v2_coverage.csv`, `stage2/tables/calib_v2_relative_wis.csv`. Figure: `stage2/figures/35_calibration_rerun.png` (caption in `stage2/FIGURES.md`).

## What was tried

Both stage 2 models (hospital-only, A, and with sewage in real time, WR) give forecast ranges that are too narrow: the 80 percent ranges contain about 75 percent of outcomes and the PIT histogram is U-shaped. The original model (v1) uses one negative binomial dispersion for all 45 states. The rerun (v2, `scripts/stan/stage2_v2.stan`) gives each state its own dispersion, pulled towards a shared average on the log scale. Nothing else changed: same data, same scored dates (109, 107 and 105 at 1, 2 and 3 weeks ahead), same normal-reporting setting, real-time sewage inputs. The stage 1 uncertainty in the sewage change term is still not passed into stage 2 (that would need new stage 1 runs). Blackout, oracle, site-loss and vintage results stay on v1 whatever the outcome, as fixed in S2-D14.

## Fit quality

642 fits (6 jobs), no errors, no fit with a divergent transition, largest R-hat 1.046, none above 1.05. About half the fits (326 of 642) have a largest R-hat between 1.01 and 1.05, against 81 of 642 for v1 on the same jobs (v1 largest value 1.033, also none above 1.05, no divergences). So v2 mixes somewhat less well, as expected when 45 extra dispersion parameters are added, but stays under the usual 1.05 threshold everywhere and is acceptable for forecast quantiles. Fitting took about 66 hours of computing over 13 hours of wall time with 6 jobs in parallel. The PC slept once (Modern Standby, 13:34 to 15:06 on 4 Nov), which paused the jobs without any loss; see the session log in CLAUDE.md.

## Coverage of the forecast ranges

Share of outcomes inside the range (4,905, 4,815 and 4,725 state-weeks at 1, 2 and 3 weeks ahead; the same rows for both versions).

| model | weeks ahead | 80% range, v1 | 80% range, v2 | 50% range, v1 | 50% range, v2 | 95% range, v1 | 95% range, v2 |
|---|---|---|---|---|---|---|---|
| hospital-only | 1 | 0.760 | 0.753 | 0.478 | 0.468 | 0.915 | 0.918 |
| hospital-only | 2 | 0.755 | 0.741 | 0.455 | 0.455 | 0.918 | 0.919 |
| hospital-only | 3 | 0.749 | 0.739 | 0.445 | 0.442 | 0.915 | 0.913 |
| with sewage | 1 | 0.754 | 0.758 | 0.476 | 0.475 | 0.913 | 0.915 |
| with sewage | 2 | 0.748 | 0.741 | 0.470 | 0.460 | 0.918 | 0.919 |
| with sewage | 3 | 0.744 | 0.732 | 0.451 | 0.440 | 0.911 | 0.908 |

Letting the dispersion vary by state did not make the ranges more honest. At 80 percent, v2 is further from the target in five of the six cells, by up to about 1.5 percentage points; the one improvement (sewage model, 1 week ahead) is 0.4 points. The extreme tenths of the PIT are slightly more crowded under v2 (for example sewage model, 3 weeks ahead: 13.0 and 13.5 percent under v1, 13.9 and 13.8 percent under v2, against 10 percent for honest forecasts). This agrees with the one-date test on the laptop, where v2 mostly moved range width from some states to others (median width ratio 0.99) rather than widening ranges overall. The narrowness is therefore not a matter of states differing in noise; the more likely source is the missing stage 1 uncertainty and the uncertainty of the future latent level, which a state-level dispersion cannot supply.

## Forecast error (WIS on the log scale)

| comparison | 1 week | 2 weeks | 3 weeks |
|---|---|---|---|
| hospital-only, v2 / v1 | 0.997 (0.992 to 1.001) | 0.998 (0.993 to 1.004) | 0.997 (0.993 to 1.001) |
| with sewage, v2 / v1 | 0.996 (0.993 to 0.999) | 0.997 (0.994 to 1.001) | 0.997 (0.994 to 1.001) |

Intervals are 90 percent moving-block bootstrap intervals over forecast dates (6-week blocks, S2-D12). v2 is very slightly better, by 0.2 to 0.4 percent, well inside the 1 percent allowance.

## Decision under the rule fixed in advance (S2-D14)

The rule: v2 replaces v1 for RQ1 only if its 80 percent coverage is closer to 80 percent for both models at every horizon AND its WIS is not worse by more than 1 percent. Read strictly, as written: every one of the six model and horizon cells must improve in coverage, and the v2/v1 WIS ratio must be at most 1.01 in every cell.

- Coverage condition: NOT met (v2 is closer to 80 percent in 1 of 6 cells).
- WIS condition: met (ratios 0.996 to 0.998).

**v1 stays as the reported model for RQ1. v2 is reported as a sensitivity analysis.** PAPER_TABLES.md is unchanged.

## The sewage gain does not depend on the dispersion choice

| WR / A (relative WIS) | 1 week | 2 weeks | 3 weeks |
|---|---|---|---|
| v1 (reported) | 0.966 (0.955 to 0.975) | 0.953 (0.932 to 0.971) | 0.948 (0.918 to 0.970) |
| v2 (sensitivity) | 0.964 (0.954 to 0.973) | 0.952 (0.934 to 0.969) | 0.948 (0.921 to 0.969) |

The gain from sewage is the same to the third decimal under both versions.

## What to say in the paper

Both models' ranges are somewhat too narrow (about 75 percent of outcomes inside the 80 percent ranges, U-shaped PIT, no bias). A version with state-specific dispersion did not improve coverage and left the sewage gain unchanged (sensitivity analysis, figure 35). The likely remaining cause is that the uncertainty of the stage 1 sewage signal is not carried into stage 2; propagating it is left for future work. Because both models are miscalibrated in the same way, the relative WIS comparison between them is still fair, but absolute coverage claims should not be made.
