# Step 9: inputs for the rolling stage 1 fits (M2). Light, runs on the laptop in seconds.
# Run from analysis/:  Rscript scripts/09_stage1_inputs.R
# Writes data/interim/ww_stage1_input.rds (only the columns stage 1 needs, plus a publication date
# per sample) and stage1/rolling_design.csv (states and forecast dates). Upload the .rds to Modal.

suppressPackageStartupMessages(library(data.table))
source("scripts/lib_stage1.R")

ww <- readRDS("data/interim/ww_samples.rds")
ww <- ww[source != "WastewaterSCAN" & sample_location == "wwtp",
         .(state_territory, source, sample_location, site, sample_collect_date, pcr_target_avg_conc,
           pcr_target_units, pcr_target_detect, lod_sewage, major_lab_method, sample_matrix, population_served)]

# publication date: one draw per sample from the measured 2026 delay distribution of its source (D16),
# as in the feasibility checks; Biobot (before 2024) borrows the contractor (Verily) distribution.
# Drawn once here so every forecast date sees the same history.
set.seed(20261030)
dl <- fread("eda/tables/nwss_reporting_delay.csv")
draw_delay <- function(src, n) { d <- dl[source == src]; sample(d$delay, n, replace = TRUE, prob = d$N) }
setorder(ww, state_territory, site, sample_collect_date)
ww[, dsrc := fifelse(source == "State_Territory", "State_Territory", "CDC_Verily")]
ww[, delay := draw_delay(dsrc[1], .N), by = dsrc]
ww[, `:=`(avail = sample_collect_date + delay, dsrc = NULL)]
saveRDS(ww, "data/interim/ww_stage1_input.rds")

panel <- fread("eda/tables/jurisdiction_coverage_panel.csv")[continuous_strict == TRUE, state]
# scored forecast dates as in the checks (from 7 Oct 2023), plus earlier dates from 3 Dec 2022 whose
# signals are only used to train stage 2 (S2-D1 in stage2/STAGE2_NOTES.md)
origins <- seq(as.IDate("2022-12-03"), WIN[2], by = 7L)
fwrite(CJ(state = sort(panel), origin = origins)[, scored := origin >= as.IDate("2023-10-07")],
       "stage1/rolling_design.csv")
cat(nrow(ww), "samples;", length(panel), "states;", length(origins), "forecast dates;",
    "median delay", median(ww$delay), "days\n")
