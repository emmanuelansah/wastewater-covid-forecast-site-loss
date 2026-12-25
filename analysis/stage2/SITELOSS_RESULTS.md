# Site-loss results (RQ2, H2a to H2d)

Written 3 Nov 2026 from `scripts/17_siteloss_report.R` (tables `stage2/tables/siteloss_*.csv`, figures 29 to 31 with captions in `stage2/FIGURES.md`). Design decisions are in `SITELOSS_NOTES.md` (M5-D1 to D9), and the hypotheses were stated in the research plan before any scenario was scored.

## What was run

- 53 site-loss scenarios: reference with every site (F0); random removal (B) of 25, 50, 75 and 90 percent of the sites active at each date, 10 replicates each; smallest population first (C1); lowest detection share first (C2); reverse greedy order (E, our version of Kaur et al. 2026), one run each per fraction; and whole-state loss (D).
- 140,980 light stage 1 fits (52-week window, 4 chains of 300 plus 300 draws), run on the lab machine, Modal, the laptop and the Tulane PC. After refitting, no fit has a technical error. 351 fits were skipped by design because fewer than 5 samples were left after removal (204 of them in B at 90 percent); those forecasts use the "no wastewater information" input (S2-D4). The share of forecasts with that input is under 1 percent with every site and 9 to 12 percent at 90 percent removal.
- 12.6 percent of light fits have a level R-hat above 1.05, against about 8 percent in the full M2 fits. This is the expected cost of the short chains. The reference F0 is computed the same light way, so every comparison is like with like. F0 at 2 weeks (0.958) is close to the main real-time result (0.953, on all 45 states and every scored date), so the light settings cost little.
- Scored: 38 states with at least 3 sites, 54 forecast dates at 1 and 2 weeks ahead and 52 at 3 weeks ahead (every second scored week from Oct 2023 to May 2026, minus the weeks touched by the 2024 NHSN gap). Error is WIS on the log scale, relative to the hospital-only model A on the same rows.

## H2a: random loss. Supported

| weeks ahead | all sites | 25% removed | 50% | 75% | 90% | none left (D) |
|---|---|---|---|---|---|---|
| 1 | 0.973 | 0.974 | 0.976 | 0.983 | 0.998 | 1.018 |
| 2 | 0.958 | 0.960 | 0.964 | 0.974 | 0.991 | 1.013 |
| 3 | 0.946 | 0.947 | 0.950 | 0.958 | 0.975 | 1.016 |

The curve is flat to half the sites and bends after that. At 2 weeks, removing half the sites at random keeps 85 percent of the gain (3.6 of 4.2 percentage points), removing three quarters keeps about 60 percent, and removing 90 percent keeps about a fifth. The 10 random replicates differ by under 0.01 at every point (thin bars in figure 29).

## H2b: removing small or low-detection sites first. Mostly supported, with one exception

Difference from random removal at the same fraction (negative means the ordered scheme loses less skill), with 90 percent intervals from a bootstrap over forecast dates:

- Lowest detection share first (C2) costs no more than random and often less: at 2 weeks, minus 0.005 (minus 0.010 to minus 0.001) at 25 percent and minus 0.010 (minus 0.016 to minus 0.004) at 50 percent; differences at 75 and 90 percent include zero. Sites that mostly report non-detects add little, as expected.
- Smallest population first (C1) is the exception: it costs slightly MORE than random at 50 and 75 percent (plus 0.004 to plus 0.011; intervals exclude zero at 1 and 3 weeks). Small sites are noisier (D10), but together they still carry information that the large sites do not. At 90 percent it is no worse than random (minus 0.010 at 2 weeks).
- Keeping the best-tracking sites (E) is clearly better than random once most sites are gone: minus 0.009 (2 weeks) and minus 0.013 (3 weeks) at 75 percent removed, minus 0.015 to minus 0.024 at 90 percent, all intervals excluding zero. With a tenth of the sites chosen this way, the 3-week error ratio is 0.951 against 0.946 with every site. The ranking uses only data before each forecast date, so this is achievable in real time. It agrees with Kaur et al. (2 to 8 well-chosen sites usually suffice), now shown with probabilistic out-of-sample scores against a hospital-only baseline.

