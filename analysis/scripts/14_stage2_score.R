# Step 14 (M3 to M4): score the stage 2 forecasts and answer RQ1, RQ1a (delay cost) and RQ1b (blackout).
# Light; runs in about a minute. Run from analysis/:  Rscript scripts/14_stage2_score.R
# Reads stage2/fc/*.rds. Scoring follows the feasibility checks (script 06):
# WIS on log(1 + admissions) over 23 quantiles (main) and on counts (secondary), relative WIS against
# the admissions-only model A on the same rows, 90 percent bootstrap intervals over forecast dates.
# Writes stage2/tables/*.csv, figures 24 to 28 in stage2/figures/ and captions in stage2/FIGURES.md.

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
})
source(file.path(dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)))), "lib_boot.R"))   # block bootstrap (S2-D12)
set.seed(20261031)
dir.create("stage2/tables", showWarnings = FALSE, recursive = TRUE)
dir.create("stage2/figures", showWarnings = FALSE, recursive = TRUE)
BLUE <- "#2a78d6"; ORANGE <- "#eb6834"; AQUA <- "#1baf7a"; YELLOW <- "#eda100"; INK <- "#0b0b0b"; INK2 <- "#52514e"; GRID <- "#e4e3df"
theme_set(theme_minimal(base_size = 9.5) +
            theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = GRID, linewidth = 0.3),
                  axis.text = element_text(colour = INK2), axis.title = element_text(colour = INK2),
                  plot.title = element_text(face = "bold", size = 11, colour = INK), plot.title.position = "plot",
                  legend.position = "top", legend.justification = "left", strip.text = element_text(face = "bold", hjust = 0)))
wrap <- function(x, w) paste(strwrap(x, width = w), collapse = "\n")
captions <- list()
source("scripts/lib_paperfig.R")
save_fig <- function(p, name, caption, w = 9, h = 5) {
  captions[[name]] <<- caption
  p <- p + plot_annotation(caption = wrap(caption, round(w * 17)),
                           theme = theme(plot.caption = element_text(hjust = 0, size = 8.5, colour = INK2, lineheight = 1.2)))
  ggsave(file.path("stage2/figures", name), p, width = w, height = h, dpi = 130, bg = "white")
  paper_save(name, p, w, h)
  cat("wrote", name, "\n")
}
pct <- function(x) round(100 * x, 1)

Q <- c(0.01, 0.025, seq(0.05, 0.95, 0.05), 0.975, 0.99)
qcols <- sprintf("q%03d", round(1000 * Q))
GAP <- as.IDate(c("2024-05-11", "2024-11-02"))

# ------------------------------------------------------------------ forecasts
files <- list.files("stage2/fc", pattern = "\\.rds$", full.names = TRUE)
fc <- rbindlist(lapply(files, function(f) {
  m <- regmatches(basename(f), regexec("^([A-Z]+)_b([0-9])_h([0-9])\\.rds$", basename(f)))[[1]]
  readRDS(f)$fc[, `:=`(model = m[2], blackout = as.integer(m[3]))]
}))
diag <- rbindlist(lapply(files, function(f) readRDS(f)$diag[, file := basename(f)]), fill = TRUE)

# flat baseline (as the CDC hub baseline): latest admissions plus the spread of past changes over the same
# horizon, from rows whose targets were already known on the forecast date
nh <- readRDS("data/interim/nhsn_weekly.rds")[, .(state = jurisdiction, week = weekendingdate, adm = totalconfc19newadm)]
nh <- nh[!is.na(adm)][order(state, week)][, y := log1p(adm)]
base_rows <- unique(fc[model == "A", .(state, origin, h, blackout, target_week, adm_h, adm0)])
past <- function(k) { x <- nh[, .(week, chg = shift(y, -k) - y, tw = shift(week, -k)), by = state]; x[!is.na(chg) & !(week %between% GAP) & !(tw %between% GAP)] }
pb <- rbindlist(lapply(split(base_rows, by = c("h", "blackout")), function(r) {
  k <- r$h[1] + r$blackout[1]; ch <- past(k)
  r[, as.list(log1p(adm0) + quantile(c(ch[tw <= origin - 7L * blackout[1], chg], -ch[tw <= origin - 7L * blackout[1], chg]), Q, names = FALSE)),
    by = .(state, origin, h, blackout, target_week, adm_h, adm0)]
}))
setnames(pb, paste0("V", seq_along(Q)), qcols)
pb[, (qcols) := lapply(.SD, function(v) pmax(expm1(v), 0)), .SDcols = qcols][, model := "P"]
fc <- rbind(fc, pb, use.names = TRUE)

