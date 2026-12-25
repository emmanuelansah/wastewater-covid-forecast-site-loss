# Site-loss results (RQ2, H2a to H2d)

Produced by `scripts/17_siteloss_report.R` (tables `stage2/tables/siteloss_*.csv`, figures 29 to 31 with captions in `stage2/FIGURES.md`). Design decisions are in `SITELOSS_NOTES.md` (M5-D1 to D9), and the hypotheses were stated in the study protocol (summarized in the manuscript Appendix) before any scenario was scored.

## What was run

- 53 stage 1 site-loss scenarios plus whole-state loss: reference with every site (F0); random removal (B) of 25, 50, 75 and 90 percent of the sites active at each date, 10 replicates each; smallest population first (C1); lowest detection share first (C2); reverse greedy order (E, our version of Kaur et al. 2026), one run each per fraction; and whole-state loss (D), which needs no stage 1 fit. These give 54 forecast scenarios.
- 140,980 light stage 1 fits (52-week window, 4 chains of 300 plus 300 draws). The fits were spread over several computers with identical model code and settings, and after refitting no fit has a technical error. 351 fits were skipped by design because fewer than 5 samples were left after removal (204 of them in B at 90 percent); those forecasts use the "no wastewater information" input (S2-D4). The share of forecasts with that input is under 1 percent with every site and 9 to 12 percent at 90 percent removal.
- 12.6 percent of light fits have a level R-hat above 1.05, against about 8 percent in the full M2 fits. This is the expected cost of the short chains. The reference F0 is computed the same light way, so every comparison is like with like. F0 at 2 weeks (0.958) is close to the main real-time result (0.953, on all 45 states and every scored date), so the light settings cost little.
- Scored: 38 states with at least 3 sites, 54 forecast dates at 1 and 2 weeks ahead and 52 at 3 weeks ahead (every second scored week from Oct 2023 to May 2026, minus the weeks touched by the 2024 NHSN gap). Error is WIS on the log scale, relative to the admissions-only model A on the same rows.

## H2a: random loss (supported)

| Weeks ahead | All sites | 25% removed | 50% | 75% | 90% | none left (D) |
|---|---|---|---|---|---|---|
| 1 | 0.973 | 0.974 | 0.976 | 0.983 | 0.998 | 1.018 |
| 2 | 0.958 | 0.960 | 0.964 | 0.974 | 0.991 | 1.013 |
| 3 | 0.946 | 0.947 | 0.950 | 0.958 | 0.975 | 1.016 |

The curve is flat to half the sites and bends after that. At 2 weeks, removing half the sites at random keeps 85 percent of the gain (3.6 of 4.2 percentage points), removing three quarters keeps about 60 percent, and removing 90 percent keeps about a fifth. The 10 random replicates differ by under 0.01 at every point (thin bars in figure 29).

## H2b: removing small or low-detection sites first (mostly supported, with one exception)

Difference from random removal at the same fraction (negative means the ordered scheme loses less skill), with 90 percent intervals from a moving-block bootstrap over forecast dates (S2-D12). The comparisons are paired within each date, so these intervals are narrow.

- Lowest detection share first (C2) costs no more than random and often less. At 2 weeks the difference is minus 0.005 (minus 0.010 to minus 0.001) at 25 percent and minus 0.010 (minus 0.016 to minus 0.004) at 50 percent; differences at 75 and 90 percent include zero. Sites that mostly report non-detects add little.
- Smallest population first (C1) is the exception, costing slightly more than random at 50 and 75 percent (plus 0.004 to plus 0.011; intervals exclude zero at 1 and 3 weeks). Small sites are noisier (D10), but together they still carry information that the large sites do not. At 90 percent it is no worse than random (minus 0.010 at 2 weeks).
- Keeping the best-tracking sites (E) is better than random once most sites are gone, with differences of minus 0.009 (2 weeks) and minus 0.013 (3 weeks) at 75 percent removed, minus 0.015 to minus 0.024 at 90 percent, all intervals excluding zero. With a tenth of the sites chosen this way, the 3-week error ratio is 0.951 against 0.946 with every site. The ranking uses only data before each forecast date, so this is achievable in real time. It agrees with Kaur et al. (2 to 8 well-chosen sites usually suffice), here with probabilistic out-of-sample scores against an admissions-only baseline.

