# Secondary scores (study protocol; decision S2-D11)

Produced by `scripts/21_extra_scores.R` (tables `stage2/tables/extra_*.csv`, figures 33 and 34 with captions in `stage2/FIGURES.md`). The rules, including the Brier thresholds, were written into `STAGE2_NOTES.md` (S2-D11) before these scores were computed. No new model fits: everything uses the saved forecasts of the main analysis (45 states, 109 scored weeks) and of the site-loss runs (38 states). Ratios are against the admissions-only model A on the same rows, blackout values come from the corrected runs (S2-D16), with 90 percent intervals from a moving-block bootstrap over forecast dates (S2-D12).

## (a) Absolute error of the forecast median (counts)

| Weeks ahead | WR (real time) | WO (oracle) | WR, 4-week blackout | Flat baseline P |
|---|---|---|---|---|
| 1 | 0.960 (0.931 to 0.988) | 0.926 (0.896 to 0.950) | 0.808 (0.716 to 0.892) | 1.051 |
| 2 | 0.940 (0.899 to 0.968) | 0.910 (0.869 to 0.942) | 0.803 (0.719 to 0.885) | 1.061 |
| 3 | 0.921 (0.868 to 0.957) | 0.903 (0.854 to 0.936) | 0.803 (0.709 to 0.883) | 1.063 |

The point forecasts agree with WIS and show a slightly larger gain, with 4 to 8 percent lower absolute error with wastewater in real time and about 20 percent lower error in a hospital reporting blackout.

## (b) PIT histograms (figure 33)

All four models have U-shaped histograms: about 13 percent of outcomes fall in each extreme tenth of the forecast distribution, against 10 percent for a calibrated forecast, so the forecast ranges are too narrow on both sides. The centre is close to right (mean PIT 0.47 for A, 0.48 for WR and WO, so outcomes fall very slightly below the median more often than above). This pattern matches the 75 percent coverage of the 80 percent ranges. The problem is width rather than bias, and it is the same for the models with and without wastewater, so the comparison between them is fair. The flat baseline P is skewed (14.5 percent of outcomes in the lowest tenth, 9.7 percent in the highest), so it tends to forecast too high.

## (c) Early-warning Brier score

Thresholds (fixed in advance from the training weeks, 3 Dec 2022 to 30 Sept 2023): primary 10.4 admissions per 100,000 people per week (90th percentile), secondary 7.3 (75th percentile). COVID admissions were much lower in the scored period than in 2022 to 2023, so the events are rare. The primary threshold was reached in 2.5 percent of scored state-weeks, the secondary in 8.3 percent.

| Threshold | Weeks ahead | WR / A, normal reporting | WR / A, 4-week blackout |
|---|---|---|---|
| Primary (10.4) | 1 | 1.012 (0.948 to 1.057) | 0.946 (0.890 to 1.035) |
| | 2 | 0.982 (0.890 to 1.034) | 0.926 (0.829 to 1.023) |
| | 3 | 0.944 (0.822 to 1.045) | 0.895 (0.765 to 1.014) |
| Secondary (7.3) | 1 | 1.022 (1.004 to 1.048) | 0.902 (0.831 to 0.970) |
| | 2 | 1.002 (0.946 to 1.046) | 0.878 (0.803 to 0.944) |
| | 3 | 0.974 (0.885 to 1.042) | 0.860 (0.759 to 0.941) |

With normal reporting the wastewater signal gives no clear early-warning gain for these thresholds. One week ahead the wastewater model is very slightly worse at the secondary threshold (1.022, interval 1.004 to 1.048), and every other normal-reporting interval includes 1. In a hospital reporting blackout the wastewater model helps, with Brier scores 10 to 14 percent lower for the secondary threshold and intervals that exclude no change. For the rarer primary event the estimates are similar (5 to 11 percent lower), but the intervals reach 1. The low event rates make these Brier comparisons imprecise.

## (d) Coverage under site loss (figure 34)

Forecasts become slightly more overconfident as sites are lost. Two weeks ahead, the 80 percent range covers 75.8 percent of outcomes with every site, 75.7 percent with half the sites removed at random, 74.3 percent with 90 percent removed and 72.9 percent with no sites left (admissions-only model on the same rows: 76.7 percent). The pattern is the same for every removal order and horizon; keeping the best-tracking sites (E) holds coverage best. The loss is small until most sites are gone, matching the error curves (H2a).

## Summary

1. Absolute error confirms RQ1 and RQ1b on the count scale.
2. Both models' ranges are too narrow by the same amount (U-shaped PIT, no bias), so neither reaches nominal coverage.
3. Wastewater data do not improve threshold warnings in normal reporting for the thresholds fixed in advance, but they do in a reporting blackout.
4. Site loss degrades calibration a little, mostly once most sites are gone.
