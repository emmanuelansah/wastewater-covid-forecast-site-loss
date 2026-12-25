# Step 15 (M5): stage 1 under site loss. For one removal scheme, fraction and replicate, refits stage 1
# for every site-loss state at every second scored forecast date, with a share of the sites active at that
# date removed, and keeps the stage 2 wastewater inputs (as in script 12).
# Usage (from analysis/):  Rscript scripts/15_siteloss_stage1.R B 0.5 3
#   scheme: F0 = no sites removed (the reference, computed the same light way)
#           B  = random order (a fixed random order per state and replicate)
#           C1 = smallest population served first
#           C2 = lowest share of samples above the detection limit first (in the fit window)
#           E  = reverse of a greedy forward selection (Kaur et al. 2026 idea, inside our framework):
#                sites are added one by one to best match log admissions over the fit window
#                (crude site signals), and the last-added sites are removed first
#   fraction: share of active sites removed (at least one site is always kept)
#   rep: replicate number (only matters for B; the others are deterministic)
# Light stage 1 (M5-D2): 52-week window, 4 chains x 300 + 300 draws, adapt_delta 0.95, real time only.
# Writes stage2/siteloss/features/<scheme>_f<fraction>_r<rep>.rds after every state and date (resumable).

args <- commandArgs(trailingOnly = TRUE)
scheme <- args[1]; frac <- as.numeric(args[2]); rep_id <- as.integer(args[3])
script_dir <- dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE))))
source(file.path(script_dir, "lib_stage1.R"))
suppressPackageStartupMessages(library(cmdstanr))

PUBLISH_LAG <- 4L
WINDOW <- 52L
panel <- fread("eda/tables/jurisdiction_coverage_panel.csv")[continuous_strict == TRUE & ge3_sites_95pct_weeks == TRUE, state]
design <- fread("stage1/rolling_design.csv")[scored == TRUE]
scored <- sort(unique(as.IDate(design$origin)))
origins <- scored[seq(1, length(scored), by = 2)]            # every second scored date (M5-D3)
states <- sort(intersect(panel, unique(design$state)))

out_file <- sprintf("stage2/siteloss/features/%s_f%s_r%d.rds", scheme, format(frac), rep_id)
dir.create(dirname(out_file), showWarnings = FALSE, recursive = TRUE)
load_res <- function(f) tryCatch(readRDS(f), error = function(e) NULL)
res <- if (file.exists(out_file)) load_res(out_file) else NULL
if (is.null(res) && file.exists(paste0(out_file, ".bak"))) res <- load_res(paste0(out_file, ".bak"))
if (is.null(res)) res <- data.table()
# technical failures (for example when Stan's temporary files fill /tmp) are refitted; "fewer than 5 samples" stays
if (nrow(res)) res <- res[is.na(error) | grepl("^fewer than", error)]
save_res <- function(res) {
  tmp <- paste0(out_file, ".tmp"); saveRDS(res, tmp)
  if (file.exists(out_file)) file.copy(out_file, paste0(out_file, ".bak"), overwrite = TRUE)
  file.rename(tmp, out_file)
}

ww <- readRDS("data/interim/ww_stage1_input.rds")[, st := toupper(state_territory)]
ww_by_state <- split(ww, by = "st")
nh <- readRDS("data/interim/nhsn_weekly.rds")[, .(state = jurisdiction, week = weekendingdate, ladm = log1p(totalconfc19newadm))]
mod <- cmdstan_model(file.path(script_dir, "stan", "stage1.stan"))

