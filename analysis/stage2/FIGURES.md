# Stage 2 figures

Written by scripts/14_stage2_score.R.

## 24_main_relative_wis.png

Each dot compares the Bayesian forecasts that use the sewage signal with the same model using hospital numbers only, for 1, 2 and 3 weeks ahead, over 109 forecast weeks and 45 states (Oct 2023 to May 2026, leaving out the 2024 hospital reporting gap). Below 1 means the sewage signal reduced the error; bars are 90 percent uncertainty ranges. With real reporting delays the error ratio is 0.966, 0.953 and 0.948 (3.4, 4.7 and 5.2 percent less error); with instant results it would be 0.944, 0.928 and 0.924. The quick screening models of the feasibility checks gave 0.96 to 0.98 in real time.

## 25_relative_wis_by_phase.png

The same comparison as figure 24, split by what admissions were doing in the week being forecast: rising (up more than 10 percent two weeks in a row), flat, or falling. In rising weeks, with real delays, the error ratio is 0.97, 0.90 and 0.90 for 1, 2 and 3 weeks ahead; in flat weeks 0.97, 0.99 and 0.97; in falling weeks 0.97, 0.92 and 0.92. Rising and falling weeks are a minority (10 and 16 percent of forecasts), so their ranges are wider.

## 26_blackout_relative_wis.png

Here the latest 4 weeks of hospital numbers are treated as missing at every forecast date, as happened in many states in mid 2024, while sewage results keep arriving with their usual delay. Green: forecasts made in that blackout; blue: normal reporting (figure 24). In the blackout the sewage signal changes forecast error by a ratio of 0.83, 0.84 and 0.85 for 1, 2 and 3 weeks ahead, against 0.97, 0.95 and 0.95 with normal reporting.

## 27_calibration.png

For honest forecasts, the share of real outcomes that fall inside a forecast range should match what the range promises: dots on the grey line. Below the line means ranges are too narrow (overconfident). The 80 percent ranges of the sewage model (real time) contained 75, 75 and 74 percent of outcomes for 1, 2 and 3 weeks ahead; the hospital-only model 76, 75 and 75 percent.

## 28_by_state_coverage.png

Each label is a state, placed by how much the sewage signal (real time) changed its 2-week-ahead forecast error (below the line means it helped) and by the share of residents covered by sewage sites. 40 of 45 states are helped. The rank correlation between gain and coverage is -0.04 (a clearly negative value would mean that states with more coverage gain more). Grouped, the error ratio is 0.96 where coverage is under 25%, 0.95 where coverage is 25 to 50%, 0.95 where coverage is over 50%.

## 29_siteloss_curves.png

Each line shows forecast error, relative to the hospital-only model, as more of each state's sewage sites are taken away at the moment of forecasting, in 38 states over 54 forecast dates (every second scored week). Reading left to right, sites are lost until at 0 percent no wastewater is left. Blue removes sites at random (10 random draws; the thin bars show their spread); orange removes the smallest sites first; green removes the sites with the most non-detects first; purple keeps the sites that best tracked admissions and removes the rest first. Two weeks ahead the error ratio is 0.958 with every site, 0.964 with half the sites removed at random, 0.991 with 90 percent removed at random and 1.013 with none left. The points with no sites left, and part of the 90 percent points, use a coded "no sewage information" input that is not neutral; if forecasts instead switch to the hospital-only model whenever no usable sewage input is left, 90 percent random removal gives 0.991 and no sites gives 1 by construction (stage2/tables/siteloss_curves_fallback.csv). The horizontal axis is not to scale between 25, 10 and 0 percent.

## 30_siteloss_by_phase.png

The random-removal curve of figure 29, split by what admissions were doing in the week being forecast. If sites matter most when COVID is rising, the orange line should climb fastest as sites are lost. Two weeks ahead, in rising weeks the error ratio goes from 0.92 with all sites to 0.92 with half removed and 1.06 with none; in flat weeks from 0.99 to 0.99 and 0.99.

## 31_siteloss_by_state.png

Each row is one of the 38 states with at least 3 sites. Blue: forecast error with every site, relative to hospital-only (below 1 means sewage helps). Orange: with half the sites removed at random (average of 10 draws). Cross: with no sites. In 24 of 38 states, losing half the sites raises the error ratio by less than 0.01. The full table, with every removal level, is in stage2/tables/siteloss_by_state_h2.csv.

## 32_vintage_check.png

Exploratory check of RQ3 on 38 to 43 forecast dates (every second week) from December 2024 to May 2026, when past versions of the hospital counts exist. Left: forecast error when the models are fitted on hospital counts as they were first published (then revised), relative to the same models fitted on today's final counts; both are scored against final counts. A value above 1 means that using final counts, as most published evaluations do, makes the forecasts look better than they were. Two weeks ahead the ratio is 1.09 for the hospital-only model and 1.08 with sewage. Right: the sewage model's error relative to hospital-only, with final counts (grey) and with counts as published (orange): two weeks ahead 0.933 and 0.922. Bars are 90 percent intervals from resampling forecast dates.

## 33_pit_histograms.png

Each bar shows the share of forecasts (all states, scored weeks and horizons, normal reporting) whose outcome fell in that tenth of the forecast distribution. A perfectly calibrated forecast gives every bar at the dashed line (10 percent). Taller end bars mean the forecasts are too narrow. For the sewage model (real time) 13 percent of outcomes fell in the lowest tenth and 13 percent in the highest; for the hospital-only model 13 and 13 percent. The two models are miscalibrated in the same way, so comparing them is fair, but neither is fully calibrated.

## 34_siteloss_coverage.png

Share of outcomes that fell inside the forecasts' 80 percent range as sewage sites are removed (same 38 states and dates as figure 29). The dashed line is the target of 80 percent; the solid grey line is the hospital-only model on the same rows. Two weeks ahead coverage is 75.8 percent with every site, 75.7 percent with half the sites removed at random, 74.3 percent with 90 percent removed and 72.9 percent with none left; the hospital-only model covers 76.7 percent.

## 35_calibration_rerun.png

For honest forecasts the dots sit on the grey line. Blue is the original model, which uses one spread for all states; orange is the rerun, in which each state has its own spread, pulled towards the average (107 forecast dates, 45 states). Two weeks ahead, the 80 percent ranges of the sewage model contained 75 percent of outcomes before and 74 percent after; for the hospital-only model 75 and 74 percent. The sewage gain (error ratio with sewage over hospital-only, two weeks ahead) is 0.953 before and 0.952 after.

