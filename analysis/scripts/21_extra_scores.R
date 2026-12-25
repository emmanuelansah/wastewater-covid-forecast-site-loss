# Step 21 (M7): secondary scores of research plan section 6.3, decision S2-D11 (fixed before scoring).
# Light; uses only saved forecasts. Run from analysis/ after scripts 14 and 16:  Rscript scripts/21_extra_scores.R
# (a) absolute error of the forecast median (counts); (b) PIT histograms; (c) early-warning Brier score for
# admissions at or above a fixed threshold per 100,000 people; (d) interval coverage under site loss.
# Writes stage2/tables/extra_*.csv, figures 33 and 34 and their captions (stage2/FIGURES.md, from "## 33" on).

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
})
source(file.path(dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)))), "lib_boot.R"))   # block bootstrap (S2-D12)
set.seed(20261103)
BLUE <- "#2a78d6"; ORANGE <- "#eb6834"; AQUA <- "#1baf7a"; PURPLE <- "#8a5cd1"; INK <- "#0b0b0b"; INK2 <- "#52514e"; GRID <- "#e4e3df"
theme_set(theme_minimal(base_size = 9.5) +
            theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = GRID, linewidth = 0.3),
                  axis.text = element_text(colour = INK2), axis.title = element_text(colour = INK2),
                  plot.title = element_text(face = "bold", size = 11, colour = INK), plot.title.position = "plot",
                  legend.position = "top", legend.justification = "left", strip.text = element_text(face = "bold", hjust = 0)))
wrap <- function(x, w) paste(strwrap(x, width = w), collapse = "\n")
captions <- list()
source("scripts/lib_paperfig.R")
save_fig <- function(p, name, caption, w = 10, h = 4.8) {
  captions[[name]] <<- caption
  p <- p + plot_annotation(caption = wrap(caption, round(w * 17)),
                           theme = theme(plot.caption = element_text(hjust = 0, size = 8.5, colour = INK2, lineheight = 1.2)))
  ggsave(file.path("stage2/figures", name), p, width = w, height = h, dpi = 130, bg = "white")
  paper_save(name, p, w, h)
  cat("wrote", name, "\n")
}
Q <- c(0.01, 0.025, seq(0.05, 0.95, 0.05), 0.975, 0.99)
qcols <- sprintf("q%03d", round(1000 * Q))
lab_m <- c(A = "hospital-only (A)", WR = "with sewage, real time (WR)", WO = "with sewage, oracle (WO)", P = "flat baseline (P)")

fc <- readRDS("stage2/scored_forecasts.rds")
qm <- as.matrix(fc[, ..qcols])
# forecast CDF at x, interpolated linearly between the 23 quantiles (S2-D11)
cdf_at <- function(qrow, x) { if (x < qrow[1]) return(0.005); if (x > qrow[23]) return(0.995)
  suppressWarnings(approx(qrow, Q, xout = x, ties = mean)$y) }   # repeated quantiles (small counts) are merged
fc[, pit := vapply(seq_len(.N), function(i) cdf_at(qm[i, ], adm_h[i]), numeric(1))]

boot_ratio <- function(x, B = 1000) {   # x: origin, m, a; ratio sum(m) / sum(a), bootstrap over dates
  o <- unique(x$origin); idx <- split(seq_len(nrow(x)), x$origin)
  b <- replicate(B, { i <- unlist(idx[as.character(resample_dates(o))]); sum(x$m[i]) / sum(x$a[i]) })
  list(ratio = sum(x$m) / sum(x$a), lo = quantile(b, 0.05, names = FALSE), hi = quantile(b, 0.95, names = FALSE))
}
vs_A <- function(col) rbindlist(lapply(c("WR", "WO", "P"), function(m) rbindlist(lapply(c(0L, 4L), function(b) {
  x <- merge(fc[model == m & blackout == b, c("state", "origin", "h", col), with = FALSE],
             fc[model == "A" & blackout == b, c("state", "origin", "h", col), with = FALSE], by = c("state", "origin", "h"))
  if (!nrow(x)) return(NULL)
  setnames(x, paste0(col, c(".x", ".y")), c("m", "a"))
  x[, as.data.table(boot_ratio(.SD)), by = h][, `:=`(model = m, blackout = b)]
}))))