# ------------------------------------------------------------------ scores
qm <- as.matrix(fc[, ..qcols])
wis_of <- function(y, q) rowMeans(2 * sweep(-q, 1, y, "+") * (outer(rep(1, length(y)), Q) - (outer(y, rep(1, length(Q))) < q)))
fc[, `:=`(wis_log = wis_of(log1p(adm_h), log1p(qm)), wis_cnt = wis_of(adm_h, qm),
          in50 = adm_h >= q250 & adm_h <= q750, in80 = adm_h >= q100 & adm_h <= q900, in95 = adm_h >= q025 & adm_h <= q975)]

# epidemic phase of the target week (as script 06), coverage and agreement strata (D18, D12)
nh[, g := y - shift(y), by = state]
nh[, phase := fifelse(g > log(1.1) & shift(g) > log(1.1), "rising",
                      fifelse(g < -log(1.1) & shift(g) < -log(1.1), "falling", "flat")), by = state]
fc <- merge(fc, nh[, .(state, target_week = week, phase)], by = c("state", "target_week"), all.x = TRUE)
cov <- fread("eda/tables/population_coverage_by_state.csv")[, .(state, coverage = typical)]
agr <- fread("eda/tables/within_state_agreement.csv")[, .(state, agreement = r)]
fc <- merge(merge(fc, cov, by = "state", all.x = TRUE), agr, by = "state", all.x = TRUE)
fc[, cov_group := cut(coverage, c(-Inf, 0.25, 0.5, Inf), labels = c("under 25%", "25 to 50%", "over 50%"))]
fc[, agr_group := cut(agreement, quantile(agreement, c(0, 1/3, 2/3, 1), na.rm = TRUE), include.lowest = TRUE,
                      labels = c("low agreement", "middle", "high agreement"))]
saveRDS(fc, "stage2/scored_forecasts.rds")

# S2-D13: fallback versions WRf and WOf, the hospital-only forecast wherever the wastewater input is stale
feat_st <- fread("stage2/features.csv")[, .(mode, state, origin = as.IDate(origin), stale)]
fb <- rbindlist(lapply(c("WR", "WO"), function(m) {
  x <- merge(fc[model == m], feat_st[mode == fifelse(m == "WO", "oracle", "realtime"), .(state, origin, stale)], by = c("state", "origin"))
  a <- fc[model == "A"][x[stale == TRUE, .(state, origin, h, blackout)], on = .(state, origin, h, blackout), nomatch = NULL]
  rbind(x[stale == FALSE][, stale := NULL], a, use.names = TRUE)[, model := paste0(m, "f")]
}))
fc <- rbind(fc, fb, use.names = TRUE)

# relative WIS of model m against A on the same rows, bootstrap over forecast dates
rel <- function(m, b, by = NULL, col = "wis_log", B = 1000) {
  keys <- unique(c("state", "origin", "h", by))
  x <- merge(fc[model == m & blackout == b, c(keys, col), with = FALSE],
             fc[model == "A" & blackout == b, c(keys, col), with = FALSE], by = keys, suffixes = c("_m", "_a"))
  setnames(x, paste0(col, c("_m", "_a")), c("m", "a"))
  x[, {
    o <- unique(origin); idx <- split(seq_len(.N), origin)
    boot <- replicate(B, { i <- unlist(idx[as.character(resample_dates(o))]); sum(m[i]) / sum(a[i]) })
    .(rel = sum(m) / sum(a), lo = quantile(boot, 0.05), hi = quantile(boot, 0.95), n = .N, dates = length(o))
  }, by = c("h", by)][, `:=`(model = m, blackout = b)]
}