# order in which the active sites are removed (first = removed first)
removal_order <- function(p, st, t) {
  d <- p$d; sites <- sort(unique(d$site))
  if (scheme %in% c("F0", "B")) {
    set.seed(rep_id * 1000L + match(st, states)); perm <- sample(sort(unique(ww_by_state[[st]]$site)))
    return(perm[perm %in% sites])
  }
  if (scheme == "C1") { s <- d[, .(pop = median(population_served, na.rm = TRUE)), by = site]; return(s[order(pop, site), site]) }
  if (scheme == "C2") { s <- d[, .(det = mean(!cens)), by = site]; return(s[order(det, site), site]) }
  if (scheme == "E") {
    # crude weekly site signals (non-detects at half the detection limit, z-scored per site and method)
    x <- copy(d)[, v := fifelse(cens, y - log(2), y)][, z := (v - mean(v)) / sd(v), by = key_id][is.finite(z)]
    w <- dcast(x[, .(z = mean(z)), by = .(site, week)], week ~ site, value.var = "z")
    adm <- nh[state == st][match(p$weeks[w$week], week), ladm]
    m <- as.matrix(w[, -1]); keep <- colSums(!is.na(m)) >= 8 & !is.na(colnames(m))
    cand <- colnames(m)[keep]; chosen <- character(0)
    sm <- rep(0, nrow(m)); cnt <- rep(0, nrow(m))
    while (length(cand)) {
      sc <- vapply(cand, function(cn) {
        v <- m[, cn]; s2 <- sm + ifelse(is.na(v), 0, v); c2 <- cnt + !is.na(v)
        sig <- ifelse(c2 > 0, s2 / c2, NA); ok <- !is.na(sig) & !is.na(adm)
        if (sum(ok) < 8) -Inf else suppressWarnings(cor(sig[ok], adm[ok]))
      }, numeric(1))
      sc[is.na(sc)] <- -Inf
      best <- cand[which.max(sc)]; v <- m[, best]
      sm <- sm + ifelse(is.na(v), 0, v); cnt <- cnt + !is.na(v)
      chosen <- c(chosen, best); cand <- setdiff(cand, best)
    }
    rest <- setdiff(sites, chosen)                 # too little data to rank: removed first
    return(c(sort(rest), rev(chosen)))
  }
  stop("unknown scheme")
}

done <- if (nrow(res)) unique(res[, .(state, origin)]) else data.table(state = character(), origin = as.IDate(character()))
for (st in states) for (t in origins) {
  t <- as.IDate(t)
  if (nrow(done[state == st & origin == t])) next
  from <- max(WIN[1], t - 7L * WINDOW + 1L)
  pf <- prepare_state(ww_by_state[[st]], st, from = from, to = t, available_by = t + PUBLISH_LAG)
  n_active <- uniqueN(pf$d$site)
  n_rm <- if (scheme == "F0" || n_active < 2) 0L else min(n_active - 1L, as.integer(round(frac * n_active)))
  rm_sites <- if (n_rm > 0) head(removal_order(pf, st, t), n_rm) else character(0)
  p <- if (n_rm > 0) prepare_state(ww_by_state[[st]][!site %in% rm_sites], st, from = from, to = t, available_by = t + PUBLISH_LAG) else pf
  t0 <- Sys.time()
  # up to 3 attempts: on one Windows computer about 5 percent of fits lost a chain's output CSV;
  # the seed is fixed, so a retry gives the fit a clean first attempt would have
  for (attempt in 1:3) {
    f <- tryCatch(if (nrow(p$d) < 5) stop("fewer than 5 samples") else
                    fit_stan(p, mod, warmup = 300, sampling = 300, adapt_delta = 0.95), error = function(e) e)
    unlink(list.files(tempdir(), "\\.csv$", full.names = TRUE))   # Stan output files, already read
    if (!inherits(f, "error") || grepl("^fewer than", conditionMessage(f))) break
  }
  secs <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  row <- data.table(state = st, origin = t, n_active = n_active, n_removed = n_rm, samples = nrow(p$d), seconds = secs)
  if (inherits(f, "error")) {
    row[, `:=`(lev = NA_real_, lev_sd = NA_real_, chg = NA_real_, age_days = NA_integer_, rhat = NA_real_,
               divergences = NA_real_, error = conditionMessage(f))]
  } else {
    mu <- f$mu; i <- which(mu$week == t)
    last <- p$weeks[max(p$d$week)]
    row[, `:=`(lev = mu$mean[i] - mean(mu$mean), lev_sd = mu$sd[i], chg = mu$mean[i] - mu$mean[i - 2],
               age_days = as.integer(t - last), rhat = f$diagnostics$max_rhat_mu,
               divergences = f$diagnostics$divergences, error = NA_character_)]
  }
  res <- rbind(res, row, fill = TRUE)
  save_res(res)
}
cat(sprintf("%s f=%s rep %d: done, %d rows, %d errors\n", scheme, format(frac), rep_id, nrow(res), sum(!is.na(res$error))))
