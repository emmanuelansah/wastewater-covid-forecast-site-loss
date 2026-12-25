# Modelling plan (proposed 30 Oct 2026, not started)

Follows the research plan section 6, updated with the exploratory decisions (D1 to D19, `eda/EDA_NOTES.md`) and the feasibility checks (C1 to C5, `checks/CHECKS_NOTES.md`). All code in R.

## Approach

Stage 1, the state wastewater signal. For each state, every sample's log concentration is modelled as: the state's true weekly virus level (a smooth curve over time) plus a fixed offset for that site and lab method, plus noise whose size shrinks with the population the site serves. Samples below the detection limit enter as "somewhere below this value" (left-censored), not as a number. Output: for each state and week, an estimate of the virus level with its uncertainty. At each forecast date the model sees only samples published by then, so the signal never uses the future.

Stage 2, the forecast. Weekly admissions in each state follow a negative binomial model (counts with extra spread), with the state's own level, recent admissions, and the stage 1 signal over the last few weeks; states share information through partial pooling. Stage 1 uncertainty is carried forward as measurement error. Output: forecast quantiles 1, 2 and 3 weeks ahead, scored by WIS.

Comparators: persistence, the same stage 2 model without wastewater (the fair control), the screening regression from the checks, and a random forest (Li et al. 2023 type).

## Software

- UPDATE 31 Oct 2026 after the pilot (see `stage1/PILOT_NOTES.md`): proposed switch to Stan for stage 1, because Stan v2 takes 1 to 3.5 minutes per state and INLA failed in 2 of 10 pilot fits. AGREED by Emmanuel 31 Oct 2026. Original text follows.
- R-INLA as the main engine: fast approximate Bayesian inference, needed because the models are refitted at about 140 forecast dates, for 45 states, under many scenarios.
- Stan (through cmdstanr) to check INLA on the pilot states, and as the fallback for stage 1 if INLA cannot handle censoring together with size-dependent noise (to be verified in the pilot).
- data.table, ggplot2 and scoringutils (installed); ranger for the random forest.

## Computing

This laptop: 2 cores (4 threads), 15 GB memory. Enough for the pilot and for the main INLA analysis if refits are organised sensibly: full hyperparameter refits every 4 weeks, with fast refits at fixed hyperparameters in between, and site-loss experiments with 20 random draws per setting instead of 200. Running 200 draws, or using Stan for stage 1 everywhere, needs more machines: Tulane's research computing cluster (access to be confirmed) or a rented cloud machine. Every run time below is an estimate to be replaced by measured times after the pilot.

## Steps and time

| Step | What | Working time | Computer time | Check-in with Emmanuel |
|---|---|---|---|---|
| M1 | Install INLA and Stan; stage 1 pilot on 5 states (CA, NY, GA, MN, AR: large and small, high and low agreement, Arkansas for the Biobot loss); INLA against Stan; is the new signal better than the crude one | 1 week | hours | Choose INLA or Stan for stage 1 |
| M2 | Stage 1 for all 45 states at every forecast date, real time and oracle | 3 to 4 days | about 1 to 2 days | Signal plots for every state |
| M3 | Stage 2 pilot, then all states; comparators; calibration check (80 percent intervals must cover close to 80 percent) | 1.5 weeks | hours | Model choice and calibration |
| M4 | Main results: RQ1, RQ1a (delay cost), RQ1b (blackout), by epidemic phase, coverage and agreement | 1 week | about 1 day | First results |
| M5 | Site loss: random (B), smallest or noisiest first (C), whole state (D), Kaur greedy order (E), Biobot replay (A) | 1.5 weeks | 2 to 4 days on the laptop | Site-loss curves and per-state site table |
| M6 | RQ3 vintage check (exploratory, Nov 2024 on) | 3 to 4 days | hours | |
| M7 | Final tables and figures, clean code and README so Mr Frimpong can rerun everything | 1 week | | Hand-over for writing |

Total: about 7 to 8 weeks of work, matching weeks 3 to 10 of the research plan timeline. Mr Frimpong can draft the Introduction and Methods in parallel from M1 onwards.

## Risks

- INLA may not support left-censoring together with size-dependent noise: then stage 1 moves to Stan, which is slower and probably needs the cluster (adds about a week).
- The Bayesian gain may be smaller than the screening gain once the baseline is stronger: acceptable, it is reported as found.
- The laptop limits the number of random draws: reported honestly, or the cluster used.