main <- rbind(rel("WR", 0), rel("WO", 0), rel("P", 0), rel("WR", 4), rel("P", 4))
main_cnt <- rbind(rel("WR", 0, col = "wis_cnt"), rel("WO", 0, col = "wis_cnt"), rel("WR", 4, col = "wis_cnt"))
fwrite(main, "stage2/tables/relative_wis_main.csv"); fwrite(main_cnt, "stage2/tables/relative_wis_main_counts.csv")
print(main); print(main_cnt)
main_fb <- rbind(rel("WRf", 0), rel("WOf", 0), rel("WRf", 4))
fwrite(main_fb, "stage2/tables/relative_wis_main_fallback.csv"); print(main_fb)

# RQ1a: share of the oracle gain lost to the reporting delay, bootstrapped jointly
delay_cost <- {
  keys <- c("state", "origin", "h")
  x <- Reduce(function(a, b) merge(a, b, by = keys), lapply(c("A", "WR", "WO"), function(m)
    setnames(fc[model == m & blackout == 0, c(keys, "wis_log"), with = FALSE], "wis_log", m)))
  x[, {
    f <- function(i) { ga <- 1 - sum(WO[i]) / sum(A[i]); gr <- 1 - sum(WR[i]) / sum(A[i]); c(ga, gr, 1 - gr / ga) }
    est <- f(seq_len(.N)); o <- unique(origin); idx <- split(seq_len(.N), origin)
    boot <- replicate(1000, f(unlist(idx[as.character(resample_dates(o))])))
    .(gain_oracle = est[1], gain_realtime = est[2], share_lost = est[3],
      share_lost_lo = quantile(boot[3, ], 0.05), share_lost_hi = quantile(boot[3, ], 0.95))
  }, by = h]
}
fwrite(delay_cost, "stage2/tables/delay_cost.csv"); print(delay_cost)

by_phase <- rbind(rel("WR", 0, "phase"), rel("WO", 0, "phase"), rel("WR", 4, "phase"))
by_cov <- rbind(rel("WR", 0, "cov_group"), rel("WO", 0, "cov_group"))
by_agr <- rbind(rel("WR", 0, "agr_group"), rel("WO", 0, "agr_group"))
by_state <- rbind(rel("WR", 0, "state", B = 200), rel("WO", 0, "state", B = 200))
fwrite(by_phase, "stage2/tables/relative_wis_by_phase.csv"); fwrite(by_cov, "stage2/tables/relative_wis_by_coverage.csv")
fwrite(by_agr, "stage2/tables/relative_wis_by_agreement.csv"); fwrite(by_state, "stage2/tables/relative_wis_by_state.csv")
calib <- fc[, .(n = .N, in50 = mean(in50), in80 = mean(in80), in95 = mean(in95), wis_log = mean(wis_log)), by = .(model, blackout, h)][order(blackout, h, model)]
fwrite(calib, "stage2/tables/calibration.csv"); print(calib)
fwrite(diag[, .(fits = .N, errors = sum(!is.na(error)), divergent = sum(divergences > 0, na.rm = TRUE),
                rhat_over_1.05 = sum(max_rhat > 1.05, na.rm = TRUE), median_seconds = median(seconds)), by = file],
       "stage2/tables/fit_diagnostics.csv")

# screening numbers from the checks, for comparison
chk <- fread("checks/tables/check12_relative_wis.csv")

# ------------------------------------------------------------------ figure 24: main result
lab <- c(WR = "published sewage results only (real time)", WO = "every sample, the moment it is taken (oracle)")
d24 <- main[blackout == 0 & model %in% c("WR", "WO")][, setting := factor(lab[model], levels = lab[c("WO", "WR")])]
p <- ggplot(d24, aes(factor(h), rel, colour = setting)) + geom_hline(yintercept = 1, colour = INK2, linewidth = 0.4) +
  geom_pointrange(aes(ymin = lo, ymax = hi), position = position_dodge(width = 0.4), size = 0.5, linewidth = 0.8) +
  scale_colour_manual(values = c(ORANGE, BLUE), name = NULL) +
  labs(x = "weeks ahead", y = "forecast error relative to hospital-only (below 1 = better)",
       title = "Does the sewage signal improve hospital admission forecasts?")
