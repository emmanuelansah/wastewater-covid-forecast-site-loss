# Progress of the calibration rerun (S2-D14): dates done per v2 job, failures, rough finish time.
# Usage, from analysis/:  Rscript remote/progress_calib.R
target <- c(WR_b0_h1 = 109, WR_b0_h2 = 107, WR_b0_h3 = 105, A_b0_h1 = 109, A_b0_h2 = 107, A_b0_h3 = 105)  # scored dates as in v1
log <- readLines("local_run/logs/runner.log")
st <- tail(grep("local runner started", log), 1)
t0 <- as.POSIXct(substr(log[st], 1, 19))
now <- Sys.time()
for (k in names(target)) {
  f <- file.path("stage2/fc_v2", paste0(k, ".rds"))
  n <- 0; err <- 0; div <- 0; rh <- NA; sec <- NA
  if (file.exists(f)) {
    d <- tryCatch(readRDS(f)$diag, error = function(e) NULL)
    if (!is.null(d)) {
      n <- nrow(d); err <- sum(!is.na(d$error)); div <- sum(d$divergences > 0, na.rm = TRUE)
      rh <- suppressWarnings(max(d$max_rhat, na.rm = TRUE)); sec <- median(d$seconds, na.rm = TRUE)
    }
  }
  el <- as.numeric(difftime(now, t0, units = "hours"))
  eta <- if (n > 0) format(now + (target[k] - n) * el / n * 3600, "%H:%M %d %b") else "?"
  cat(sprintf("%-9s %3d/%3d dates  errors %d  fits with divergences %d  max R-hat %.3f  median %.0f s/date  est. finish %s\n",
              k, n, target[k], err, div, rh, sec, eta))
}
cat("failed lines since start:", sum(grepl("FAIL", log[st:length(log)])), "\n")
cat(tail(log, 2), sep = "\n")
