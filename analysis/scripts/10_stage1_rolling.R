# Step 10 (M2): rolling stage 1. For one state, refits the stage 1 Stan model at each forecast date
# using only what was known then, and keeps the weekly virus levels from every fit.
# Usage (from analysis/):  Rscript scripts/10_stage1_rolling.R CA realtime all
#   mode:    realtime (only samples published by the forecast day, D16) or oracle (every sample
#            collected by the end of the last admissions week, D19)
#   origins: all | every4 | flagged | dates separated by ";" (for timing tests)
#            flagged = refit only the dates whose first fit had R-hat above 1.05 or divergences (not stale);
#            these go to stage1/rolling_refit/ and the first fits are left untouched
#   optional 4th, 5th, 6th arguments: warm-up and sampling draws per chain, adapt_delta
#            (default 500, 500, 0.95)
# Writes stage1/rolling/<mode>/<state>.rds, saved after every forecast date so a restarted job resumes.
# Saves are crash-safe: written to a temporary file and then renamed, with the previous copy kept as .bak.

args <- commandArgs(trailingOnly = TRUE)
st <- args[1]; mode <- args[2]; which_origins <- args[3]
warmup <- if (length(args) >= 4) as.integer(args[4]) else 500L
sampling <- if (length(args) >= 5) as.integer(args[5]) else 500L
adapt <- if (length(args) >= 6) as.numeric(args[6]) else 0.95
script_dir <- dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE))))
source(file.path(script_dir, "lib_stage1.R"))
suppressPackageStartupMessages(library(cmdstanr))

PUBLISH_LAG <- 4L       # forecasts are made on the Wednesday after the last admissions week
WINDOW <- 104L          # weeks of history in each fit: the latest weeks barely depend on older data

design <- fread("stage1/rolling_design.csv")[state == st]
origins <- as.IDate(design$origin)
if (which_origins == "every4") origins <- origins[seq(1, length(origins), by = 4)]
if (which_origins == "flagged") {
  first <- readRDS(sprintf("stage1/rolling/%s/%s.rds", mode, st))$diag
  # stale fits (newest sample over 21 days old) are skipped: stage 2 ignores them anyway (S2-D4)
  origins <- as.IDate(first[(max_rhat_mu > 1.05 | divergences > 0) & as.integer(origin - last_sample) <= 21, origin])
}
if (!which_origins %in% c("all", "every4", "flagged")) origins <- as.IDate(strsplit(which_origins, ";")[[1]])

out_file <- sprintf("stage1/%s/%s/%s.rds", if (which_origins == "flagged") "rolling_refit" else "rolling", mode, st)
dir.create(dirname(out_file), showWarnings = FALSE, recursive = TRUE)
load_res <- function(f) tryCatch(readRDS(f), error = function(e) NULL)
res <- if (file.exists(out_file)) load_res(out_file) else NULL
if (is.null(res) && file.exists(paste0(out_file, ".bak"))) res <- load_res(paste0(out_file, ".bak"))   # damaged by a power cut
if (is.null(res)) res <- list(mu = data.table(), diag = data.table())
save_res <- function(res) {
  tmp <- paste0(out_file, ".tmp")
  saveRDS(res, tmp)
  if (file.exists(out_file)) file.copy(out_file, paste0(out_file, ".bak"), overwrite = TRUE)
  file.rename(tmp, out_file)
}
todo <- setdiff(origins, res$diag$origin)
cat(sprintf("%s %s: %d forecast dates to fit (%d already done)\n", st, mode, length(todo), length(origins) - length(todo)))

ww <- readRDS("data/interim/ww_stage1_input.rds")
mod <- cmdstan_model(file.path(script_dir, "stan", "stage1.stan"))

for (t in sort(todo)) {
  t <- as.IDate(t)
  from <- max(WIN[1], t - 7L * WINDOW + 1L)
  p <- prepare_state(ww, st, from = from, to = t,
                     available_by = if (mode == "realtime") t + PUBLISH_LAG else NULL)
  t0 <- Sys.time()
  f <- tryCatch(fit_stan(p, mod, warmup = warmup, sampling = sampling, adapt_delta = adapt), error = function(e) e)
  secs <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  if (inherits(f, "error")) {
    res$diag <- rbind(res$diag, data.table(origin = t, samples = nrow(p$d), series = uniqueN(p$d$key_id),
                                           last_sample = as.IDate(NA), seconds = secs, error = conditionMessage(f)), fill = TRUE)
  } else {
    last <- p$weeks[max(p$d$week)]
    res$mu <- rbind(res$mu, f$mu[, origin := t])
    res$diag <- rbind(res$diag, data.table(
      origin = t, samples = nrow(p$d), series = uniqueN(p$d$key_id), last_sample = last, seconds = secs,
      divergences = f$diagnostics$divergences, max_treedepth = f$diagnostics$max_treedepth,
      max_rhat_mu = f$diagnostics$max_rhat_mu, min_ess_mu = f$diagnostics$min_ess_mu,
      a1 = f$hyper[variable == "a1", mean], s_rw = f$hyper[variable == "s_rw", mean],
      min_ess_hyper = min(f$hyper$ess_bulk), error = NA_character_), fill = TRUE)
  }
  save_res(res)
  cat(sprintf("%s %s %s: %d samples, %.0f s\n", st, mode, format(t), nrow(p$d), secs))
}
cat("done\n")
