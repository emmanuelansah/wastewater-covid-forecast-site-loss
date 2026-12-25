# Step 24: descriptive statistics for Table 1 of the manuscript (data and network characteristics).
# Light; runs in under a minute. Run from analysis/:  Rscript scripts/24_table1_descriptives.R
# Reads data/interim/ww_stage1_input.rds (script 09), data/interim/nhsn_weekly.rds (script 01),
#   eda/tables/population_coverage_by_state.csv and eda/tables/nwss_reporting_delay.csv (script 05),
#   stage1/rolling_signal.csv (the 45 panel states), stage2/scored_forecasts.rds (script 14) and
#   stage2/tables/siteloss_by_state_h2.csv (script 17).
# Writes stage2/tables/table1_descriptives.csv (one row per Table 1 line, in table order).
# Definitions: wastewater samples are those collected October 1, 2022, through May 30, 2026, in the 45
# panel states, WastewaterSCAN excluded (decision D15). A sample is at or below the LOD when
# pcr_target_detect is "no". A site-method series is site x laboratory method x units x matrix (D9).
# Weeks end on Saturday. Hospital weeks are the scored period, October 7, 2023, through May 30, 2026,
# without the weeks ending May 11 through November 2, 2024 (D1).
suppressMessages(library(data.table))

states <- unique(fread("stage1/rolling_signal.csv")$state)
ww <- as.data.table(readRDS("data/interim/ww_stage1_input.rds"))
ww <- ww[toupper(state_territory) %in% states]
ww[, date := as.IDate(sample_collect_date)]
ww <- ww[date >= as.IDate("2022-10-01") & date <= as.IDate("2026-05-30")]
ww[, `:=`(cens = pcr_target_detect == "no", week = date + (7L - wday(date)), state = toupper(state_territory))]
ww[, series := paste(site, major_lab_method, pcr_target_units, sample_matrix, sep = "|")]

fmt <- function(x, d = 0) formatC(x, format = "f", digits = d, big.mark = ",")
med_range <- function(x, d = 0) sprintf("%s (%s-%s)", fmt(median(x), d), fmt(min(x), d), fmt(max(x), d))
med_iqr <- function(x) sprintf("%s (%s-%s)", fmt(median(x)), fmt(quantile(x, 0.25, names = FALSE)),
                               fmt(quantile(x, 0.75, names = FALSE)))
wmed <- function(v, n) { o <- order(v); v[o][which(cumsum(n[o]) >= sum(n) / 2)[1]] }

rows <- list()
add <- function(section, label, value) rows[[length(rows) + 1]] <<- data.table(section, label, value)

sec <- "Wastewater, October 2022-May 2026"
add(sec, "Samples used", fmt(nrow(ww)))
add(sec, "Sites", fmt(uniqueN(ww$site)))
add(sec, "Site-method series", fmt(uniqueN(ww$series)))
add(sec, "Sites per state over the period, median (range)", med_range(ww[, uniqueN(site), by = state]$V1))
add(sec, "Sites reporting per state-week, median (IQR)", med_iqr(ww[, uniqueN(site), by = .(state, week)]$V1))
add(sec, "Samples at or below the LOD, overall, %", fmt(100 * mean(ww$cens), 1))
for (y in 2022:2026) add(sec, sprintf("Samples at or below the LOD, %d, %%", y), fmt(100 * mean(ww[year(date) == y]$cens), 1))
cov <- fread("eda/tables/population_coverage_by_state.csv")[state %in% states]
add(sec, "Population covered in a typical week, median state, % (range)",
    sprintf("%s (%s-%s)", fmt(100 * median(cov$typical)), fmt(100 * min(cov$typical), 1), fmt(100 * max(cov$typical))))
add(sec, "States with coverage <25%, no.", fmt(sum(cov$typical < 0.25)))
dl <- fread("eda/tables/nwss_reporting_delay.csv")
add(sec, "Days from collection to publication, median", fmt(wmed(dl$delay, dl$N)))
add(sec, "Days from collection to publication, contract laboratories, median",
    fmt(dl[grepl("Verily|Biobot", source), wmed(delay, N)]))
add(sec, "Days from collection to publication, state laboratories, median",
    fmt(dl[grepl("State", source), wmed(delay, N)]))

sec <- "Hospital admissions, October 7, 2023-May 30, 2026"
nh <- as.data.table(readRDS("data/interim/nhsn_weekly.rds"))[jurisdiction %in% states]
nh <- nh[weekendingdate >= as.IDate("2023-10-07") & weekendingdate <= as.IDate("2026-05-30") &
         !(weekendingdate >= as.IDate("2024-05-11") & weekendingdate <= as.IDate("2024-11-02"))]
wk <- nh[, .(adm = sum(totalconfc19newadm, na.rm = TRUE)), by = weekendingdate]
add(sec, "Weeks", fmt(nrow(wk)))
add(sec, "Total admissions", fmt(sum(wk$adm)))
add(sec, "Weekly admissions across the 45 states, median (range)", med_range(wk$adm))

sec <- "Forecast evaluation"
sf <- readRDS("stage2/scored_forecasts.rds")
nd <- sf[model == "WR" & blackout == 0, uniqueN(origin), by = h][order(h)]$V1
add(sec, "Scored forecast dates, 1, 2, and 3 weeks ahead", paste(nd, collapse = ", "))
add(sec, "States in site-loss experiments", fmt(uniqueN(fread("stage2/tables/siteloss_by_state_h2.csv")$state)))

out <- rbindlist(rows)
fwrite(out, "stage2/tables/table1_descriptives.csv")
print(out, nrows = 100)
