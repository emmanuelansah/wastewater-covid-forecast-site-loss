[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25639318.svg)](https://doi.org/10.5281/zenodo.25639318)

# Wastewater Surveillance and Robustness of State-Level COVID-19 Hospital Admission Forecasts to Site Loss, United States, 2022–2026

Code, results and manuscript for a study that asks whether SARS-CoV-2 wastewater data improve weekly forecasts of COVID-19 hospital admissions in US states, how much of any improvement is lost to publication delays and to the loss of sampling sites, and how much wastewater adds when hospital reporting is interrupted.

**Authors**

- Emmanuel Ansah, Department of Mathematics, Tulane University, New Orleans, Louisiana, USA (corresponding author, eansah@tulane.edu; ORCID [0009-0005-9633-0710](https://orcid.org/0009-0005-9633-0710))
- Emmanuel Kofi Frimpong, Kwame Nkrumah University of Science and Technology, Kumasi, Ghana (ORCID [0009-0004-0404-514X](https://orcid.org/0009-0004-0404-514X))

The manuscript has been prepared for *Emerging Infectious Diseases*. The code and results are archived on Zenodo at [doi:10.5281/zenodo.25639318](https://doi.org/10.5281/zenodo.25639318) (this DOI always leads to the latest version), and citation details are in [`CITATION.cff`](CITATION.cff).

## Main findings

Results are for 45 states (38 states with at least 3 sampling sites in the site-loss experiments), with forecasts scored from October 2023 through May 2026. An error ratio below 1 means that adding wastewater reduced forecast error relative to a model that uses hospital admissions alone.

| Question | Result |
|---|---|
| Does wastewater improve real-time forecasts 1, 2 and 3 weeks ahead? | Error ratios 0.966, 0.953 and 0.948, a reduction of 3% to 5%, larger when admissions were rising or falling |
| How much of the gain does the delay in publishing wastewater results cost? | About one third (median delay 12 days from collection to publication) |
| What does wastewater add when the latest 4 weeks of hospital data are missing? | Error reduced by 15% to 17% |
| How robust is the gain to the loss of sampling sites? | Removing half the sites at random kept 85% of the gain at 2 weeks ahead |
| Does scoring on revised hospital counts overstate skill? | Models fitted on counts as first published had 5% to 13% more error, and the wastewater gain did not shrink |

## Repository structure

```
.
├── README.md                 this file
├── CITATION.cff              how to cite the work
├── LICENSE                   MIT license for the code
├── LICENSE-CC-BY-4.0.md      license for the text, figures and results
├── ENVIRONMENT.md            software versions used
├── analysis/                 all analysis code and outputs (scripts run from this folder)
│   ├── README.md             detailed rerun guide: every script, its inputs, outputs and run time
│   ├── scripts/              R scripts 00 to 24, shared libraries and Stan models (scripts/stan/)
│   ├── remote/               queue runner for the long model-fitting jobs (Linux and Windows)
│   ├── local_run/queue.txt   the job queue as it was run
│   ├── data/raw/2026-10-30/  checksums and metadata of the 30 October 2026 data freeze (data not stored)
│   ├── eda/                  exploratory analysis: notes, tables, figures
│   ├── checks/               feasibility checks run before the Bayesian model
│   ├── stage1/               stage 1 (wastewater model) notes, design and signal
│   └── stage2/               stage 2 (forecast model): forecasts, scores, tables, figures and results notes
└── manuscript/               the EID manuscript (LaTeX source, Word file, PDF), appendix, figures and build script
```

## Data

All data are public. The analysis uses a freeze downloaded on 30 October 2026.

| Dataset | Source | Identifier | Use |
|---|---|---|---|
| SARS-CoV-2 wastewater sample-level data, National Wastewater Surveillance System (NWSS) | CDC, data.cdc.gov | [j9g8-acpt](https://data.cdc.gov/d/j9g8-acpt) | Wastewater concentrations, sites, laboratory methods |
| Weekly hospital respiratory data by state, National Healthcare Safety Network (NHSN) | CDC, data.cdc.gov | [ua7e-t2fy](https://data.cdc.gov/d/ua7e-t2fy) | Weekly COVID-19 hospital admissions |
| Archived versions of NHSN admissions and first-release dates of NWSS samples | Delphi Epidata, Carnegie Mellon University | [Epidata API](https://delphi.cmu.edu/epidata/) | Counts as first published, publication delays |
| County population estimates, Vintage 2025 | US Census Bureau | co-est2025-alldata | Population covered by wastewater sites |

Samples from the WastewaterSCAN program, which appear in the NWSS file under a separate noncommercial license, were excluded from the analysis.

The data files are not stored in this repository because of their size (the NWSS file is 310 MB) and the WastewaterSCAN license. Their SHA-256 checksums are in [`analysis/data/raw/2026-10-30/SHA256SUMS`](analysis/data/raw/2026-10-30/SHA256SUMS). Scripts `00_fetch_cdc_data.R` and `04_fetch_population_and_versions.R` download the sources again. The CDC datasets are updated weekly, so a new download is a later version and results will differ slightly from those reported.

## Software

R 4.6 with data.table, ggplot2, patchwork, posterior, jsonlite, scales and cmdstanr, with CmdStan 2.40.0. Exact versions are in [`ENVIRONMENT.md`](ENVIRONMENT.md). The manuscript build also uses pdfLaTeX, BibTeX, pandoc and Python 3 with python-docx.

## Reproducing the results

Every script runs from `analysis/` and starts with a comment block that states what it reads and writes. The full list, with run times, is in [`analysis/README.md`](analysis/README.md).

1. **From the saved outputs, in minutes.** The fitted forecasts are included (`analysis/stage2/fc`, `fc_v2`, `vintage` and `siteloss/scores`). Scripts `19_vintage_score.R`, `20_paper_tables.R`, `22_block_sensitivity.R` and `23_calib_score.R` rebuild Table 4, the calibration sensitivity analysis and the bootstrap sensitivity analysis from these files alone, and reproduce the committed tables exactly. Run scripts in the order given in `analysis/README.md`, because script 19 rewrites the figure captions in `stage2/FIGURES.md` from figure 32 on and script 21 then adds those of figures 33 and 34.
2. **From the public data, in under an hour.** Scripts `00`, `01`, `04` and `09` rebuild the data inputs. Scripts `05`, `14`, `17`, `21` and `24` then rebuild the remaining tables and figures from the saved forecasts. A new download contains later versions of the admission counts that serve as the truth for scoring, so these results can differ slightly from the reported ones.
3. **The full analysis, in about 6 days on a 20-core computer.** Scripts `10`, `13`, `15`, `16` and `18` refit every model through the queue runner described in `analysis/README.md`. About 160,000 Stan fits are involved, most of them in the site-loss experiments.

Random steps are seeded, so reruns on the same data reproduce the reported tables. The manuscript is rebuilt with `manuscript/build_eid.sh`.

## From the paper to the code

| Paper item | Script | Output |
|---|---|---|
| Table 1 | `24_table1_descriptives.R` | `stage2/tables/table1_descriptives.csv` |
| Table 2 | `14_stage2_score.R` | `stage2/tables/relative_wis_main.csv`, `delay_cost.csv`, `calibration.csv` |
| Table 3 | `17_siteloss_report.R` | `stage2/tables/siteloss_curves.csv`, `siteloss_curves_fallback.csv` |
| Table 4 | `19_vintage_score.R` | `stage2/tables/vintage_wis_ratio.csv`, `vintage_relative_wis.csv`, `vintage_relative_wis_difference.csv` |
| Figures 1 to 3 | `14_stage2_score.R` | `manuscript/figures_eid/24_*`, `25_*`, `26_*` |
| Figures 4 to 6 | `17_siteloss_report.R` | `manuscript/figures_eid/29_*`, `30_*`, `31_*` |
| Figure 7 (panels A and B) | `19_vintage_score.R` | `manuscript/figures_eid/32_vintage_check_A`, `_B` |
| Appendix Table 2 | `21_extra_scores.R` | `stage2/tables/extra_mae_relative.csv`, `extra_brier_relative.csv` |
| Appendix Table 3 | `17_siteloss_report.R` | `stage2/tables/siteloss_ordered_vs_random.csv` |
| Appendix Figures 2 to 4 | `05_eda_coverage_and_delays.R` | `manuscript/figures_eid/13_*`, `15_*`, `14_*` |
| Appendix Figures 5 and 6 | `14_stage2_score.R` | `manuscript/figures_eid/28_*`, `27_*` |
| Appendix Figures 7 and 9 | `21_extra_scores.R` | `manuscript/figures_eid/33_*`, `34_*` |
| Appendix Figure 8 | `23_calib_score.R` | `manuscript/figures_eid/35_*` |
| Block bootstrap sensitivity (Appendix) | `22_block_sensitivity.R` | `stage2/tables/block_sensitivity.csv` |
| Convergence diagnostics (Appendix) | `14_stage2_score.R` | `stage2/tables/fit_diagnostics.csv` |

The figure files are numbered by the analysis step that made them. With `EID_FIGS=1` the scripts write the manuscript versions to `analysis/eid_figures/`, and these files are copied to `manuscript/figures_eid/` for the manuscript build (see `analysis/README.md`). Appendix Figure 1, the model diagram, is drawn in LaTeX in `manuscript/paper1_eid_appendix.tex`.

## Protocol and analysis decisions

The research questions and hypotheses were fixed in a written protocol before any Bayesian forecast was scored. The protocol is summarized in the manuscript Appendix, and the full protocol document is not part of this repository. Every later choice is recorded as a numbered, dated decision in the notes files: D1 to D19 in `analysis/eda/EDA_NOTES.md`, C1 to C5 in `analysis/checks/CHECKS_NOTES.md`, E1 in `analysis/stage1/PILOT_NOTES.md`, S2-D1 to S2-D14 and S2-D16 in `analysis/stage2/STAGE2_NOTES.md`, M5-D1 to M5-D9 in `analysis/stage2/SITELOSS_NOTES.md` and V-D1 to V-D2 in `analysis/stage2/VINTAGE_RESULTS.md`. Corrections made after a review of the finished analysis are in `analysis/stage2/REVIEW_FIXES.md`. Departures from the protocol are listed in Appendix Table 1 of the manuscript.

The notes number the research questions as they were numbered during the analysis. The manuscript renumbers them as follows.

| Manuscript | Analysis notes | Question |
|---|---|---|
| RQ1, H1 | RQ1 | Does wastewater improve real-time forecasts? |
| RQ2, H2 | RQ1a | How much of the gain is lost to publication delay? |
| RQ3, H3 | RQ1b | What does wastewater add when hospital data are missing? |
| RQ4, H4a to H4d | RQ2, H2a to H2d | How does skill change as sites are lost? |
| RQ5, H5 | RQ3, H3 | Does evaluation on revised counts overstate skill? |

## Corrections

**Version 1.1.0.** In version 1.0.1 the 4-week hospital data blackout runs moved the training cutoff back by 4 days instead of 4 weeks, so the models in that scenario were trained on up to 3 weeks of admissions that should have been withheld. Scripts 13 and 14 are corrected, all six blackout runs are refitted, and the affected scores, tables and Figure 3 are replaced. The blackout error ratios change from 0.829, 0.839 and 0.847 to 0.835, 0.842 and 0.851 at 1, 2 and 3 weeks ahead, and the conclusions are unchanged. All other forecasts are unaffected. Details are in decision S2-D16 in `analysis/stage2/STAGE2_NOTES.md`.

## License

The code is released under the [MIT License](LICENSE). The manuscript text, figures, tables and other results are released under the [Creative Commons Attribution 4.0 International License](LICENSE-CC-BY-4.0.md). The source data remain under the terms of their providers.

## Contact

Emmanuel Ansah, eansah@tulane.edu
