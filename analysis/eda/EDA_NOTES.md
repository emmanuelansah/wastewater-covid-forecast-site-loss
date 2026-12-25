# EDA notes: what the data say and what we decided

Round 1, 30 Oct 2026, data freeze `data/raw/2026-10-30/`. Figures and captions: `figures/` and `FIGURES.md`.

## Findings

1. Network size (fig 01). About 1,200 SARS-CoV-2 sites report in a typical week over Oct 2022 to May 2026, with no collapse before the end of the series. Most sites are state-run. CDC's contractor changed from Biobot (ended Sept 2023) to Verily (from late 2023). The drop in the last two weeks is reporting lag.
2. Coverage by state (fig 02). Site counts range from about 146 (NY) to 2 or fewer (MS, DC, ND). 45 of 53 jurisdictions have at least one site in every week of the study window; 47 if gaps of up to 2 weeks are allowed; only 38 have at least 3 sites in 95 percent of weeks. Not continuous: OK, KY, LA, MS, DC, ND, GU, VI.
3. Real contract-driven site loss (fig 02b). When the Biobot contract ended in Sept 2023, thin coverage jumped: the worst week (25 Nov 2023) had 11 states with 2 sites or fewer. Loss came in blocks and hit small states.
4. Hospital reporting gap (fig 03). From the week ending 11 May 2024 to the week ending 2 Nov 2024 reporting was voluntary; the typical state had only about 35 percent of hospitals reporting (one week 15 percent). Outside that window, nearly all hospitals report (about 90 to 95 percent).
5. Measurement quality (fig 04). The share of samples below the detection limit ranges from 2 to 62 percent a week in the study window, rising when COVID is low (and reaching about 62 percent in 2026). Sites send about 2 samples a week, stable since 2022. 13 to 20 lab methods are in use at any time.
6. Sewage against admissions (fig 05). The two series follow the same waves broadly (CA closely), but not week by week; NY shows sewage rises in 2024 and 2025 that admissions barely show.
7. Lead time (fig 06). Weekly changes in sewage match weekly changes in admissions best at a 1 week lead (19 states) or no lead (12 states). The match is weak (typical correlation of changes about 0.17), while the levels correlate at about 0.54.

## Decisions and consequences for the analysis

- D1. Exclude the weeks ending 11 May 2024 to 2 Nov 2024 from scoring. In model fitting, treat admissions in those weeks as missing rather than as true low counts. Report one sensitivity analysis that keeps them, flagged. Outcome: this sensitivity analysis was not run, and the manuscript states it as a limitation.
- D2. Main panel: the 45 continuously covered jurisdictions (list in `tables/jurisdiction_coverage_panel.csv`). Site-removal curves (RQ2 schemes B, C, E) need at least 3 sites to remove, so they are reported on the 38 states with at least 3 sites in 95 percent of weeks.
- D3. Stage 1 must be a censored model. Non-detects are too common (up to 62 percent of samples a week) and cluster at low levels, so dropping them or setting them to zero would bias the signal exactly when waves start.
- D4. Stage 1 needs site-by-method effects, not one effect per site, because 13 to 20 methods run at once and most sites switched method at least once.
- D5. Weekly sewage readings are noisy, so stage 1 must smooth over time (the latent temporal prior of the stage 1 model is essential, not optional).
- D6. Expect little gain at 2 and 3 week horizons and at most a short (about 1 week) head start. This supports H1 as written: any gain is likely concentrated in surge-onset weeks. Do not claim a lead time.
- D7. Use the Sept 2023 Biobot exit as a real site-loss event for scheme A (replay) and as an illustration of scheme D (block loss). Outcome: scheme A was not run (M5-D6).
- D8. The crude state signal used in figs 05 and 06 is for looking only and is never a model input.

## Round 2 (30 Oct 2026, script 03, figures 07 to 12)

Findings:
8. Same-day "duplicates" (2,412 groups, 4,956 rows) are not errors: different sample IDs with different readings, often different sample matrices (for example raw sewage and settled solids from one plant on one day).
9. Site noise (fig 07): after removing each site's trend, a typical site under 10,000 people is off by a factor of about 2.4 week to week; over 1 million, about 1.5. Noise falls steadily with population served.
10. Agreement within states (fig 08): a typical site follows the other sites in its state with correlation 0.74 (state medians from 0.47 in MS to 0.91 in HI; NY low at about 0.6 despite 146 sites).
11. Method changes (fig 09, 852 cases): typical level shift a factor of 1.7 against 1.4 in ordinary weeks; 40 percent shift 2 times or more (24 percent in ordinary weeks); 58 percent shift upwards.
12. Below detection by site (fig 10): typical site 10 percent; one site in ten at 50 percent or more.
13. The 2026 rise in non-detects (fig 11) is real low COVID: all sources rise together, Verily and SCAN detection limits unchanged, spring 2026 the quietest period on record. State-run sites are below the limit far more often than Verily or SCAN sites in every year.
14. Biobot exit (fig 12): 371 Biobot sites; after Sept 2023, 97 stopped for good, 104 moved to Verily, 170 continued under the state or WastewaterSCAN. Arkansas alone lost 14.