# ------------------------------------------------------------------ (a) absolute error of the median
fc[, ae := abs(q500 - adm_h)]
mae <- fc[, .(mae = mean(ae), rows = .N), by = .(model, blackout, h)][order(blackout, h, model)]
mae_rel <- vs_A("ae")
fwrite(mae, "stage2/tables/extra_mae.csv"); fwrite(mae_rel, "stage2/tables/extra_mae_relative.csv")
print(mae_rel)

# ------------------------------------------------------------------ (b) PIT
pit_tab <- fc[blackout == 0, .(n = .N), by = .(model, bin = pmin(floor(pit * 10), 9L))][, share := n / sum(n), by = model]
fwrite(pit_tab, "stage2/tables/extra_pit.csv")
pit_sum <- fc[blackout == 0, .(below_10 = mean(pit < 0.1), above_90 = mean(pit > 0.9), mean_pit = mean(pit)), by = model]
print(pit_sum)
d33 <- pit_tab[, mlab := factor(lab_m[model], levels = lab_m)]
p <- ggplot(d33, aes(bin / 10 + 0.05, share)) + geom_col(width = 0.095, fill = BLUE) +
  geom_hline(yintercept = 0.1, colour = INK2, linetype = 2, linewidth = 0.4) + facet_wrap(~ mlab, nrow = 1) +
  (if (Sys.getenv("EID_FIGS") == "1")  # EID: fewer ticks and wider gaps so neighbouring panels' labels do not collide
     list(scale_x_continuous(breaks = c(0, 0.5, 1), labels = c("0", "0.5", "1")), theme(panel.spacing.x = unit(1.2, "lines")))
   else scale_x_continuous(breaks = seq(0, 1, 0.25))) +
  labs(x = "where the outcome fell in the forecast distribution (0 = far below, 1 = far above)", y = "share of forecasts",
       title = "Calibration: where outcomes fell within the forecasts")
gs <- function(m, v) pit_sum[model == m][[v]]
save_fig(p, "33_pit_histograms.png", sprintf(paste(
  "Each bar shows the share of forecasts (all states, scored weeks and horizons, normal reporting) whose outcome fell in that tenth of the forecast distribution. A perfectly calibrated forecast gives every bar at the dashed line (10 percent).",
  "Taller end bars mean the forecasts are too narrow. For the sewage model (real time) %.0f percent of outcomes fell in the lowest tenth and %.0f percent in the highest; for the hospital-only model %.0f and %.0f percent.",
  "The two models are miscalibrated in the same way, so comparing them is fair, but neither is fully calibrated."),
  100 * gs("WR", "below_10"), 100 * gs("WR", "above_90"), 100 * gs("A", "below_10"), 100 * gs("A", "above_90")))

# ------------------------------------------------------------------ (c) early-warning Brier score
cen <- fread("data/raw/2026-10-30/census_co-est2025-alldata.csv", encoding = "Latin-1")[SUMLEV == 40]
pop <- data.table(state = state.abb[match(cen$STNAME, state.name)], pop = cen$POPESTIMATE2025)[!is.na(state)]
nh <- readRDS("data/interim/nhsn_weekly.rds")[, .(state = jurisdiction, week = weekendingdate, adm = totalconfc19newadm)]
train <- merge(nh[state %in% unique(fc$state) & week %between% as.IDate(c("2022-12-03", "2023-09-30")) & !is.na(adm)], pop, by = "state")
thr_rate <- c(primary = quantile(train$adm / train$pop * 1e5, 0.9, names = FALSE),
              secondary = quantile(train$adm / train$pop * 1e5, 0.75, names = FALSE))
cat(sprintf("thresholds per 100,000 per week: primary %.2f, secondary %.2f\n", thr_rate[1], thr_rate[2]))
fc <- merge(fc, pop, by = "state")
brier <- rbindlist(lapply(names(thr_rate), function(k) {
  x <- copy(fc)[, thr := thr_rate[[k]] * pop / 1e5]
  x[, p := 1 - pmin(pmax(vapply(seq_len(.N), function(i) cdf_at(as.numeric(.SD[i, ..qcols]), thr[i]), numeric(1)), 0.01), 0.99)]
  x[, `:=`(event = as.integer(adm_h >= thr), bs = (p - as.integer(adm_h >= thr))^2)]
  x[, .(state, origin, h, model, blackout, event, p, bs)][, threshold := k]
}))
fwrite(brier[, .(event_rate = mean(event), brier = mean(bs), rows = .N), by = .(threshold, model, blackout, h)][order(threshold, blackout, h, model)],
       "stage2/tables/extra_brier.csv")
