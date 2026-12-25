# Step 18 (M6, RQ3, exploratory): stage 2 refitted on admissions as they were published at the time.
# Same model, rows and training rule as script 13 (normal reporting, b = 0), but at each forecast date t
# every admission count, in the inputs and in the training targets, is the version published by t
# (Delphi NHSN versions at lags 1, 2, 3, 4, 6 and 8 weeks; D17). Forecasts are scored, as before,
# against the final counts. Comparing with the script 13 forecasts on the same dates shows how much
# evaluation on revised data flatters the models (H3).
# Usage, from analysis/:  Rscript scripts/18_vintage_stage2.R WR 1   (model A or WR, horizon 1 to 3)
#   optional 3rd argument: forecast dates separated by ";" (test run, written to stage2/test/)
# Vintage rule (V-D1): the forecast at t is made once week t is first published (issue week t + 7 days),
#   so week w is known at lag L = (t - w) / 7 + 1. For L <= 8 the version at the largest available lag
#   not above L is used (lags 5 and 7 were not fetched); for L > 8, or where no version exists (weeks
#   before 23 Nov 2024), the final count is used. Wastewater inputs are the real-time stage 1 features of
#   script 13 (they already respect publication dates; NWSS concentration versions exist only from Feb 2026).
# Writes stage2/vintage/<model>_h<h>.rds after every date (resumable).

args <- commandArgs(trailingOnly = TRUE)
model <- args[1]; hh <- as.integer(args[2])
stopifnot(model %in% c("A", "WR"))
script_dir <- dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE))))
source(file.path(script_dir, "lib_stage1.R"))   # WIN, data.table
suppressPackageStartupMessages(library(cmdstanr))

Q <- c(0.01, 0.025, seq(0.05, 0.95, 0.05), 0.975, 0.99)
GAP <- as.IDate(c("2024-05-11", "2024-11-02"))
FIRST_TRAIN <- as.IDate("2022-12-03")
FIRST_VINTAGE <- as.IDate("2024-12-07")   # first date whose three input weeks all have a first release
LAGS <- c(1L, 2L, 3L, 4L, 6L, 8L)

panel <- sort(unique(fread("stage1/rolling_design.csv")$state))
nh <- readRDS("data/interim/nhsn_weekly.rds")[, .(state = jurisdiction, week = weekendingdate, adm = totalconfc19newadm)]
nh <- nh[state %in% panel & !is.na(adm)][order(state, week)][, in_gap := week %between% GAP]

ew_end <- function(ew) {   # MMWR epiweek (yyyyww) to its Saturday
  y <- ew %/% 100; w <- ew %% 100; j4 <- as.IDate(sprintf("%d-01-04", y))
  as.IDate(j4 - (as.integer(format(j4, "%u")) %% 7L) + 7L * (w - 1L) + 6L)
}
ver <- fread("data/raw/2026-10-30/delphi_nhsn_covid_admissions_by_lag.csv")[!is.na(value)]
ver <- ver[, .(state = toupper(geo_value), week = ew_end(time_value), lag, value)][state %in% panel]

# admissions as known at forecast date t (V-D1)
asof <- function(t) {
  x <- nh[week <= t, .(state, week, adm, in_gap, L = as.integer(t - week) %/% 7L + 1L)]
  x[, use_lag := vapply(L, function(l) if (l > 8L) NA_integer_ else max(LAGS[LAGS <= l]), integer(1))]
  x <- merge(x, ver, by.x = c("state", "week", "use_lag"), by.y = c("state", "week", "lag"), all.x = TRUE)
  x[!is.na(value), adm := value][, value := NULL][order(state, week)]
}
make_rows <- function(a) {   # as script 13 with b = 0, on a given admissions series
  a <- copy(a)[, y := log1p(adm)]
  base <- a[, .(origin = week, adm0 = adm, y0 = y, d1 = y - shift(y), d2 = shift(y) - shift(y, 2L),
                bad_in = in_gap | shift(in_gap) | shift(in_gap, 2L)), by = state]
  tgt <- a[, .(origin = week, adm_h = shift(adm, -hh), gap_h = shift(in_gap, -hh), target_week = shift(week, -hh)), by = state]
  r <- merge(base, tgt, by = c("state", "origin"))
  r[!is.na(adm_h) & !is.na(d2) & !bad_in & !gap_h & target_week <= WIN[2] & origin >= FIRST_TRAIN]
}
feat <- fread("stage2/features.csv")[mode == "realtime", .(state, origin = as.IDate(origin), lev, lev_sd, chg, stale)]
add_feat <- function(r) {
  r <- merge(r, feat, by = c("state", "origin"))
  r[stale == TRUE, `:=`(lev = 0, lev_sd = 1e-3, chg = 0)]   # S2-D4
  r[, `:=`(s = match(state, panel), adm_h = as.integer(round(adm_h)), lev_sd = pmax(lev_sd, 1e-3))]
}
final_rows <- add_feat(make_rows(nh))   # final counts: the scoring truth and the list of scored test rows

