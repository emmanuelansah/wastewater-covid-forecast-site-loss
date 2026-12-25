# Step 1: load the 30 Oct 2026 data freeze, save RDS, print a profile.
#
# Inputs  : data/raw/2026-10-30/ (j9g8-acpt SARS-CoV-2 samples, ua7e-t2fy NHSN weekly)
# Outputs : data/interim/ww_samples.rds, data/interim/nhsn_weekly.rds,
#           eda/tables/profile_ww_null_fraction.csv
# Run from analysis/:  Rscript scripts/01_load_and_profile.R

suppressPackageStartupMessages({
  library(data.table)
  library(jsonlite)
})

raw <- "data/raw/2026-10-30"
dir.create("data/interim", showWarnings = FALSE, recursive = TRUE)
dir.create("eda/tables", showWarnings = FALSE, recursive = TRUE)

# ---------------------------------------------------------------- wastewater
ww <- fread(file.path(raw, "j9g8-acpt_sars_cov2_samples.csv"),
            colClasses = list(character = c("site", "county_fips", "sample_id")))
ww[, sample_collect_date := as.IDate(substr(sample_collect_date, 1, 10))]
saveRDS(ww, "data/interim/ww_samples.rds")

cat("=== NWSS SARS-CoV-2 sample-level (j9g8-acpt) ===\n")
cat(sprintf("rows %s; distinct sample_id %s; sites %s; jurisdictions %d\n",
            format(nrow(ww), big.mark = ","), format(uniqueN(ww$sample_id), big.mark = ","),
            format(uniqueN(ww$site), big.mark = ","), uniqueN(ww$state_territory)))
cat("collect dates", format(min(ww$sample_collect_date)), "to", format(max(ww$sample_collect_date)), "\n")
for (col in c("source", "sample_location", "sample_matrix", "pcr_target_units",
              "pcr_gene_target_agg", "pcr_target_detect", "hum_frac_target_mic")) {
  cat("\n", col, ":\n", sep = "")
  print(head(ww[, .N, by = col][order(-N)], 10))
}

conc <- ww$pcr_target_avg_conc
cat(sprintf("\nnull conc %d; zero conc %.1f%%; conc<=LOD %.1f%%; detect=no %.1f%%\n",
            sum(is.na(conc)), 100 * mean(conc == 0, na.rm = TRUE),
            100 * mean(conc <= ww$lod_sewage, na.rm = TRUE),
            100 * mean(ww$pcr_target_detect == "no", na.rm = TRUE)))
cat(sprintf("lod_sewage null %.1f%%; flowpop null %.1f%%; mic_lin null %.1f%%\n",
            100 * mean(is.na(ww$lod_sewage)), 100 * mean(is.na(ww$pcr_target_flowpop_lin)),
            100 * mean(is.na(ww$pcr_target_mic_lin))))
cat(sprintf("lab-method codes %d; sites with >1 code %d\n", uniqueN(ww$major_lab_method),
            ww[, uniqueN(major_lab_method), by = site][V1 > 1, .N]))
cat(sprintf("duplicate site x date x gene x method rows %d\n",
            sum(duplicated(ww, by = c("site", "sample_collect_date", "pcr_gene_target_agg", "major_lab_method")))))

nulls <- sort(sapply(ww, function(x) mean(is.na(x) | (if (is.character(x)) x == "" else FALSE))), decreasing = TRUE)
fwrite(data.table(column = names(nulls), null_frac = round(nulls, 4)), "eda/tables/profile_ww_null_fraction.csv")

# ---------------------------------------------------------------- NHSN
nh <- fread(file.path(raw, "ua7e-t2fy_nhsn_weekly.csv"))
nh[, weekendingdate := as.IDate(substr(weekendingdate, 1, 10))]
saveRDS(nh, "data/interim/nhsn_weekly.rds")

meta <- fromJSON(file.path(raw, "meta_ua7e-t2fy.json"))
desc <- setNames(meta$columns$description, meta$columns$fieldName)
cat("\n=== NHSN weekly (ua7e-t2fy) ===\n")
for (k in c("totalconfc19newadm", "totalconfc19newadmhosprep", "totalconfc19newadmperchosprep", "numinptbeds"))
  cat(k, ": ", substr(desc[[k]], 1, 160), "\n", sep = "")
cat(sprintf("rows %s; jurisdictions %d; weeks %s to %s (%d)\n", format(nrow(nh), big.mark = ","),
            uniqueN(nh$jurisdiction), min(nh$weekendingdate), max(nh$weekendingdate), uniqueN(nh$weekendingdate)))
cat("jurisdiction codes:", sort(unique(nh$jurisdiction)), "\n")
cat(sprintf("totalconfc19newadm null %.1f%%; first non-null week %s\n",
            100 * mean(is.na(nh$totalconfc19newadm)), min(nh[!is.na(totalconfc19newadm), weekendingdate])))