g <- function(m, hh) d24[model == m & h == hh]
save_fig(p, "24_main_relative_wis.png", sprintf(
  "Each dot compares the Bayesian forecasts that use the sewage signal with the same model using hospital numbers only, for 1, 2 and 3 weeks ahead, over %d forecast weeks and 45 states (Oct 2023 to May 2026, leaving out the 2024 hospital reporting gap). Below 1 means the sewage signal reduced the error; bars are 90 percent uncertainty ranges. With real reporting delays the error ratio is %.3f, %.3f and %.3f (%.1f, %.1f and %.1f percent less error); with instant results it would be %.3f, %.3f and %.3f. The quick screening models of the feasibility checks gave %.2f to %.2f in real time.",
  d24[, max(dates)], g("WR", 1)$rel, g("WR", 2)$rel, g("WR", 3)$rel, pct(1 - g("WR", 1)$rel), pct(1 - g("WR", 2)$rel), pct(1 - g("WR", 3)$rel),
  g("WO", 1)$rel, g("WO", 2)$rel, g("WO", 3)$rel,
  min(chk[grepl("delay", setting), rel]), max(chk[grepl("delay", setting), rel])), 8, 5)

# ------------------------------------------------------------------ figure 25: by epidemic phase
d25 <- by_phase[blackout == 0 & model %in% c("WR", "WO")][, setting := factor(lab[model], levels = lab[c("WO", "WR")])]
d25[, phase := factor(phase, levels = c("rising", "flat", "falling"))]
p <- ggplot(d25[!is.na(phase)], aes(factor(h), rel, colour = setting)) + geom_hline(yintercept = 1, colour = INK2, linewidth = 0.4) +
  geom_pointrange(aes(ymin = lo, ymax = hi), position = position_dodge(width = 0.4), size = 0.4, linewidth = 0.7) +
  facet_wrap(~phase, nrow = 1) + scale_colour_manual(values = c(ORANGE, BLUE), name = NULL) +
  labs(x = "weeks ahead", y = "error relative to hospital-only", title = "Where the sewage signal helps: rising, flat and falling weeks")
gp <- function(m, ph, hh) d25[model == m & phase == ph & h == hh, rel]
save_fig(p, "25_relative_wis_by_phase.png", sprintf(
  "The same comparison as figure 24, split by what admissions were doing in the week being forecast: rising (up more than 10 percent two weeks in a row), flat, or falling. In rising weeks, with real delays, the error ratio is %.2f, %.2f and %.2f for 1, 2 and 3 weeks ahead; in flat weeks %.2f, %.2f and %.2f; in falling weeks %.2f, %.2f and %.2f. Rising and falling weeks are a minority (%d and %d percent of forecasts), so their ranges are wider.",
  gp("WR", "rising", 1), gp("WR", "rising", 2), gp("WR", "rising", 3), gp("WR", "flat", 1), gp("WR", "flat", 2), gp("WR", "flat", 3),
  gp("WR", "falling", 1), gp("WR", "falling", 2), gp("WR", "falling", 3),
  round(100 * fc[model == "A" & blackout == 0, mean(phase == "rising", na.rm = TRUE)]),
  round(100 * fc[model == "A" & blackout == 0, mean(phase == "falling", na.rm = TRUE)])), 10, 4.8)

# ------------------------------------------------------------------ figure 26: hospital blackout (RQ1b)
d26 <- main[model == "WR"][, setting := factor(fifelse(blackout == 4, "latest 4 weeks of hospital numbers missing", "normal reporting"),
                                                levels = c("normal reporting", "latest 4 weeks of hospital numbers missing"))]
p <- ggplot(d26, aes(factor(h), rel, colour = setting)) + geom_hline(yintercept = 1, colour = INK2, linewidth = 0.4) +
  geom_pointrange(aes(ymin = lo, ymax = hi), position = position_dodge(width = 0.4), size = 0.5, linewidth = 0.8) +
  scale_colour_manual(values = c(BLUE, AQUA), name = NULL) +
  labs(x = "weeks ahead", y = "error relative to hospital-only", title = "The sewage signal as a backup when hospital reporting stops")