Update 4 Nov 2026 (review fixes, `REVIEW_FIXES.md`): the ordered-versus-random differences were recomputed with the block bootstrap (S2-D12); the same 11 intervals exclude zero, because the comparisons are paired within each date. The H2c and per-state sections below were rewritten.

## H2c: whole-state loss. Supported (rewritten 4 Nov 2026)

Losing every site removes the gain. With the registered coding (S2-D4), the error even ends up 1.3 to 1.8 percent above the hospital-only model (1.018, 1.013, 1.016; above it in 26 of 38 states at 2 weeks). That excess is an artefact of the coding, not a property of sewage data: a stale input is entered as level 0, change 0 and level sd 0.001, which tells the model that sewage is at its past-year average and flat, with certainty. In rising weeks this pulls forecasts down (1.117 at 1 week). With the fallback rule (S2-D13: use the hospital-only forecast whenever no usable sewage input is left) the no-sites point is 1 by construction, and the 90 percent random-removal points change by 0.002 or less (0.997, 0.991, 0.973), because only 9 percent of those rows are stale. So H2c is supported as stated (losing a network loses the gain), not "worse than stated". The operational point stands: a forecasting system that loses a state's sewage input must fall back to a hospital-only model rather than feed the sewage model a placeholder.

## H2d (exploratory): phase and within-state agreement. Phase supported, agreement partly

- Phase (figure 30): almost all of the gain, and so almost all of the loss, sits in rising and falling weeks. At 2 weeks, rising weeks go from 0.921 with every site to 0.924 with half removed, 0.944 with three quarters removed and 1.065 with none; flat weeks stay between 0.986 and 1.006 throughout. Losing every site costs most in rising weeks (1.117 at 1 week, 1.115 at 3 weeks). The degradation from half the sites is small in every phase; the hypothesis holds for heavy loss, not for moderate loss.
- Agreement (D12 tertiles, 2 weeks): high-agreement states gain the most with every site (0.945; low 0.970) and lose the most when sites go (half removed 0.956; none 1.024). Low-agreement states gain little to begin with and barely change (0.970 to 0.974; none 0.988). So the gain, and the cost of losing it, is concentrated where sites agree. This is the reverse of the stated direction, which expected low-agreement states to degrade more.

## Per state (the applied output)

Rewritten 4 Nov 2026. `stage2/tables/siteloss_by_state_h2.csv` gives every state's 2-week error ratio at every removal level, and `stage2/tables/siteloss_by_state_h2_intervals.csv` adds block-bootstrap intervals and the full model's ratio on every scored date (script 14). The light reference (F0, every second date) and the full model agree on the ordering (correlation 0.87) but differ by up to 0.07 in a single state. With every site, the light ratio is below 1 in 28 of 38 states and the full model in 35; the verdict differs in 7 states (CT, IA, IL, KS, MI, OR, VA), and in all 7 both intervals include 1. With the full model, 18 of 38 states are clearly helped (interval below 1) and none is clearly harmed. The earlier reading that removal "improves" Kansas, Missouri and New Mexico, and that the network there adds noise, is withdrawn: those differences are within noise. In 24 of 38 states, losing half the sites at random raises the ratio by less than 0.01; Rhode Island, New Jersey, Nebraska, North Carolina, Colorado and South Carolina lose about 0.03, but differences of this size are comparable to the per-state interval widths. For the paper, the per-state output should be reported in three groups (clearly helped, unclear, clearly harmed) using the full model and its intervals, not as a ranking.

## Reading for the paper

1. The network is redundant for state forecasting: half the sites can go at random with most of the gain kept, and a well-chosen tenth keeps nearly all of it. This supports the CDC's move to about 200 contracted sites only if those sites are chosen well, and only for state-level forecasting (local early warning is not tested here).
2. Which sites go matters. Dropping low-detection sites first is safe; dropping all small sites first is not, because together they carry signal.
3. Losing a whole state's network removes the gain; a system must then switch to a hospital-only model, since feeding the sewage model a placeholder input makes forecasts 1 to 2 percent worse than hospital-only (S2-D13).
4. Limitations to state: light stage 1 fits; 10 random replicates rather than 200; sites are removed at the forecast date with stage 2 not retrained (M5-D1); the per-state table carries simulation and sampling noise of about 0.01; scheme A (replay of the real exits) is not run (M5-D6).