test_dates <- if (length(args) >= 3) as.IDate(strsplit(args[3], ";")[[1]]) else NULL
out_file <- sprintf("stage2/%s/%s_h%d.rds", if (is.null(test_dates)) "vintage" else "test", model, hh)
dir.create(dirname(out_file), showWarnings = FALSE, recursive = TRUE)
load_res <- function(f) tryCatch(readRDS(f), error = function(e) NULL)
res <- if (file.exists(out_file)) load_res(out_file) else NULL
if (is.null(res) && file.exists(paste0(out_file, ".bak"))) res <- load_res(paste0(out_file, ".bak"))
if (is.null(res)) res <- list(fc = data.table(), diag = data.table())
save_res <- function(res) {
  tmp <- paste0(out_file, ".tmp"); saveRDS(res, tmp)
  if (file.exists(out_file)) file.copy(out_file, paste0(out_file, ".bak"), overwrite = TRUE)
  file.rename(tmp, out_file)
}

# the dates scored in script 13 for this model and horizon, from the first vintage date on
done13 <- readRDS(sprintf("stage2/fc/%s_b0_h%d.rds", model, hh))$fc
# V-D2 (3 Nov 2026): every second of those dates, as in the site-loss runs (M5-D3), to keep the compute to
# about 4 hours; dates fitted before this rule are kept (scoring uses rows present for both models)
all_dates <- sort(unique(done13[origin >= FIRST_VINTAGE, origin]))
origins <- if (is.null(test_dates)) all_dates[seq(1, length(all_dates), by = 2)] else test_dates
if (nrow(res$diag)) res$diag <- res$diag[is.na(error)]
todo <- as.IDate(setdiff(origins, res$diag$origin))
cat(sprintf("vintage %s h %d: %d forecast dates to fit (%d done)\n", model, hh, length(todo), length(origins) - length(todo)))
mod <- cmdstan_model(file.path(script_dir, "stan", "stage2.stan"))
use_ww <- as.integer(model != "A")

for (t in sort(todo)) {
  t <- as.IDate(t)
  a_t <- asof(t)
  tr <- add_feat(make_rows(a_t))[target_week <= t]                 # targets already published at t, as published
  # test rows: the scored rows of script 13 (truth = final count), with the inputs as published at t
  vin <- copy(a_t)[, y := log1p(adm)][, .(origin = week, adm0 = adm, y0 = y, d1 = y - shift(y), d2 = shift(y) - shift(y, 2L)), by = state]
  te <- merge(final_rows[origin == t, !c("adm0", "y0", "d1", "d2")], vin[origin == t], by = c("state", "origin"))
  dl <- list(N = nrow(tr), S = length(panel), s = tr$s, y = tr$adm_h, off = tr$y0, d1 = tr$d1, d2 = tr$d2,
             use_ww = use_ww, lev = tr$lev, lev_sd = tr$lev_sd, chg = tr$chg,
             M = nrow(te), s_new = te$s, off_new = te$y0, d1_new = te$d1, d2_new = te$d2,
             lev_new = te$lev, lev_sd_new = te$lev_sd, chg_new = te$chg)
  init <- function() list(a0 = 0, sa = 0.1, za = rep(0, length(panel)), b1 = 0, b2 = 0,
                          c1 = rep(0, use_ww), c2 = rep(0, use_ww), s1 = rep(0.1, use_ww), s2 = rep(0.1, use_ww),
                          z1 = rep(0, use_ww * length(panel)), z2 = rep(0, use_ww * length(panel)),
                          lev_z = rep(0, use_ww * nrow(tr)), inv_sqrt_phi = 0.3)
  t0 <- Sys.time()
  for (attempt in 1:3) {   # Windows: a chain's output CSV is sometimes lost; the seed is fixed
    fit <- tryCatch({
      f <- mod$sample(data = dl, chains = 4, parallel_chains = 4, iter_warmup = 500, iter_sampling = 500,
                      adapt_delta = 0.9, init = init, refresh = 0, show_messages = FALSE, seed = 1)
      if (length(f$return_codes()) == 0 || any(f$return_codes() != 0)) stop("a chain did not finish")
      draws <- f$draws("y_new", format = "matrix")
      list(f = f, draws = draws)
    }, error = function(e) e)
    if (!inherits(fit, "error") || !grepl("does not exist|did not finish", conditionMessage(fit))) break
  }
  if (nrow(tr) < 50) fit <- simpleError("fewer than 50 training rows")
  secs <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  if (inherits(fit, "error")) {
    res$diag <- rbind(res$diag, data.table(origin = t, n_train = nrow(tr), seconds = secs, error = conditionMessage(fit)), fill = TRUE)
  } else {
    qs <- t(apply(fit$draws, 2, quantile, probs = Q, names = FALSE))
    colnames(qs) <- sprintf("q%03d", round(1000 * Q))
    res$fc <- rbind(res$fc, cbind(te[, .(state, origin, h = hh, target_week, adm_h, adm0)], as.data.table(qs)))
    pars <- c("a0", "sa", "b1", "b2", "phi", if (use_ww) c("c1[1]", "c2[1]"))
    sm <- fit$f$summary(pars, "mean", "rhat")
    dg <- fit$f$diagnostic_summary(quiet = TRUE)
    res$diag <- rbind(res$diag, data.table(
      origin = t, n_train = nrow(tr), n_test = nrow(te), seconds = secs, divergences = sum(dg$num_divergent),
      max_rhat = max(sm$rhat, na.rm = TRUE), error = NA_character_), fill = TRUE)
  }
  unlink(list.files(tempdir(), "\\.csv$", full.names = TRUE))
  save_res(res)
  cat(sprintf("vintage %s h%d %s: %d training rows, %.0f s\n", model, hh, format(t), nrow(tr), secs))
}
cat("done\n")
