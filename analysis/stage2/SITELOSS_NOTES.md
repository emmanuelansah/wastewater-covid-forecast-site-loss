# M5 site loss (RQ2): design decisions

Written 31 Oct 2026 before any site-loss forecast was scored. Scripts: `15_siteloss_stage1.R` (stage 1 with sites removed), `16_siteloss_forecast.R` (forecasts and scores), `17_siteloss_report.R` (curves, figures). Hypotheses H2a to H2d come from the study protocol (summarized in the manuscript Appendix).

## Decisions

- M5-D1. "Sites lost now": stage 2 stays as fitted on the full network (posterior draws of the real-time model WR saved at every forecast date), and only the wastewater inputs at the forecast date are recomputed after removing sites. This is the situation health departments actually faced (Biobot exit Sept 2023, cut to about 200 contracted sites in Oct 2026) and avoids refitting stage 2 for every scenario. Retraining on a permanently smaller network is not run; stated as a limitation.
- M5-D2. Light stage 1 for every site-loss scenario: 52-week window (the level is relative to the same 52 weeks, as in the main analysis), 4 chains x 300 + 300 draws, adapt_delta 0.95, real time only. The 0 percent point (F0) is computed the same light way, so every curve compares like with like; F0 against the main WR result measures the cost of the light settings.
- M5-D3. Every second scored forecast date (70 of 139), the 38 states with at least 3 sites in 95 percent of weeks (D2), horizons 1 to 3.
- M5-D4. Fractions removed: 25, 50, 75, 90 percent of the sites active at each date, at least one site always kept. Random scheme B: 10 replicates per fraction (the plan said 200; reduced for compute, with replicate spread reported), with a fixed random order per state and replicate, so the same sites stay removed over time.
- M5-D5. Schemes as in the plan: B random; C1 smallest population served first; C2 lowest detection share first (computed in the fit window, no look-ahead); D whole state lost (all inputs set to "no wastewater information", S2-D4); E reverse greedy order, our version of Kaur et al. 2026: at each date sites are added one at a time to best match log admissions over the fit window (crude site signals), and the last added are removed first; sites with under 8 weeks of data are removed first.
- M5-D6. Scheme A (replay of real exits) is not run as a separate experiment: the main real-time analysis already uses the network exactly as it was at each date, and the scored period begins after the Biobot exit (Sept 2023) while the 2026 cut falls after it, so no before-and-after comparison is possible inside the scoring window.
- M5-D7. The per-state applied table reports each state's skill at each removal fraction (scheme B average, with C1 alongside) rather than a contribution per single site: removing one site changes the score by less than the simulation noise of the light refits.
- M5-D8. Forecast simulation uses the same random numbers for every scenario at a given date and horizon, so differences between scenarios come from the sites removed, not from simulation noise.

## Execution

53 stage 1 scenario jobs and then 54 forecast-and-score jobs (the 53 scenarios plus whole-state loss D) were run after the main stage 2 runs.
- M5-D9 (1 Nov 2026). The 40 random-order (B) stage 1 jobs were run on a cloud computing service and the 13 ordered-scheme jobs on a workstation. About 10 percent of the cloud fits failed for a technical reason (Stan's temporary output files filled the container's /tmp); these were refitted with the same model and settings, so the results do not depend on where a fit ran. Script 15 deletes Stan's temporary files after each fit and refits technical failures on resume; fits with fewer than 5 samples after removal remain recorded as missing, as designed.