## H2c: whole-state loss (supported)

Losing every site removes the gain. With the registered coding (S2-D4), the error ends up 1.3 to 1.8 percent above the admissions-only model (1.018, 1.013 and 1.016, and above it in 26 of 38 states at 2 weeks). That excess comes from the coding rather than from wastewater data. A stale input is entered as level 0, change 0 and level sd 0.001, which tells the model that wastewater is at its past-year average and flat, with certainty. In rising weeks this pulls forecasts down (1.117 at 1 week). With the fallback rule (S2-D13, which uses the admissions-only forecast whenever no usable wastewater input is left) the no-sites point is 1 by construction, and the 90 percent random-removal points change by 0.002 or less (0.997, 0.991, 0.973), because only 9 percent of those rows are stale. H2c is therefore supported as stated, in that losing a network loses the gain. A forecasting system that loses a state's wastewater input should fall back to an admissions-only model rather than feed the wastewater model a placeholder.

## H2d (exploratory): phase and within-state agreement (phase supported, agreement reversed)

- Phase (figure 30): almost all of the gain, and therefore almost all of the loss, sits in rising and falling weeks. At 2 weeks, rising weeks go from 0.921 with every site to 0.924 with half removed, 0.944 with three quarters removed and 1.065 with none; flat weeks stay between 0.986 and 1.006 throughout. Losing every site costs most in rising weeks (1.117 at 1 week, 1.115 at 3 weeks). The degradation from removing half the sites is small in every phase, so the hypothesis holds for heavy loss but not for moderate loss.
- Agreement (D12 tertiles, 2 weeks): high-agreement states gain the most with every site (0.945; low 0.970) and lose the most when sites go (half removed 0.956; none 1.024). Low-agreement states gain little to begin with and barely change (0.970 to 0.974; none 0.988). The gain, and the cost of losing it, is therefore concentrated where sites agree. This is the reverse of the stated direction, which expected low-agreement states to degrade more.

## Per state

`stage2/tables/siteloss_by_state_h2.csv` gives every state's 2-week error ratio at every removal level, and `stage2/tables/siteloss_by_state_h2_intervals.csv` adds block-bootstrap intervals and the full model's ratio on every scored date (script 14). The light reference (F0, every second date) and the full model agree on the ordering (correlation 0.87) but differ by up to 0.07 in a single state. With every site, the light ratio is below 1 in 28 of 38 states and the full model in 35; the verdict differs in 7 states (CT, IA, IL, KS, MI, OR, VA), and in all 7 both intervals include 1. With the full model, 19 of 38 states are helped with a 90 percent interval below 1 (Delaware only just, upper limit 0.9999), and no state has an interval above 1. Apparent improvements from removal in single states, such as Kansas, Missouri and New Mexico, are within noise. In 24 of 38 states, losing half the sites at random raises the ratio by less than 0.01. Rhode Island loses about 0.06 and New Jersey, Nebraska, North Carolina, Colorado and South Carolina about 0.03, but differences of this size are comparable to the per-state interval widths. The per-state results are therefore reported in three groups (helped, unclear, harmed) using the full model and its intervals, not as a ranking.

## Summary

1. The network is redundant for state forecasting. Half the sites can be lost at random with most of the gain kept, and a well-chosen tenth keeps nearly all of it. This finding concerns state-level forecasting only, and local early warning is not tested here.
2. Which sites are lost matters. Dropping low-detection sites first costs little, while dropping all small sites first costs slightly more than random loss.
3. Losing a whole state's network removes the gain, and a forecasting system should then switch to an admissions-only model (S2-D13).
4. Limitations: light stage 1 fits; 10 random replicates per fraction; sites removed at the forecast date without retraining stage 2 (M5-D1); per-state ratios that carry simulation and sampling noise of about 0.01; no replay of the real site exits (scheme A, M5-D6).