brier_rel <- rbindlist(lapply(names(thr_rate), function(k) {
  b <- brier[threshold == k]
  rbindlist(lapply(c("WR", "WO", "P"), function(m) rbindlist(lapply(c(0L, 4L), function(bb) {
    x <- merge(b[model == m & blackout == bb, .(state, origin, h, m = bs)], b[model == "A" & blackout == bb, .(state, origin, h, a = bs)],
               by = c("state", "origin", "h"))
    if (!nrow(x)) return(NULL)
    x[, as.data.table(boot_ratio(.SD)), by = h][, `:=`(model = m, blackout = bb)]
  }))))[, threshold := k]
}))
fwrite(brier_rel, "stage2/tables/extra_brier_relative.csv")
print(brier[model == "A" & blackout == 0, .(event_rate = mean(event)), by = .(threshold, h)]); print(brier_rel)

# ------------------------------------------------------------------ (d) coverage under site loss
sl <- rbindlist(lapply(list.files("stage2/siteloss/scores", pattern = "\\.rds$", full.names = TRUE), readRDS))
sl[, scheme := sub("_.*", "", scenario)]
sl[, removed := fifelse(scheme == "D", 1, fifelse(scheme == "F0", 0, suppressWarnings(as.numeric(sub(".*_f([0-9.]+)_r.*", "\\1", scenario)))))]
a80 <- fc[model == "A" & blackout == 0, .(state, origin, h, in80_A = in80)]
sl <- merge(sl, a80, by = c("state", "origin", "h"))
cov_sl <- sl[, .(in80 = mean(in80), in80_A = mean(in80_A), rows = .N), by = .(scheme, removed, h)][order(scheme, h, removed)]
fwrite(cov_sl, "stage2/tables/extra_siteloss_coverage.csv")
print(cov_sl[h == 2])
labs_s <- c(B = "random", C1 = "smallest sites first", C2 = "sites with most non-detects first", E = "least useful first (greedy, Kaur-style)")
ends <- cov_sl[scheme %in% c("F0", "D")]
d34 <- rbindlist(lapply(names(labs_s), function(s) rbind(cov_sl[scheme == s], copy(ends)[, scheme := s])))
d34[, `:=`(scheme_lab = factor(labs_s[scheme], levels = labs_s), hlab = paste(h, "week(s) ahead"))]
p <- ggplot(d34, aes(100 * (1 - removed), 100 * in80, colour = scheme_lab)) +
  geom_hline(yintercept = 80, colour = INK2, linetype = 2, linewidth = 0.4) +
  geom_hline(data = d34[, .(a = 100 * in80_A[1]), by = hlab], aes(yintercept = a), colour = INK2, linewidth = 0.4) +
  geom_line(linewidth = 0.8) + geom_point(size = 1.6) + facet_wrap(~ hlab, nrow = 1) +
  scale_colour_manual(values = setNames(c(BLUE, ORANGE, AQUA, PURPLE), labs_s), name = "sites removed:") +
  scale_x_reverse(breaks = c(100, 75, 50, 25, 10, 0)) +
  labs(x = "percent of sites kept (0 = no wastewater at all)", y = "percent of outcomes inside the 80% range",
       title = "Do forecasts become overconfident as sites are lost?")
gc2 <- function(s, f) cov_sl[scheme == s & removed == f & h == 2, 100 * in80]
save_fig(p, "34_siteloss_coverage.png", sprintf(paste(
  "Share of outcomes that fell inside the forecasts' 80 percent range as sewage sites are removed (same 38 states and dates as figure 29). The dashed line is the target of 80 percent; the solid grey line is the hospital-only model on the same rows.",
  "Two weeks ahead coverage is %.1f percent with every site, %.1f percent with half the sites removed at random, %.1f percent with 90 percent removed and %.1f percent with none left; the hospital-only model covers %.1f percent."),
  gc2("F0", 0), gc2("B", 0.5), gc2("B", 0.9), gc2("D", 1), cov_sl[scheme == "F0" & h == 2, 100 * in80_A]))

old <- readLines("stage2/FIGURES.md")
cut_at <- grep("^## 33", old)
keep <- if (length(cut_at)) old[seq_len(cut_at[1] - 1L)] else old
writeLines(c(keep, unlist(lapply(names(captions), function(n) c(paste0("## ", n), "", captions[[n]], "")))), "stage2/FIGURES.md")
