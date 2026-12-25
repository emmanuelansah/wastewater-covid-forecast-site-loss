# Step 4: fetch the extra sources needed for round 3 into the 30 Oct 2026 freeze.
#
# 1. Census Vintage 2025 county population estimates (for coverage = people served / state population).
# 2. Delphi legacy COVIDcast: NHSN weekly COVID-19 admissions by state as first published and
#    at later lags (versions exist from Nov 2024), to measure how much counts are revised.
# 3. Delphi Epidata V5 archive: NWSS SARS-CoV-2 samples by release (from Feb 2026), to measure
#    how long a sample takes to appear in the public data.
# Files are skipped if already present, so re-running does not re-download.
# Run from analysis/:  Rscript scripts/04_fetch_population_and_versions.R

suppressPackageStartupMessages({
  library(data.table)
  library(jsonlite)
})

raw <- "data/raw/2026-10-30"
options(timeout = 600)

# ------------------------------------------------------------------ 1. Census
f_census <- file.path(raw, "census_co-est2025-alldata.csv")
if (!file.exists(f_census))
  download.file("https://www2.census.gov/programs-surveys/popest/datasets/2020-2025/counties/totals/co-est2025-alldata.csv",
                f_census, mode = "wb", quiet = TRUE)
cat("census rows:", nrow(fread(f_census, encoding = "Latin-1")), "\n")

# ------------------------------------------------------------------ 2. NHSN versions by lag
f_nhsn <- file.path(raw, "delphi_nhsn_covid_admissions_by_lag.csv")
if (!file.exists(f_nhsn)) {
  out <- rbindlist(lapply(c(1, 2, 3, 4, 6, 8), function(k) {
    u <- paste0("https://api.delphi.cmu.edu/epidata/covidcast/?data_source=nhsn&signal=confirmed_admissions_covid_ew",
                "&geo_type=state&time_type=week&geo_value=*&time_values=202447-202643&lag=", k)
    r <- fromJSON(u)
    stopifnot(r$result == 1)
    Sys.sleep(2)
    as.data.table(r$epidata)[, .(geo_value, time_value, issue, lag, value)]
  }))
  fwrite(out, f_nhsn)
}
cat("nhsn version rows:", nrow(fread(f_nhsn)), "\n")

# ------------------------------------------------------------------ 3. NWSS releases
f_nwss <- file.path(raw, "delphi_nwss_covid_first_release.csv")
if (!file.exists(f_nwss)) {
  rt <- as.IDate(substr(fromJSON(
    "https://delphi.cmu.edu/epidata/v5/metadata/report_times/?source=nwss&signal=covid_avg_conc")$report_times, 1, 10))
  rt <- rt[rt <= as.IDate("2026-10-30")]
  out <- rbindlist(lapply(seq_along(rt), function(i) {
    r <- rt[i]
    u <- paste0("https://delphi.cmu.edu/epidata/v5/archive/?source=nwss&signal=covid_avg_conc&geo_type=sewershed",
                "&report_time_query=", r, ":", r, "&reference_times=", r - 35L, ":", r,
                "&columns=report_time,geo_value,reference_time,nwss_source,sample_index&format=csv&limit=-1")
    d <- fread(u, colClasses = "character")
    cat(sprintf("release %s: %d rows\n", r, nrow(d)))
    Sys.sleep(13)   # anonymous limit is 5 requests a minute on /archive/
    d
  }))
  fwrite(out, f_nwss)
}
cat("nwss release rows:", nrow(fread(f_nwss)), "\n")

# checksums for the whole freeze folder: SHA256SUMS records the original 30 Oct 2026 freeze and is never
# overwritten; a later run writes SHA256SUMS.downloaded so the two can be compared
files <- sort(list.files(raw, pattern = "\\.(csv|json)$"))
sums <- vapply(file.path(raw, files), function(f) system2("sha256sum", shQuote(f), stdout = TRUE), "")
manifest <- file.path(raw, if (file.exists(file.path(raw, "SHA256SUMS"))) "SHA256SUMS.downloaded" else "SHA256SUMS")
writeLines(sub(paste0(raw, "/"), "", sums, fixed = TRUE), manifest)
