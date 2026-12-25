# Step 0: download the two CDC datasets that scripts 01 to 24 start from.
#
# Datasets (data.cdc.gov; licence in the metadata: "Public Domain U.S. Government"). The sample file also
# holds WastewaterSCAN rows, which come under separate terms of use and are left out of every analysis.
#   j9g8-acpt  NWSS SARS-CoV-2 wastewater sample-level data  -> j9g8-acpt_sars_cov2_samples.csv
#   ua7e-t2fy  NHSN weekly hospital respiratory data by state  -> ua7e-t2fy_nhsn_weekly.csv
# The paper used the freeze downloaded on 30 Oct 2026, whose checksums are in data/raw/2026-10-30/SHA256SUMS.
# Both datasets are updated weekly, so a new download is a later version: rows are added and earlier
# values can be revised, and results will differ slightly from the paper. Files already present are
# never overwritten.
#
# Run from analysis/:  Rscript scripts/00_fetch_cdc_data.R [output folder, default data/raw/2026-10-30]
# Writes the two CSV files and SHA256SUMS.downloaded (checksums of what was downloaded) in that folder.
# Uses the Socrata API (https://data.cdc.gov/resource/<id>.csv), read in pages of 50,000 rows in a
# fixed order; the CSV layout (columns, quoting, date format) is the same as in the 2026-10-30 freeze.

args <- commandArgs(trailingOnly = TRUE)
out <- if (length(args) >= 1) args[1] else "data/raw/2026-10-30"
dir.create(out, showWarnings = FALSE, recursive = TRUE)

fetch <- function(id, file, page = 50000L) {
  dest <- file.path(out, file)
  if (file.exists(dest)) { message(file, " already present, not downloaded"); return(invisible(dest)) }
  tmp <- tempfile(fileext = ".csv"); con <- file(dest, "w"); offset <- 0L; n <- 0L
  repeat {
    url <- sprintf("https://data.cdc.gov/resource/%s.csv?$limit=%d&$offset=%d&$order=:id", id, page, offset)
    url <- utils::URLencode(url)
    download.file(url, tmp, quiet = TRUE, mode = "wb")
    lines <- readLines(tmp, warn = FALSE, encoding = "UTF-8")
    body <- lines[-1]
    if (offset == 0L) writeLines(lines[1], con)
    if (length(body) == 0L) break
    writeLines(body, con); n <- n + length(body); offset <- offset + page
    message(sprintf("%s: %s rows", id, format(n, big.mark = ",")))
    if (length(body) < page) break
  }
  close(con); unlink(tmp)
  invisible(dest)
}

fetch("j9g8-acpt", "j9g8-acpt_sars_cov2_samples.csv")
fetch("ua7e-t2fy", "ua7e-t2fy_nhsn_weekly.csv")

files <- file.path(out, c("j9g8-acpt_sars_cov2_samples.csv", "ua7e-t2fy_nhsn_weekly.csv"))
sums <- vapply(files, function(f) {
  r <- tryCatch(system2("sha256sum", shQuote(f), stdout = TRUE), error = function(e) NA_character_)
  if (length(r) == 0 || is.na(r[1])) NA_character_ else strsplit(r[1], " +")[[1]][1]
}, character(1))
writeLines(paste(sums, basename(files), sep = "  "), file.path(out, "SHA256SUMS.downloaded"))
message("Done. Compare SHA256SUMS.downloaded with SHA256SUMS to see whether the files match the 2026-10-30 freeze.")