gb <- function(bb, hh) d26[blackout == bb & h == hh, rel]
save_fig(p, "26_blackout_relative_wis.png", sprintf(
  "Here the latest 4 weeks of hospital numbers are treated as missing at every forecast date, as happened in many states in mid 2024, while sewage results keep arriving with their usual delay. Green: forecasts made in that blackout; blue: normal reporting (figure 24). In the blackout the sewage signal changes forecast error by a ratio of %.2f, %.2f and %.2f for 1, 2 and 3 weeks ahead, against %.2f, %.2f and %.2f with normal reporting.",
  gb(4, 1), gb(4, 2), gb(4, 3), gb(0, 1), gb(0, 2), gb(0, 3)), 8, 5)

# ------------------------------------------------------------------ figure 27: calibration
d27 <- melt(calib[blackout == 0 & model %in% c("A", "WR", "WO", "P")], id.vars = c("model", "blackout", "h"),
            measure.vars = c("in50", "in80", "in95"), variable.name = "range", value.name = "covered")
d27[, nominal := c(in50 = 0.5, in80 = 0.8, in95 = 0.95)[as.character(range)]]
d27[, model := factor(model, levels = c("P", "A", "WR", "WO"), labels = c("flat baseline", "hospital-only", "sewage, real time", "sewage, oracle"))]
p <- ggplot(d27, aes(nominal, covered, colour = model)) + geom_abline(colour = INK2, linewidth = 0.4) +
  geom_point(size = 2, position = position_dodge(width = 0.02)) + facet_wrap(~ paste(h, "week(s) ahead"), nrow = 1) +
  scale_colour_manual(values = c(YELLOW, INK2, BLUE, ORANGE), name = NULL) +
  scale_x_continuous(breaks = c(0.5, 0.8, 0.95), labels = c("50%", "80%", "95%")) + scale_y_continuous(labels = function(x) paste0(round(100 * x), "%")) +
  labs(x = "promised share of outcomes inside the forecast range", y = "share actually inside", title = "Are the forecast ranges honest?")
cv <- function(m, hh) calib[blackout == 0 & model == m & h == hh, in80]
save_fig(p, "27_calibration.png", sprintf(
  "For honest forecasts, the share of real outcomes that fall inside a forecast range should match what the range promises: dots on the grey line. Below the line means ranges are too narrow (overconfident). The 80 percent ranges of the sewage model (real time) contained %d, %d and %d percent of outcomes for 1, 2 and 3 weeks ahead; the hospital-only model %d, %d and %d percent.",
  round(100 * cv("WR", 1)), round(100 * cv("WR", 2)), round(100 * cv("WR", 3)), round(100 * cv("A", 1)), round(100 * cv("A", 2)), round(100 * cv("A", 3))), 10, 4.4)

# ------------------------------------------------------------------ figure 28: by state against coverage
d28 <- merge(by_state[model == "WR" & h == 2], cov, by = "state")
p <- ggplot(d28, aes(100 * coverage, rel)) + geom_hline(yintercept = 1, colour = INK2, linewidth = 0.4) +
  geom_text(aes(label = state), size = 2.7, colour = BLUE) +
  labs(x = "percent of residents covered by sewage sites", y = "error relative to hospital-only, 2 weeks ahead",
       title = "Which states gain from the sewage signal?")
save_fig(p, "28_by_state_coverage.png", sprintf(
  "Each label is a state, placed by how much the sewage signal (real time) changed its 2-week-ahead forecast error (below the line means it helped) and by the share of residents covered by sewage sites. %d of %d states are helped. The rank correlation between gain and coverage is %.2f (a clearly negative value would mean that states with more coverage gain more). Grouped, the error ratio is %s.",
  d28[rel < 1, .N], nrow(d28), cor(d28$rel, d28$coverage, method = "spearman"),
  paste(by_cov[model == "WR" & h == 2][order(cov_group), sprintf("%.2f where coverage is %s", rel, cov_group)], collapse = ", ")), 8, 5.5)

writeLines(c("# Stage 2 figures", "", "Written by scripts/14_stage2_score.R.", "",
             unlist(lapply(names(captions), function(n) c(paste0("## ", n), "", captions[[n]], "")))), "stage2/FIGURES.md")
