# Step 12: stage 2 wastewater inputs, from the rolling stage 1 fits. Light; runs where the stage 1 results are.
# Run from analysis/:  Rscript scripts/12_stage2_features.R
# For each state, forecast date and mode, from the fit made on that date (the refit with longer chains
# where the first fit was flagged, S2-D2):
#   lev    = latest week's level minus the mean level over the past 52 weeks of the same fit
#   lev_sd = posterior sd of the latest week's level (stage 1 uncertainty, used as measurement error)
#   chg    = latest week's level minus the level 2 weeks earlier
# Both are differences within one fit, so they do not depend on how site offsets are centred (S2-D3).
#   stale  = newest sample more than 21 days before the forecast date, or lev_sd above 1.5: the level is
#            then an extrapolation (e.g. TN Sept 2024 to July 2026, WastewaterSCAN only), and stage 2
#            treats the week as having no wastewater information (S2-D4)
# Writes stage2/features.csv

suppressPackageStartupMessages(library(data.table))
dir.create("stage2", showWarnings = FALSE)

read_dir <- function(dir, mode) {
  f <- list.files(file.path(dir, mode), pattern = "\\.rds$", full.names = TRUE)
  rbindlist(lapply(f, function(x) {
    r <- readRDS(x); st <- sub("\\.rds$", "", basename(x))
    if (!nrow(r$diag)) return(NULL)
    ok <- r$diag[is.na(error), .(origin, max_rhat_mu, divergences, last_sample)]
    merge(r$mu[, .(origin, week, mean, sd)], ok, by = "origin")[, `:=`(state = st, mode = mode)]
  }))
}

feat <- rbindlist(lapply(c("realtime", "oracle"), function(m) {
  first <- read_dir("stage1/rolling", m)[, src := "first"]
  refit <- if (dir.exists(file.path("stage1/rolling_refit", m))) read_dir("stage1/rolling_refit", m)[, src := "refit"] else NULL
  if (!is.null(refit) && nrow(refit)) first <- first[!unique(refit[, .(state, origin)]), on = .(state, origin)]
  mu <- rbind(first, refit, fill = TRUE)
  setorder(mu, state, origin, week)
  mu[, {
    i <- which(week == origin)
    if (length(i) != 1) return(NULL)
    past <- week > origin[1] - 7L * 52L
    .(lev = mean[i] - mean(mean[past]), lev_sd = sd[i],
      chg = if (i > 2) mean[i] - mean[i - 2] else NA_real_,
      age_days = as.integer(origin[1] - last_sample[1]),
      fit_weeks = .N, rhat = max_rhat_mu[1], divergences = divergences[1], src = src[1])
  }, by = .(state, mode, origin)]
}))
feat[, stale := age_days > 21 | lev_sd > 1.5 | is.na(chg)]
fwrite(feat, "stage2/features.csv")
cat(nrow(feat), "rows;", feat[, uniqueN(origin)], "forecast dates;", feat[, uniqueN(state)], "states\n")
print(feat[, .(rows = .N, refit = sum(src == "refit"), still_flagged = sum(rhat > 1.05), missing_chg = sum(is.na(chg)), stale = sum(stale),
               lev_sd_median = round(median(lev_sd), 3), lev_range_usable = paste(round(range(lev[!stale]), 2), collapse = " to ")), by = mode])
