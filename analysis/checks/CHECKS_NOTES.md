# Feasibility checks before the Bayesian model

Run 30 Oct 2026 with `scripts/06_feasibility_checks.R` (about 6 minutes). Figures 16 to 20 and captions in `figures/` and `FIGURES.md`; numbers in `tables/`.

Design: 45 continuously covered jurisdictions; forecast origins weekly from 7 Oct 2023 to May 2026; pooled linear regression of the change in log admissions 1, 2, 3 weeks ahead on the last two weekly changes (admissions only, model A), plus a crude state wastewater level and its two-week change (models W0 and WR); refitted at every origin on past data only; Gaussian quantiles on the log scale; WIS on 23 quantiles. About 14,400 scored forecasts per model; 2024 voluntary-reporting weeks excluded; WastewaterSCAN excluded.

## Results

Relative WIS against admissions only (below 1 = wastewater helps), log scale, 90 percent bootstrap interval over origins:

| Check | 1 week | 2 weeks | 3 weeks |
|---|---|---|---|
| 1. Oracle (sample usable when collected) | 0.964 (0.955 to 0.973) | 0.949 (0.937 to 0.962) | 0.943 (0.930 to 0.956) |
| 2. Real time (measured reporting delay) | 0.978 (0.972 to 0.986) | 0.966 (0.955 to 0.976) | 0.958 (0.945 to 0.972) |
| 3. Rising weeks, oracle | 0.977 | 0.906 | 0.898 |
| 3. Rising weeks, real time | 0.979 | 0.924 | 0.912 |
| 4. 4-week hospital blackout, real time | 0.894 (0.880 to 0.912) | 0.898 (0.880 to 0.918) | 0.905 (0.887 to 0.924) |
| 5. Random loss, oracle: all / half / quarter of sites | 0.964 / 0.973 / 0.980 | 0.949 / 0.961 / 0.971 | 0.943 / 0.954 / 0.965 |
| 5. Random loss, real time: all / half / quarter | 0.978 / 0.984 / 0.989 | 0.966 / 0.974 / 0.981 | 0.958 / 0.966 / 0.973 |

On the count scale the pattern is the same (oracle 0.960, 0.945, 0.925; real time 0.980, 0.960, 0.938). 80 percent intervals cover about 73 to 76 percent for every model, so the screening models are slightly overconfident, equally so with and without wastewater. Check 6: wastewater lowers 1-week error in 39 of 45 states (best NE, IN, NC, PA, CA about 7 to 9 percent; worst MI, TN, OR, MO, AZ 2 to 3 percent worse); rank correlation of the gain with population coverage -0.37 and with within-state agreement -0.32 (more coverage and more agreement, more gain), suggestive only.

## Verdict: go

1. Wastewater adds real but small value: 4 to 6 percent less error with instant results, 2 to 4 percent in real time. The intervals exclude no effect at every horizon.
2. The reporting delay removes roughly 30 to 40 percent of the potential gain (1 week: 3.6 to 2.2 percent; 3 weeks: 5.7 to 4.2 percent). This quantifies finding 18 of the EDA.
3. Gains are about twice as large in rising weeks at 2 and 3 weeks ahead (about 8 to 10 percent), supporting H1.
4. The largest gain is as a backup: with hospital data 4 weeks out of date, wastewater cuts error by about 10 percent at every horizon.
5. Random site loss degrades the gain smoothly and monotonically, with no cliff. RQ2 is measurable, but the differences are a percent or two, so the full study needs precise models and an honest uncertainty statement. H2a (flat over a wide range) is broadly supported.

## Caveats of this screening analysis

- The admissions-only comparator is a deliberately simple regression; a stronger baseline (the stage 2 Bayesian model, the CDC hub baseline) may shrink the gains.
- The wastewater feature is crude: non-detects at LOD/2, z-scores per site-method computed over the whole period (a small look-ahead shared by oracle and real time), a plain median across sites.
- The reporting delay of every sample is simulated from the 2026 distribution (D16); Biobot uses the Verily distribution.
- Admissions are final values, not as first published (RQ3 is not tested here).
- Bootstrap intervals resample origin weeks and ignore correlation between neighbouring weeks, so they are too narrow.
- Phases are defined from final data on the target week, as planned.
- The blackout screening (row 4) moved the training cutoff back by 4 days instead of 4 weeks (S2-D16), so its values are approximate. The Bayesian blackout runs are corrected.

## Consequences for the Bayesian stage

- C1. Proceed with the two-stage Bayesian model as planned. The stage 1 model (censoring, site-method offsets, size-dependent noise, smoothing) should increase the wastewater signal over this crude version. Script 14 compares the Bayesian results with this screening run.
- C2. Two findings become headline results alongside RQ2: the cost of the reporting delay (oracle against real time, D19), added to the protocol as RQ1a, and the backup value in a hospital data blackout, added as RQ1b. Both were added before any Bayesian model was fitted.
- C3. Keep site-loss schemes B to E, and report them in both oracle and real-time settings. Outcome: the final site-loss experiments used the real-time setting only (M5-D2), a departure listed in the manuscript Appendix.
- C4. Stratifiers, fixed before any Bayesian forecast was scored: epidemic phase (as above), population coverage (under 25, 25 to 50, over 50 percent), within-state agreement (median split). Outcome: the final analysis grouped agreement in tertiles, a departure listed in the manuscript Appendix.
- C5. Calibration needs attention: the Bayesian stage 2 must reach close to nominal interval coverage, or WIS comparisons will mix sharpness and miscalibration.
