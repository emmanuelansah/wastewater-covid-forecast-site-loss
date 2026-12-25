# Paper 1 analysis: how to rerun everything

Bayesian two-stage forecasting of weekly COVID-19 hospital admissions in US states from wastewater data, and how forecast skill changes when wastewater sampling sites are lost. All analysis code is R.

Every script runs from this folder (`analysis/`). Each script starts with a comment block saying what it does, how to call it, what it reads and what it writes. Decisions are numbered (D1 to D19, C1 to C5, E1, S2-D1 to D14, M5-D1 to D9, V-D1 and V-D2) and recorded in the notes files listed below, so every choice in the paper can be traced to a dated note. The research questions carry the numbering of the analysis notes (RQ1, RQ1a, RQ1b, RQ2, RQ3), which the manuscript renumbers as RQ1 to RQ5 (see the repository README).

## Abbreviations

| Term | Meaning |
|---|---|
| NWSS | CDC National Wastewater Surveillance System |
| NHSN | CDC National Healthcare Safety Network (hospital admissions) |
| LOD | limit of detection of a laboratory method |
| WIS | weighted interval score, the main measure of forecast error |
| PIT | probability integral transform, used to check calibration |
| A, WR, WO | admissions-only model; wastewater model with inputs as published (real time); wastewater model with every sample at once (oracle) |
| P | flat baseline forecast |
| INLA | integrated nested Laplace approximation, a fast approximate Bayesian method (R-INLA) |
| Stan, CmdStan | probabilistic programming language and its command-line interface, used for every reported fit |
| R-hat | convergence diagnostic of Markov chain Monte Carlo; values above 1.05 are flagged |
| Light fit | stage 1 fit with a 52-week window and short chains, used in the site-loss experiments |
| Scheme B, C1, C2, D, E, F0 | site-loss orders: random, smallest population first, lowest detection share first, whole state, least useful first (greedy), every site kept |

## Analysis stages

The scripts and notes refer to seven analysis stages.

| Stage | Content | Scripts |
|---|---|---|
| M1 | Stage 1 pilot on 5 states, INLA against Stan | 07, 08 |
| M2 | Rolling stage 1 fits for every state and forecast date | 09, 10, 11 |
| M3 | Stage 2 forecast model and its inputs | 12, 13 |
| M4 | Scoring of the main forecasts (value of wastewater, publication delay, hospital data blackout) | 14 |
| M5 | Site-loss experiments | 15, 16, 17 |
| M6 | Forecasts fitted on hospital counts as first published | 18, 19 |
| M7 | Paper tables, secondary scores, sensitivity analyses and documentation | 20 to 24 |

## 1. Setup

R 4.6 with these packages: data.table, ggplot2, patchwork, posterior, jsonlite, scales, and cmdstanr (from `https://stan-dev.r-universe.dev`) with CmdStan 2.40.0. INLA is needed only for the stage 1 pilot (scripts 07 and 08), which compared INLA with Stan and chose Stan (decision E1).

- Windows (tested on Windows 11, no administrator rights needed): install R for Windows and Rtools45 (the toolchain for R 4.5 and later; if it is not in `C:\rtools45`, set the user variable `RTOOLS45_HOME` to its folder), and Git for Windows (for Git Bash, which runs the queue runner). Then in R: `install.packages(c("data.table","ggplot2","patchwork","posterior","jsonlite","scales"))`, `install.packages("cmdstanr", repos = c("https://stan-dev.r-universe.dev", getOption("repos")))`, `cmdstanr::check_cmdstan_toolchain(fix = TRUE)`, `cmdstanr::install_cmdstan(version = "2.40.0", cores = 8)`.
- Linux (tested on Ubuntu with R 4.6.1): the same packages.

Compile the Stan models once before starting parallel jobs, so that jobs do not try to compile at the same time: `Rscript -e 'for (m in c("stage1", "stage2", "stage2_v2")) cmdstanr::cmdstan_model(sprintf("scripts/stan/%s.stan", m))'`.

## 2. Data

`data/raw/2026-10-30/` is the data freeze of 30 Oct 2026. The data files are not stored in the repository (the wastewater file is 310 MB, and it contains WastewaterSCAN rows released under a separate noncommercial license); their SHA-256 checksums are in `data/raw/2026-10-30/SHA256SUMS` and the dataset metadata as downloaded in the `meta_*.json` files. To rebuild the folder, run `Rscript scripts/00_fetch_cdc_data.R` (the two CDC datasets) and `Rscript scripts/04_fetch_population_and_versions.R` (Census and Delphi files). The CDC datasets are updated weekly, so a new download is a later version and results will differ slightly from the paper; `00_fetch_cdc_data.R` writes `SHA256SUMS.downloaded` so the difference is visible. The files of a freeze are not edited, and a new download belongs in a new dated folder.

