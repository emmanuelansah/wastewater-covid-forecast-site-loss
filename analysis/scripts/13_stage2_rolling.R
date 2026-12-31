# Step 13 (M3): rolling stage 2 forecasts. For one model, blackout setting and horizon, refits the
# stage 2 Stan model at every scored forecast date on data known by then, and keeps 23 forecast quantiles
# of admissions per state.
# Usage (from analysis/):  Rscript scripts/13_stage2_rolling.R WR 0 1
#   model:    A  = admissions only (the fair control)
#             WR = admissions + wastewater as published by the forecast day (real time)
#             WO = admissions + every wastewater sample the moment it is taken (oracle, D19)
#   blackout: 0, or 4 = the latest 4 weeks of admissions are missing (RQ1b)
#   horizon:  1, 2 or 3 weeks ahead
#   optional 4th argument: forecast dates separated by ";" (test run, written to stage2/test/)
#   variant: append ":v2" to the model (e.g. WR:v2) for the calibration rerun (S2-D14): state-level dispersion
#            (stan/stage2_v2.stan), output in stage2/fc_v2/, no draws saved. Without a suffix, v1 as before.
# Rows, gap handling and training rule are those of the feasibility checks (script 06), so the
# results can be compared directly. Writes stage2/fc/<model>_b<blackout>_h<h>.rds after every date.

args <- commandArgs(trailingOnly = TRUE)
model <- sub(":.*", "", args[1]); variant <- if (grepl(":", args[1])) sub(".*:", "", args[1]) else "v1"
b <- as.integer(args[2]); hh <- as.integer(args[3])
script_dir <- dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE))))
source(file.path(script_dir, "lib_stage1.R"))   # WIN, week_end, data.table
suppressPackageStartupMessages(library(cmdstanr))

Q <- c(0.01, 0.025, seq(0.05, 0.95, 0.05), 0.975, 0.99)
GAP <- as.IDate(c("2024-05-11", "2024-11-02"))
FIRST_TRAIN <- as.IDate("2022-12-03")   # first stage 1 forecast date (S2-D1)
FIRST_SCORED <- as.IDate("2023-10-07")

# ------------------------------------------------------------------ rows, as in script 06
panel <- sort(unique(fread("stage1/rolling_design.csv")$state))
nh <- readRDS("data/interim/nhsn_weekly.rds")[, .(state = jurisdiction, week = weekendingdate, adm = totalconfc19newadm)]
nh <- nh[state %in% panel & !is.na(adm)][order(state, week)]
nh[, `:=`(y = log1p(adm), in_gap = week %between% GAP)]
base <- nh[, .(origin = week, adm0 = shift(adm, b), y0 = shift(y, b), d1 = shift(y, b) - shift(y, b + 1L),
               d2 = shift(y, b + 1L) - shift(y, b + 2L),
               bad_in = shift(in_gap, b) | shift(in_gap, b + 1L) | shift(in_gap, b + 2L)), by = state]
tgt <- nh[, .(origin = week, adm_h = shift(adm, -hh), gap_h = shift(in_gap, -hh), target_week = shift(week, -hh)), by = state]
rows <- merge(base, tgt, by = c("state", "origin"))
rows <- rows[!is.na(adm_h) & !is.na(d2) & !bad_in & !gap_h & target_week <= WIN[2] & origin >= FIRST_TRAIN]

feat_mode <- if (model == "WO") "oracle" else "realtime"   # A uses the real-time rows, so A and WR share rows
feat <- fread("stage2/features.csv")[mode == feat_mode, .(state, origin = as.IDate(origin), lev, lev_sd, chg, stale)]
rows <- merge(rows, feat, by = c("state", "origin"))
rows[stale == TRUE, `:=`(lev = 0, lev_sd = 1e-3, chg = 0)]   # no usable wastewater: "no signal" (S2-D4)
rows[, `:=`(s = match(state, panel), adm_h = as.integer(round(adm_h)), lev_sd = pmax(lev_sd, 1e-3))]

# ------------------------------------------------------------------ resumable output (crash-safe, as script 10)
test_dates <- if (length(args) >= 4) as.IDate(strsplit(args[4], ";")[[1]]) else NULL   # optional: a few dates, for testing
out_file <- sprintf("stage2/%s%s/%s_b%d_h%d.rds", if (is.null(test_dates)) "fc" else "test", if (variant == "v1") "" else paste0("_", variant), model, b, hh)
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

origins <- if (is.null(test_dates)) sort(unique(rows[origin >= FIRST_SCORED, origin])) else test_dates
if (nrow(res$diag) && "error" %in% names(res$diag)) res$diag <- res$diag[is.na(error)]   # retry dates that failed before
todo <- setdiff(origins, res$diag$origin)
cat(sprintf("%s blackout %d h %d: %d forecast dates to fit (%d done)\n", model, b, hh, length(todo), length(origins) - length(todo)))
mod <- cmdstan_model(file.path(script_dir, "stan", if (variant == "v1") "stage2.stan" else paste0("stage2_", variant, ".stan")))
use_ww <- as.integer(model != "A")