Decisions:
- D9. Keep same-day replicate samples. A "method" is site + lab method + units + sample matrix; readings are compared only within one method.
- D10. Stage 1 measurement error must depend on site size: let the observation variance fall with population served (for example log SD linear in log population), so small sites are down-weighted automatically.
- D11. Each site-method gets its own baseline offset; a method change starts a new offset, never a change in the latent state signal.
- D12. Use within-state agreement (`tables/within_state_agreement.csv`) as the stratifier for H2d, fixed before any forecast was scored. The final analysis grouped states into tertiles of agreement.
- D13. The censored likelihood is required, and the censoring share differs by source, so check stage 1 fits separately for state-run and contractor sites.
- D14. Use the Biobot exit (`tables/biobot_site_fate.csv`) as the real site-loss event for scheme A; Arkansas is the illustrative case. Outcome: superseded by M5-D6.

- D15 (30 Oct 2026). WastewaterSCAN rows (100,533, CC BY-NC licence) are left out of every analysis. From round 3 on, every script drops `source == "WastewaterSCAN"`.

## Round 3 (30 Oct 2026, scripts 04 and 05, figures 13 to 15)

New data in the freeze (script 04, checksums refreshed): Census Vintage 2025 county estimates; Delphi NHSN COVID admissions by state at lags 1, 2, 3, 4, 6, 8 weeks for weeks 2024-47 to 2026-43; Delphi V5 NWSS archive, first release of every SARS-CoV-2 sample collected within 35 days before each of the releases from 25 Feb to 30 Oct 2026 (182,801 rows). Delphi's `sample_index` is not the Socrata `record_id`; match on site and collection date.

Findings:
15. Population coverage (fig 13, WastewaterSCAN excluded): sites cover about 38 percent of the US population in a typical week; the typical state covers 31 percent; 17 states cover under a quarter (ND, TN, MS, AL near zero); DC, UT, HI, DE, NY highest.
16. Hospital count revisions (fig 14, Nov 2024 on): first published counts are almost always too low, never too high. At 1 week the typical count is about 4 percent below final and only 54 percent are within 5 percent of final; 75 percent at 2 weeks, 89 percent at 8 weeks. The worst 10 percent are 20 percent or more too low at 1 week.
17. Wastewater reporting delay (fig 15, Feb to Sept 2026): typical sample appears 12 days after collection (Verily 9, state labs 14); 6 percent within a week, 54 percent within two weeks; 94 percent of site-days appear within five weeks.
18. Key consequence, combining findings 7, 16 and 17: wastewater leads admissions by at most about a week, but it reaches the public data about 12 days after collection, while a week's admission count is published within about a week (slightly too low). In real time, therefore, the latest wastewater a forecaster can see is usually no newer than the latest admissions, and the apparent head start largely disappears. This is probably a central reason for the null gains reported by CDC and New York.

Decisions:
- D16. Forecasts at each origin use only wastewater samples that had appeared by the origin date. Publication dates are archived only from February 2026, so every sample, including those from 2026, is given a publication delay drawn from the delay distribution measured in that archive (figure 15, by source; script 09). The manuscript states this approximation.
- D17. RQ3 (vintage effect) is run for admissions from Nov 2024, using the counts as they were published at each forecast date. The wastewater inputs are not varied (V-D1 in `stage2/VINTAGE_RESULTS.md`). It is secondary and labelled exploratory.
- D18. Group results by population coverage (`tables/population_coverage_by_state.csv`) alongside within-state agreement (D12). The cut points, fixed before scoring, are under 25, 25 to 50 and over 50 percent.
- D19. Report a comparison with and without the reporting delay (an "oracle" run that sees wastewater immediately against the honest real-time run). The gap between them measures how much of wastewater's potential value the delay destroys.

## After the exploratory analysis

The censored site-and-method stage 1 model was then piloted on 5 states to choose between INLA and Stan (`stage1/PILOT_NOTES.md`, decision E1).