- `j9g8-acpt_sars_cov2_samples.csv`: NWSS SARS-CoV-2 sample-level data (630,582 rows, 1,964 sites). WastewaterSCAN rows are excluded from the analysis (D15).
- `ua7e-t2fy_nhsn_weekly.csv`: NHSN weekly hospital admissions by state (weeks ending 8 Aug 2020 to 24 Oct 2026).
- `census_co-est2025-alldata.csv`: Census 2025 county population.
- `delphi_nhsn_covid_admissions_by_lag.csv`: admissions as first published and at lags 2, 3, 4, 6 and 8 weeks, from Nov 2024 (Delphi Epidata), used for RQ3.
- `delphi_nwss_covid_first_release.csv`: first release of NWSS values (Delphi Epidata V5), used for the reporting-delay analysis.

Scripts 01 and 04 rebuild `data/interim/` from these files.

## 3. Pipeline, in order

Times are measured. "Heavy" steps were run through the queue runner (section 4); the rest take seconds to minutes on an ordinary computer.

| Script | What it does | Writes | Time |
|---|---|---|---|
| 00_fetch_cdc_data.R | downloads the two CDC datasets (j9g8-acpt, ua7e-t2fy) through the data.cdc.gov API; skips files already present | data/raw/2026-10-30 | a few minutes |
| 01_load_and_profile.R | reads the freeze, cleans, profiles | data/interim/*.rds | minutes |
| 02, 03, 05 | exploratory figures 01 to 15 (03: sites; 05: coverage, revisions, delays) | eda/figures, eda/tables | minutes |
| 04_fetch_population_and_versions.R | downloads Census and Delphi versions (skips files already present) | data/raw/2026-10-30 | about 8 min |
| 06_feasibility_checks.R | go / no-go regressions before the Bayesian model | checks/ | about 6 min |
| 07, 08 | stage 1 pilot on 5 states, INLA against Stan | stage1/PILOT_NOTES.md, figure 21 | about 1 h |
| 09_stage1_inputs.R | stage 1 inputs and the forecast-date design | data/interim/ww_stage1_input.rds, stage1/rolling_design.csv | seconds |
| 10_stage1_rolling.R | heavy: stage 1 per state, mode (real time, oracle) and forecast date; flagged fits refitted with longer chains | stage1/rolling/, stage1/rolling_refit/ | about 16,500 fits (183 dates, 45 states, 2 modes) plus refits, 10 to 40 s each |
| 11_stage1_rolling_report.R | stage 1 signal plots, figures 22 and 23 | stage1/ | minutes |
| 12_stage2_features.R | stage 2 wastewater inputs from the stage 1 fits | stage2/features.csv | minutes |
| 13_stage2_rolling.R | heavy: stage 2 per model (A, WR, WO), blackout (0, 4) and horizon (1 to 3): 15 jobs | stage2/fc/, stage2/draws/ | 1,581 fits, minutes each |
| 14_stage2_score.R | RQ1, RQ1a, RQ1b; figures 24 to 28 | stage2/tables, stage2/RESULTS_NOTES.md (written by hand from the output) | about 1 min |
| 15_siteloss_stage1.R | heavy: light stage 1 with sites removed, 53 scenarios | stage2/siteloss/features/ | 140,980 fits, 3 to 15 s each |
| 16_siteloss_forecast.R | site-loss forecasts and scores, 54 jobs (53 scenarios plus D) | stage2/siteloss/scores/ | seconds each |
| 17_siteloss_report.R | RQ2; figures 29 to 31 | stage2/tables/siteloss_*.csv | about 1 min |
| 18_vintage_stage2.R | heavy: stage 2 A and WR refitted on admissions as first published, from Dec 2024, every second date: 6 jobs | stage2/vintage/ | about 230 fits, 3 to 6 min each |
| 19_vintage_score.R | RQ3; figure 32 | stage2/tables/vintage_*.csv | seconds |
| 20_paper_tables.R | manuscript Tables 2 to 4 in one file | stage2/tables/PAPER_TABLES.md | seconds |
| 21_extra_scores.R | secondary scores (S2-D11): absolute error, PIT, early-warning Brier, coverage under site loss; figures 33 and 34 | stage2/tables/extra_*.csv | about 5 min |
| 22_block_sensitivity.R | main intervals under bootstrap blocks of 1, 4, 6, 8 and 12 weeks (S2-D12); scripts 14, 17, 19 and 21 use the shared block bootstrap in lib_boot.R. Run order for re-scoring: 14, 17, 19, 21, 20, 22 | stage2/tables/block_sensitivity.csv | about 5 min |
| 23_calib_score.R | calibration sensitivity analysis (S2-D14): scores the state-dispersion models A:v2 and WR:v2 fitted by script 13; figure 35 | stage2/tables/calib_v2_*.csv | seconds |
| 24_table1_descriptives.R | the descriptive statistics of manuscript Table 1 (samples, sites, LOD shares, coverage, delays, admissions, scored dates) | stage2/tables/table1_descriptives.csv | under 1 min |

Publication figures: scripts 05, 14, 17, 19, 21 and 23 also write the manuscript figures through `scripts/lib_paperfig.R`. With `EID_FIGS=1` they write the Emerging Infectious Diseases versions to `eid_figures/` (Arial 10 pt, 600 dpi TIFF with LZW compression plus a 300 dpi PNG preview, 6.5 inches wide, multipanel figures split into one file per panel). The build of the manuscript (`../manuscript/build_eid.sh`) reads these files from `../manuscript/figures_eid/`, so copy the files of `eid_figures/` there after rerunning. Rerunning the scripts also rewrites tracked outputs in `eda/` and `stage2/`, and the figures and tables are reproduced exactly because every random step is seeded.

Run 17 before 19: script 17 rewrites `stage2/FIGURES.md` from the figure 29 entry on, and 19 then adds figure 32.

`scripts/lib_stage1.R` holds the shared stage 1 functions (data preparation, Stan and INLA fits). The Stan models are `scripts/stan/stage1.stan` (censored site-and-method model of log concentration with a smooth state level, size-dependent noise) and `scripts/stan/stage2.stan` (negative binomial forecast with partial pooling and the stage 1 uncertainty as measurement error).

## 4. Running the heavy steps (the queue runner)

The heavy steps are lines in `local_run/queue.txt`; `local_run/queue_done.txt` lists the lines finished. The runner `remote/run_queue_local.sh` (bash) runs the next lines up to a `BARRIER`, several at a time, at low priority; a line that fails 3 times is skipped; it stops when nothing is left. Every heavy script saves after each fit and resumes from its saved file, so stopping and restarting loses at most the fits in progress.

- Windows: from `analysis/`, `powershell -ExecutionPolicy Bypass -File remote\start_runner_windows.ps1 -Jobs 5`. This also starts `remote/keep_awake.ps1`, which keeps Windows from sleeping while the runner works. Progress: `Rscript remote/progress_windows.R`.
- Linux: `setsid nohup env PARALLEL=4 bash remote/run_queue_local.sh > local_run/logs/runner.out 2>&1 < /dev/null &`. Progress: `bash remote/progress_local.sh`.
- Each job runs 4 Stan chains, so use about (number of cores) / 4 jobs.
- Do not edit an R script while a job is running it, because Rscript reads the file as it goes and the job then fails at the end.
- To rerun from scratch, run scripts 00 to 09 first, then delete the heavy outputs (`stage1/rolling*`, `stage2/fc*`, `stage2/draws`, `stage2/siteloss`, `stage2/vintage`) and `local_run/queue_done.txt`, and start the runner. The queue is ordered so that every step waits for the outputs it needs. A full rerun takes several days on a 20-core computer running 5 jobs, most of it in the site-loss stage 1 fits of script 15.

## 5. Where the results are

- `eda/EDA_NOTES.md` (D1 to D19), `checks/CHECKS_NOTES.md` (C1 to C5), `stage1/PILOT_NOTES.md` (E1), `stage1/M2_NOTES.md`: data findings and decisions before modelling.
- `stage2/STAGE2_NOTES.md` (S2-D1 to D14): stage 2 design and later decisions.
- `stage2/REVIEW_FIXES.md`: review of the finished analysis and the re-scoring it led to.
- `stage2/CALIB_RESULTS.md`: calibration sensitivity analysis (S2-D14).
- `stage2/RESULTS_NOTES.md`: RQ1 (does wastewater help), RQ1a (cost of the reporting delay), RQ1b (value when hospital reporting stops), calibration.
- `stage2/SITELOSS_NOTES.md` (M5-D1 to D9) and `stage2/SITELOSS_RESULTS.md`: RQ2 (site loss, H2a to H2d) and the per-state table `stage2/tables/siteloss_by_state_h2.csv`.
- `stage2/VINTAGE_RESULTS.md`: RQ3 (exploratory), V-D1 and V-D2.
- `stage2/EXTRA_RESULTS.md`: secondary scores (absolute error, PIT, early-warning Brier, coverage under site loss), S2-D11.
- Figures: `eda/figures` (01 to 15), `checks/figures` (16 to 20), `stage1/figures` (21 to 23), `stage2/figures` (24 to 35). Every figure has a plain-words caption under it, collected in the `FIGURES.md` file of the same folder.
- `stage2/tables/`: every number in the results notes, `PAPER_TABLES.md` (manuscript Tables 2 to 4) and `table1_descriptives.csv` (manuscript Table 1).