for (t in sort(todo)) {
  t <- as.IDate(t)
  tr <- rows[target_week <= t - 7L * b]       # targets already observed on the forecast date (b in weeks, S2-D16)
  te <- rows[origin == t]
  dl <- list(N = nrow(tr), S = length(panel), s = tr$s, y = tr$adm_h, off = tr$y0, d1 = tr$d1, d2 = tr$d2,
             use_ww = use_ww, lev = tr$lev, lev_sd = tr$lev_sd, chg = tr$chg,
             M = nrow(te), s_new = te$s, off_new = te$y0, d1_new = te$d1, d2_new = te$d2,
             lev_new = te$lev, lev_sd_new = te$lev_sd, chg_new = te$chg)
  init <- function() {
    x <- list(a0 = 0, sa = 0.1, za = rep(0, length(panel)), b1 = 0, b2 = 0,
              c1 = rep(0, use_ww), c2 = rep(0, use_ww), s1 = rep(0.1, use_ww), s2 = rep(0.1, use_ww),
              z1 = rep(0, use_ww * length(panel)), z2 = rep(0, use_ww * length(panel)),
              lev_z = rep(0, use_ww * nrow(tr)), inv_sqrt_phi = 0.3)
    if (variant == "v1") x else c(x[names(x) != "inv_sqrt_phi"], list(mu_isp = log(0.3), tau_isp = 0.1, z_isp = rep(0, length(panel))))
  }
  t0 <- Sys.time()
  fit <- tryCatch({
    f <- mod$sample(data = dl, chains = 4, parallel_chains = 4, iter_warmup = 500, iter_sampling = 500,
                    adapt_delta = 0.9, init = init, refresh = 0, show_messages = FALSE, seed = 1)
    if (length(f$return_codes()) == 0 || any(f$return_codes() != 0)) stop("a chain did not finish")
    f
  }, error = function(e) e)
  if (nrow(tr) < 50) fit <- simpleError("fewer than 50 training rows")
  secs <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  if (inherits(fit, "error")) {
    res$diag <- rbind(res$diag, data.table(origin = t, n_train = nrow(tr), seconds = secs, error = conditionMessage(fit)), fill = TRUE)
  } else {
    draws <- fit$draws("y_new", format = "matrix")
    qs <- t(apply(draws, 2, quantile, probs = Q, names = FALSE))
    colnames(qs) <- sprintf("q%03d", round(1000 * Q))
    res$fc <- rbind(res$fc, cbind(te[, .(state, origin, h = hh, target_week, adm_h, adm0)], as.data.table(qs)))
    if (use_ww && variant == "v1") {   # keep 400 posterior draws per state for the site-loss runs (M5)
      keep <- seq(5, 2000, by = 5); S <- length(panel)
      g <- function(v) { m <- fit$draws(v, format = "matrix"); matrix(as.numeric(m), nrow = nrow(m))[keep, , drop = FALSE] }
      za <- g("za"); z1 <- g("z1"); z2 <- g("z2")
      dr <- list(state = panel, phi = g("phi")[, 1], b1 = g("b1")[, 1], b2 = g("b2")[, 1],
                 alpha = g("a0")[, 1] + g("sa")[, 1] * za, slope_lev = g("c1[1]")[, 1] + g("s1[1]")[, 1] * z1,
                 slope_chg = g("c2[1]")[, 1] + g("s2[1]")[, 1] * z2)
      ddir <- sprintf("stage2/%s/%s_b%d_h%d", if (is.null(test_dates)) "draws" else "test/draws", model, b, hh); dir.create(ddir, showWarnings = FALSE, recursive = TRUE)
      saveRDS(dr, file.path(ddir, paste0(format(t), ".rds")))
    }
    pars <- c("a0", "sa", "b1", "b2", if (variant == "v1") "phi" else c("mu_isp", "tau_isp"), if (use_ww) c("c1[1]", "c2[1]", "s1[1]", "s2[1]"))
    sm <- fit$summary(pars, "mean", "rhat")
    dg <- fit$diagnostic_summary(quiet = TRUE)
    res$diag <- rbind(res$diag, data.table(
      origin = t, n_train = nrow(tr), n_test = nrow(te), seconds = secs, divergences = sum(dg$num_divergent),
      max_rhat = max(sm$rhat, na.rm = TRUE), b1 = sm$mean[sm$variable == "b1"], phi = if (variant == "v1") sm$mean[sm$variable == "phi"] else exp(-2 * sm$mean[sm$variable == "mu_isp"]),
      c_lev = if (use_ww) sm$mean[sm$variable == "c1[1]"] else NA_real_,
      c_chg = if (use_ww) sm$mean[sm$variable == "c2[1]"] else NA_real_, error = NA_character_), fill = TRUE)
  }
  save_res(res)
  if (!inherits(fit, "error")) unlink(fit$output_files())   # keep the temp folder small
  cat(sprintf("%s b%d h%d %s: %d training rows, %.0f s\n", model, b, hh, format(t), nrow(tr), secs))
}
cat("done\n")
