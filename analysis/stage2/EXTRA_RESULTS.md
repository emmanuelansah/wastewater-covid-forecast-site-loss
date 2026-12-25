# Secondary scores (research plan section 6.3; decision S2-D11)

Written 3 Nov 2026 from `scripts/21_extra_scores.R` (tables `stage2/tables/extra_*.csv`, figures 33 and 34 with captions in `stage2/FIGURES.md`). The rules, including the Brier thresholds, were written into `STAGE2_NOTES.md` (S2-D11) before these scores were computed. No new model fits: everything uses the saved forecasts of the main analysis (45 states, 109 scored weeks) and of the site-loss runs (38 states). Ratios are against the hospital-only model A on the same rows, with 90 percent intervals from a bootstrap over forecast dates.

## (a) Absolute error of the forecast median (counts)

| weeks ahead | WR (real time) | WO (oracle) | WR, 4-week blackout | flat baseline P |
|---|---|---|---|---|
| 1 | 0.960 (0.932 to 0.991) | 0.926 (0.894 to 0.959) | 0.798 (0.743 to 0.851) | 1.051 |
| 2 | 0.940 (0.911 to 0.966) | 0.910 (0.872 to 0.949) | 0.798 (0.742 to 0.862) | 1.061 |
| 3 | 0.921 (0.890 to 0.950) | 0.903 (0.866 to 0.937) | 0.801 (0.745 to 0.864) | 1.063 |

The point forecasts tell the same story as WIS, slightly stronger: 4 to 8 percent lower absolute error with sewage in real time, about 20 percent lower in a hospital reporting blackout.

## (b) PIT histograms (figure 33)

All four models have U-shaped histograms: about 13 percent of outcomes fall in each extreme tenth of the forecast distribution, against 10 percent for a calibrated forecast. So the forecast ranges are too narrow, symmetrically. The centre is close to right (mean PIT 0.47 for A, 0.48 for WR and WO, so outcomes fall very slightly below the median more often than above). This explains the 75 percent coverage of the 80 percent ranges: the problem is width, not bias, and it is the same for the models with and without sewage, so the comparison between them is fair. The flat baseline P is skewed (14.5 percent of outcomes in the lowest tenth, 9.7 percent in the highest): it tends to forecast too high.

## (c) Early-warning Brier score

Thresholds (fixed in advance from the training weeks, 3 Dec 2022 to 30 Sept 2023): primary 10.4 admissions per 100,000 people per week (90th percentile), secondary 7.3 (75th percentile). COVID admissions were much lower in the scored period than in 2022 to 2023, so the events are rare: the primary threshold was reached in 2.5 percent of scored state-weeks, the secondary in 8.3 percent.

| threshold | weeks ahead | WR / A, normal reporting | WR / A, 4-week blackout |
|---|---|---|---|
| primary (10.4) | 1 | 1.012 (0.934 to 1.087) | 0.913 (0.825 to 1.018) |
| | 2 | 0.982 (0.922 to 1.039) | 0.918 (0.810 to 1.041) |
| | 3 | 0.944 (0.876 to 1.019) | 0.895 (0.782 to 1.021) |
| secondary (7.3) | 1 | 1.022 (0.988 to 1.058) | 0.892 (0.835 to 0.946) |
| | 2 | 1.002 (0.958 to 1.044) | 0.874 (0.824 to 0.925) |
| | 3 | 0.974 (0.936 to 1.013) | 0.859 (0.806 to 0.909) |

With normal reporting the sewage signal gives no clear early-warning gain for these thresholds, with a tendency to help 3 weeks ahead (0.944 and 0.974). Update 4 Nov 2026: with the block bootstrap (S2-D12) the 1-week secondary-threshold ratio (1.022) has interval 1.004 to 1.048, so one week ahead the sewage model is very slightly worse at this warning; all other normal-reporting intervals include 1 and the blackout results are unchanged in direction (secondary threshold intervals 0.76 to 0.96). The table above shows the original intervals; current ones are in `stage2/tables/extra_brier_relative.csv`. In a hospital reporting blackout it helps: Brier scores 11 to 14 percent lower for the secondary threshold, intervals excluding no change; for the rarer primary event the estimates are similar (9 to 11 percent lower) but the intervals reach 1. The paper should report this as a null result for threshold warning in normal times, consistent with the small WIS gain, and as further support for the backup value (RQ1b). The low event rates make these Brier comparisons imprecise.

## (d) Coverage under site loss (figure 34)

Losing sites makes the forecasts slightly more overconfident. Two weeks ahead, the 80 percent range covers 75.8 percent of outcomes with every site, 75.7 percent with half the sites removed at random, 74.3 percent with 90 percent removed and 72.9 percent with no sites left (hospital-only model on the same rows: 76.7 percent). The pattern is the same for every removal order and horizon; keeping the best-tracking sites (E) holds coverage best. The loss is small until most sites are gone, matching the error curves (H2a).

## Reading for the paper

1. Absolute error confirms RQ1 and RQ1b with a plain-scale measure.
2. Both models' ranges are too narrow by the same amount (U-shaped PIT, no bias): report it, and do not claim nominal coverage. Widening the ranges (for example a larger overdispersion prior or post-hoc recalibration) is future work and would not change the comparison.
3. Sewage data do not improve threshold warnings in normal times for the thresholds fixed in advance, but do in a reporting blackout.
4. Site loss degrades calibration a little, mostly once most sites are gone.
