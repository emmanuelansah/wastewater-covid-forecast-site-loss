# Step 16 (M5): forecasts and scores under site loss. For one site-loss scenario (script 15 output),
# reuses the stage 2 posterior draws of the real-time wastewater model (WR, normal reporting) fitted on the
# full network, swaps in the wastewater inputs computed after the sites were removed ("sites lost now",
# M5-D1), and scores the forecasts. Scheme D (all of a state's sites lost) is the F0 scenario with every
# input set to "no wastewater information".
# Usage (from analysis/):  Rscript scripts/16_siteloss_forecast.R B_f0.5_r3   (or D)
# Writes stage2/siteloss/scores/<scenario>.rds: one row per state, forecast date and horizon with
# WIS (log and counts) of the scenario forecast and of the admissions-only model A on the same row.

args <- commandArgs(trailingOnly = TRUE)
scen <- args[1]
suppressPackageStartupMessages(library(data.table))
Q <- c(0.01, 0.025, seq(0.05, 0.95, 0.05), 0.975, 0.99)
qcols <- sprintf("q%03d", round(1000 * Q))
GAP <- as.IDate(c("2024-05-11", "2024-11-02"))

feat <- readRDS(sprintf("stage2/siteloss/features/%s.rds", if (scen == "D") "F0_f0_r1" else scen))
feat[, stale := is.na(lev) | age_days > 21 | lev_sd > 1.5 | is.na(chg)]
if (scen == "D") feat[, stale := TRUE]
feat[stale == TRUE, `:=`(lev = 0, lev_sd = 1e-3, chg = 0)]   # S2-D4

nh <- readRDS("data/interim/nhsn_weekly.rds")[, .(state = jurisdiction, week = weekendingdate, adm = totalconfc19newadm)]
nh <- nh[!is.na(adm)][order(state, week)][, `:=`(y = log1p(adm), in_gap = week %between% GAP)]
wis_of <- function(y, q) rowMeans(2 * sweep(-q, 1, y, "+") * (outer(rep(1, length(y)), Q) - (outer(y, rep(1, length(Q))) < q)))

out <- rbindlist(lapply(1:3, function(hh) {
  A <- readRDS(sprintf("stage2/fc/A_b0_h%d.rds", hh))$fc
  rows <- nh[, .(origin = week, y0 = y, d1 = y - shift(y), d2 = shift(y) - shift(y, 2L),
                 bad_in = in_gap | shift(in_gap) | shift(in_gap, 2L), adm_h = shift(adm, -hh),
                 gap_h = shift(in_gap, -hh)), by = state]
  rows <- merge(rows, feat[, .(state, origin, lev, lev_sd, chg, stale)], by = c("state", "origin"))
  rows <- rows[!is.na(adm_h) & !is.na(d2) & !bad_in & !gap_h]
  rbindlist(lapply(split(rows, by = "origin"), function(te) {
    f <- sprintf("stage2/draws/WR_b0_h%d/%s.rds", hh, format(te$origin[1]))
    if (!file.exists(f)) return(NULL)
    dr <- readRDS(f); s <- match(te$state, dr$state); nd <- length(dr$phi)
    set.seed(as.integer(te$origin[1]) * 10L + hh)   # same random numbers in every scenario (paired comparison)
    lt <- matrix(rnorm(nd * nrow(te), rep(te$lev, each = nd), rep(te$lev_sd, each = nd)), nd)
    eta <- outer(rep(1, nd), te$y0) + dr$alpha[, s, drop = FALSE] + outer(dr$b1, te$d1) + outer(dr$b2, te$d2) +
      dr$slope_lev[, s, drop = FALSE] * lt + dr$slope_chg[, s, drop = FALSE] * outer(rep(1, nd), te$chg)
    ysim <- matrix(rnbinom(length(eta), mu = exp(pmin(eta, 15)), size = rep(dr$phi, ncol(eta))), nd)
    qs <- t(apply(ysim, 2, quantile, probs = Q, names = FALSE))
    a <- A[te[, .(state, origin)], on = .(state, origin)]
    qa <- as.matrix(a[, ..qcols])
    data.table(state = te$state, origin = te$origin, h = hh, stale = te$stale, adm_h = te$adm_h,
               wis_log = wis_of(log1p(te$adm_h), log1p(qs)), wis_cnt = wis_of(te$adm_h, qs),
               wis_log_A = wis_of(log1p(te$adm_h), log1p(qa)), wis_cnt_A = wis_of(te$adm_h, qa),
               in80 = te$adm_h >= qs[, 4] & te$adm_h <= qs[, 20])   # 10 and 90 percent quantiles
  }))
}))
out <- out[!is.na(wis_log_A)]   # rows that are not in the main scored set
dir.create("stage2/siteloss/scores", showWarnings = FALSE, recursive = TRUE)
saveRDS(out[, scenario := scen], sprintf("stage2/siteloss/scores/%s.rds", scen))
cat(sprintf("%s: %d scored forecasts, relative WIS %.3f (h1) %.3f (h2) %.3f (h3)\n", scen, nrow(out),
            out[h == 1, sum(wis_log) / sum(wis_log_A)], out[h == 2, sum(wis_log) / sum(wis_log_A)], out[h == 3, sum(wis_log) / sum(wis_log_A)]))
