# Vintage check (RQ3, H3; exploratory)

Produced by `scripts/18_vintage_stage2.R` (fits) and `scripts/19_vintage_score.R` (tables `stage2/tables/vintage_*.csv`, figure 32, caption in `stage2/FIGURES.md`). RQ3 asks whether evaluation on current (revised) data overstates skill relative to data as available at the time. H3 (secondary) expected that it does. The analysis is labelled exploratory (D17) because archived versions of the hospital counts exist only from November 2024.

## Design

- V-D1. At each forecast date t, the admissions-only model (A) and the real-time wastewater model (WR) of script 13 (normal reporting) are refitted with every admission count as it was published by t: the inputs (latest week and the two previous changes) and the training targets. Week w is known at lag L = (t - w) / 7 + 1 weeks; the Delphi version at the largest fetched lag not above L is used (lags 1, 2, 3, 4, 6, 8), and the final count beyond lag 8 or where no version exists (weeks before 23 Nov 2024, all inside or next to the 2024 reporting gap and so mostly excluded). Forecasts are scored against final counts, as in the main analysis. The wastewater inputs are unchanged. They are the real-time stage 1 features, which use only samples whose simulated publication date falls before t (D16). Archived versions of the wastewater concentrations exist only from February 2026 and are not used.
- V-D2. To keep compute to about 5 hours, every second scored forecast date from 7 Dec 2024 is fitted (the site-loss rule, M5-D3); a few consecutive dates fitted before this rule are kept. Every comparison uses only the rows present for both models and both kinds of input: 45 states, 43 dates at 1 week ahead, 42 at 2 weeks, 38 at 3 weeks.
- Checks: the Delphi versions end on Saturdays, their lag equals issue week minus data week, and they converge to the final counts (58 percent within 5 percent of final at first release, 89 percent at lag 8). All 255 fits ran without error, with R-hat at most 1.014 and no divergent fits.

## Results

| Weeks ahead | A: error as published / final | WR: error as published / final | WR / A, counts final | WR / A, counts as published |
|---|---|---|---|---|
| 1 | 1.133 (1.087 to 1.190) | 1.121 (1.082 to 1.175) | 0.953 (0.940 to 0.966) | 0.943 (0.930 to 0.956) |
| 2 | 1.092 (1.033 to 1.144) | 1.079 (1.031 to 1.127) | 0.933 (0.911 to 0.958) | 0.922 (0.900 to 0.946) |
| 3 | 1.064 (1.014 to 1.105) | 1.050 (1.006 to 1.089) | 0.925 (0.900 to 0.949) | 0.914 (0.892 to 0.935) |

90 percent intervals from a moving-block bootstrap over forecast dates (6-week blocks, S2-D12).

1. H3 is supported. Fitted on counts as they were first available, both models have 5 to 13 percent more error than the same models fitted on final counts, and every interval excludes no change. The overstatement of skill on final counts is largest one week ahead, where the latest, least revised counts matter most, and falls with horizon.
2. The wastewater gain does not shrink with counts as published and instead grows slightly. The WR against A ratio is 0.010 to 0.012 lower with counts as published (differences 0.010, 0.011 and 0.012, with intervals 0.003 to 0.016, 0.002 to 0.018 and minus 0.001 to 0.023, so the 3-week difference includes zero). Wastewater inputs are not revised the way hospital counts are, so they can partly make up for the downward bias of first-released counts (first releases are about 4 percent low at one week; EDA round 3, figure 14).
3. Calibration is worse in real time: 80 percent intervals cover 69 to 74 percent of outcomes with counts as published against 72 to 75 percent with final counts. The wastewater model keeps its slightly better coverage (71 to 74 against 69 to 71 percent for A).
4. In this window (December 2024 to May 2026) the wastewater gain with final counts (0.953, 0.933 and 0.925) is larger than over the whole scored period (0.966, 0.953 and 0.948, `RESULTS_NOTES.md`), so the window is not typical. The comparison within the window still uses matched rows.

## Summary

- Evaluating these forecasts on revised hospital counts overstates their real-time accuracy by about 5 to 13 percent in WIS. The relative comparison between models is affected much less, and in the direction that favours the wastewater signal.
- The main RQ1 result, computed on final counts, is therefore if anything slightly conservative about the value of wastewater data.
- Limitations: about a year and a half of archived versions; every second date only; versions at lags 5 and 7 were not fetched, so the nearest earlier lag is used; wastewater publication dates are simulated from the 2026 delay distribution and revisions of wastewater concentrations are not modelled.
