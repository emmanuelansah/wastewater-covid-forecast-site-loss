# Feasibility check figures

Written by scripts/06_feasibility_checks.R.

## 16_check12_value_oracle_vs_realtime.png

Each dot compares forecasts that use wastewater with forecasts that use hospital numbers only, for 1, 2 and 3 weeks ahead. Below 1 means wastewater helped (0.9 = 10 percent less error); above 1 means it made things worse. The bars show the uncertainty range. Orange assumes sewage results are usable the moment the sample is taken; blue uses only results that had really been published by the day of the forecast. With instant results the error ratio is 0.96, 0.95 and 0.94 for 1, 2 and 3 weeks ahead; with the real delay it is 0.98, 0.97 and 0.96. The gap between orange and blue is what the reporting delay costs. Scored on 14,445 forecasts in 45 states, Oct 2023 to May 2026, leaving out the 2024 hospital reporting gap. These are quick screening models, not the final Bayesian model.

## 17_check3_by_phase.png

The same comparison as figure 16, split by what admissions were doing in the week being forecast: rising (up more than 10 percent two weeks in a row), falling (down more than 10 percent two weeks in a row) or flat (everything else). If wastewater gives early warning, it should help most in rising weeks. One week ahead, the error ratio in rising weeks is 0.98 with instant results and 0.98 with the real delay; in flat weeks 0.96 and 0.98. Rising weeks are a small share of all weeks (10 percent), so their uncertainty bars are wider.

## 18_check4_hospital_blackout.png

Here we pretend the latest 4 weeks of hospital numbers are missing at every forecast date, as happened in many states in mid 2024, while sewage results keep arriving with their usual delay. Green: forecasts made in that blackout. Blue: the normal situation from figure 16, for comparison. With a blackout, adding wastewater changes forecast error by a ratio of 0.89, 0.90 and 0.90 for 1, 2 and 3 weeks ahead. That is about 10 percent less error, two to four times the gain in the normal situation. So wastewater is most useful as a backup when hospital reporting breaks down, a reason to keep sites that does not depend on any head start.

## 19_check5_site_loss.png

We remove half, then three quarters, of each state's sites at random (5 random draws each, small dots; big dots are their average) and redo the forecasts. Reading left to right shows forecasts losing sites until, at 0, no wastewater is left and the error ratio is 1 by definition. Put as the share of forecast error that wastewater removes, 3 weeks ahead: with instant results 5.7 percent with all sites, 4.6 with half and 3.5 with a quarter; with the real delay 4.2, 3.4 and 2.7 percent. So the benefit shrinks steadily as sites are lost, with no sudden cliff, and losing sites hurts less than it would if reporting were fast. The site-loss question in the paper therefore has something to measure, but the differences are small, a percent or two.

## 20_check6_by_state.png

Each label is a state, placed by how much wastewater changed its 1-week-ahead forecast error (with instant results; below the line means it helped). 39 of 45 states are helped. Left: against the share of residents covered by sites. Right: against how closely the state's sites agree (figure 08). The rank correlation is -0.37 with coverage and -0.32 with agreement; a clearly negative number would mean wastewater helps more where coverage or agreement is higher. With about 45 states these patterns are only suggestive.

