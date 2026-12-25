# Step 17 (M5): site-loss results (RQ2, H2a to H2d). Light; runs on the laptop.
# Run from analysis/:  Rscript scripts/17_siteloss_report.R
# Reads stage2/siteloss/scores/*.rds. Writes stage2/tables/siteloss_*.csv,
# figures 29 to 31 and their captions (appended to stage2/FIGURES.md).

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
})
source(file.path(dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)))), "lib_boot.R"))   # block bootstrap (S2-D12)
set.seed(20261101)
BLUE <- "#2a78d6"; ORANGE <- "#eb6834"; AQUA <- "#1baf7a"; YELLOW <- "#eda100"; PURPLE <- "#8a5cd1"
INK <- "#0b0b0b"; INK2 <- "#52514e"; GRID <- "#e4e3df"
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

sc <- rbindlist(lapply(list.files("stage2/siteloss/scores", pattern = "\\.rds$", full.names = TRUE), readRDS))
sc[, scheme := sub("_.*", "", scenario)]
sc[, removed := fifelse(scheme == "D", 1, fifelse(scheme == "F0", 0, suppressWarnings(as.numeric(sub(".*_f([0-9.]+)_r.*", "\\1", scenario)))))]
sc[, rep := fifelse(scheme %in% c("D"), 1L, suppressWarnings(as.integer(sub(".*_r([0-9]+)$", "\\1", scenario))))]

# phase and within-state agreement, as in script 14
GAP <- as.IDate(c("2024-05-11", "2024-11-02"))
nh <- readRDS("data/interim/nhsn_weekly.rds")[, .(state = jurisdiction, week = weekendingdate, adm = totalconfc19newadm)]
nh <- nh[!is.na(adm)][order(state, week)][, y := log1p(adm)]
nh[, g := y - shift(y), by = state]
nh[, phase := fifelse(g > log(1.1) & shift(g) > log(1.1), "rising", fifelse(g < -log(1.1) & shift(g) < -log(1.1), "falling", "flat")), by = state]
sc[, target_week := origin + 7L * h]
sc <- merge(sc, nh[, .(state, target_week = week, phase)], by = c("state", "target_week"), all.x = TRUE)
agr <- fread("eda/tables/within_state_agreement.csv")[, .(state, agreement = r)]
sc <- merge(sc, agr, by = "state", all.x = TRUE)
sc[, agr_group := cut(agreement, quantile(agr$agreement, c(0, 1/3, 2/3, 1), na.rm = TRUE), include.lowest = TRUE,
                      labels = c("low agreement", "middle", "high agreement"))]

# relative WIS against A (same rows), averaged over replicates; bootstrap over forecast dates for the scheme means
# S2-D13: wis_fb is the score with the fallback rule (hospital-only forecast where the wastewater input is stale)
sc[, wis_fb := fifelse(stale, wis_log_A, wis_log)]
curve <- function(by = NULL, col = "wis_log") {
  per_rep <- sc[, .(rel = sum(get(col)) / sum(wis_log_A)), by = c("scheme", "removed", "rep", "h", by)]
  per_rep[, .(rel = mean(rel), rep_lo = min(rel), rep_hi = max(rel), reps = .N), by = c("scheme", "removed", "h", by)]
}
cv <- curve()
cv_fb <- merge(cv, curve(col = "wis_fb")[, .(scheme, removed, h, rel_fallback = rel)], by = c("scheme", "removed", "h"))
cv_fb <- merge(cv_fb, sc[, .(stale_share = mean(stale)), by = .(scheme, removed, h)], by = c("scheme", "removed", "h"))
fwrite(cv_fb, "stage2/tables/siteloss_curves_fallback.csv")
# the reference point (F0) and whole-state loss (D) belong on every scheme's curve
ends <- cv[scheme %in% c("F0", "D")]
cv_plot <- rbindlist(lapply(c("B", "C1", "C2", "E"), function(s) rbind(cv[scheme == s], copy(ends)[, scheme := s])))
fwrite(cv, "stage2/tables/siteloss_curves.csv")
by_phase <- curve("phase"); by_agr <- curve("agr_group")
fwrite(by_phase, "stage2/tables/siteloss_by_phase.csv"); fwrite(by_agr, "stage2/tables/siteloss_by_agreement.csv")

# bootstrap interval for the difference between each ordered scheme and random removal at the same fraction
diff_vs_B <- rbindlist(lapply(c("C1", "C2", "E"), function(s) rbindlist(lapply(c(0.25, 0.5, 0.75, 0.9), function(f) {
  x <- merge(sc[scheme == s & removed == f, .(state, origin, h, w = wis_log, a = wis_log_A)],
             sc[scheme == "B" & removed == f, .(wb = mean(wis_log)), by = .(state, origin, h)], by = c("state", "origin", "h"))
  if (!nrow(x)) return(NULL)
  x[, {
    o <- unique(origin); idx <- split(seq_len(.N), origin)
    est <- (sum(w) - sum(wb)) / sum(a)
    boot <- replicate(1000, { i <- unlist(idx[as.character(resample_dates(o))]); (sum(w[i]) - sum(wb[i])) / sum(a[i]) })
    .(diff = est, lo = quantile(boot, 0.05), hi = quantile(boot, 0.95))
  }, by = h][, `:=`(scheme = s, removed = f)]
}))))
fwrite(diff_vs_B, "stage2/tables/siteloss_ordered_vs_random.csv")

# per-state table (the applied output): skill at each removal fraction, random (B mean) and smallest-first (C1)
st_tab <- sc[scheme %in% c("F0", "B", "C1", "D") & h == 2, .(rel = sum(wis_log) / sum(wis_log_A)), by = .(state, scheme, removed, rep)][
  , .(rel = mean(rel)), by = .(state, scheme, removed)]
st_wide <- dcast(st_tab, state ~ scheme + removed, value.var = "rel")
fwrite(st_wide, "stage2/tables/siteloss_by_state_h2.csv")
# per-state ratios with block-bootstrap intervals (S2-D12), next to the full model's ratio on every scored date
# (script 14), so readers can see how far a single state's number can be trusted
st_ci <- rbindlist(lapply(list(list("F0", 0), list("B", 0.5), list("D", 1)), function(z) {
  x <- sc[scheme == z[[1]] & removed == z[[2]] & h == 2, .(w = mean(wis_log), wf = mean(wis_fb), a = wis_log_A[1]), by = .(state, origin)]
  x[, {
    o <- unique(origin); idx <- split(seq_len(.N), origin)
    boot <- replicate(1000, { i <- unlist(idx[as.character(resample_dates(o))]); sum(w[i]) / sum(a[i]) })
    .(rel = sum(w) / sum(a), lo = quantile(boot, 0.05), hi = quantile(boot, 0.95), rel_fallback = sum(wf) / sum(a))
  }, by = state][, setting := paste0(z[[1]], "_", z[[2]])]
}))
full <- fread("stage2/tables/relative_wis_by_state.csv")[model == "WR" & blackout == 0 & h == 2, .(state, full_model = rel, full_lo = lo, full_hi = hi)]
st_ci <- merge(dcast(st_ci, state ~ setting, value.var = c("rel", "lo", "hi", "rel_fallback")), full, by = "state", all.x = TRUE)
fwrite(st_ci, "stage2/tables/siteloss_by_state_h2_intervals.csv")
cat(sprintf("per state, h2: helped with every site %d of %d (light, every second date) vs %d (full model, every date); verdict differs in %d; interval for the light ratio excludes 1 in %d\n",
            st_ci[rel_F0_0 < 1, .N], nrow(st_ci), st_ci[full_model < 1, .N], st_ci[(rel_F0_0 < 1) != (full_model < 1), .N], st_ci[hi_F0_0 < 1 | lo_F0_0 > 1, .N]))

# ------------------------------------------------------------------ figure 29: the curves
labs_s <- c(B = "random", C1 = "smallest sites first", C2 = "sites with most non-detects first", E = "least useful first (greedy, Kaur-style)")
cols <- c(B = BLUE, C1 = ORANGE, C2 = AQUA, E = PURPLE)
d29 <- cv_plot[, `:=`(scheme_lab = factor(labs_s[scheme], levels = labs_s), hlab = paste(h, "week(s) ahead"))]
p <- ggplot(d29, aes(100 * (1 - removed), rel, colour = scheme_lab)) +
  geom_hline(yintercept = 1, colour = INK2, linewidth = 0.4) +
  geom_linerange(data = d29[scheme == "B" & reps > 1], aes(ymin = rep_lo, ymax = rep_hi), linewidth = 0.6, alpha = 0.5) +
  geom_line(linewidth = 0.8) + geom_point(size = 1.8) +
  facet_wrap(~ hlab, nrow = 1) +
  scale_colour_manual(values = setNames(cols, labs_s), name = "sites removed:") + scale_x_reverse(breaks = c(100, 75, 50, 25, 10, 0)) +
  labs(x = "percent of sites kept (0 = no wastewater at all)", y = "error relative to hospital-only",
       title = "How forecasts change as sewage sites are lost")
g <- function(s, f, hh) cv[scheme == s & removed == f & h == hh, rel]
save_fig(p, "29_siteloss_curves.png", sprintf(
  "Each line shows forecast error, relative to the hospital-only model, as more of each state's sewage sites are taken away at the moment of forecasting, in %d states over %d forecast dates (every second scored week). Reading left to right, sites are lost until at 0 percent no wastewater is left. Blue removes sites at random (10 random draws; the thin bars show their spread); orange removes the smallest sites first; green removes the sites with the most non-detects first; purple keeps the sites that best tracked admissions and removes the rest first. Two weeks ahead the error ratio is %.3f with every site, %.3f with half the sites removed at random, %.3f with 90 percent removed at random and %.3f with none left. The points with no sites left, and part of the 90 percent points, use a coded \"no sewage information\" input that is not neutral; if forecasts instead switch to the hospital-only model whenever no usable sewage input is left, 90 percent random removal gives %.3f and no sites gives 1 by construction (stage2/tables/siteloss_curves_fallback.csv). The horizontal axis is not to scale between 25, 10 and 0 percent.",
  uniqueN(sc$state), sc[h == 2, uniqueN(origin)], g("F0", 0, 2), g("B", 0.5, 2), g("B", 0.9, 2), g("D", 1, 2),
  cv_fb[scheme == "B" & removed == 0.9 & h == 2, rel_fallback]), 11, 5)

# ------------------------------------------------------------------ figure 30: random loss by epidemic phase
d30 <- rbind(by_phase[scheme == "B"], by_phase[scheme %in% c("F0", "D")])[!is.na(phase)]
d30[, phase := factor(phase, levels = c("rising", "flat", "falling"))]
p <- ggplot(d30, aes(100 * (1 - removed), rel, colour = phase)) + geom_hline(yintercept = 1, colour = INK2, linewidth = 0.4) +
  geom_line(linewidth = 0.8) + geom_point(size = 1.8) + facet_wrap(~ paste(h, "week(s) ahead"), nrow = 1) +
  scale_colour_manual(values = c(rising = ORANGE, flat = INK2, falling = BLUE), name = NULL) + scale_x_reverse(breaks = c(100, 75, 50, 25, 10, 0)) +
  labs(x = "percent of sites kept (random removal)", y = "error relative to hospital-only", title = "Site loss in rising, flat and falling weeks")
gp <- function(ph, f, hh) d30[phase == ph & removed == f & h == hh, rel]
save_fig(p, "30_siteloss_by_phase.png", sprintf(
  "The random-removal curve of figure 29, split by what admissions were doing in the week being forecast. If sites matter most when COVID is rising, the orange line should climb fastest as sites are lost. Two weeks ahead, in rising weeks the error ratio goes from %.2f with all sites to %.2f with half removed and %.2f with none; in flat weeks from %.2f to %.2f and %.2f.",
  gp("rising", 0, 2), gp("rising", 0.5, 2), gp("rising", 1, 2), gp("flat", 0, 2), gp("flat", 0.5, 2), gp("flat", 1, 2)), 11, 4.8)

# ------------------------------------------------------------------ figure 31: per-state, what is lost when half the sites go
d31 <- st_wide[, .(state, full = F0_0, half = B_0.5, none = D_1)][order(full)]
d31[, state := factor(state, levels = state)]
p <- ggplot(d31) + geom_vline(xintercept = 1, colour = INK2, linewidth = 0.4) +
  geom_segment(aes(x = full, xend = half, y = state, yend = state), colour = GRID, linewidth = 1) +
  geom_point(aes(full, state, colour = "all sites"), size = 2) + geom_point(aes(half, state, colour = "half the sites, removed at random"), size = 2) +
  geom_point(aes(none, state, colour = "no sites"), size = 1.6, shape = 4) +
  scale_colour_manual(values = c("all sites" = BLUE, "half the sites, removed at random" = ORANGE, "no sites" = INK2), name = NULL) +
  labs(x = "error relative to hospital-only, 2 weeks ahead (below 1 = sewage helps)", y = NULL,
       title = "State by state: how much does losing half the sites cost?")
save_fig(p, "31_siteloss_by_state.png", sprintf(
  "Each row is one of the 38 states with at least 3 sites. Blue: forecast error with every site, relative to hospital-only (below 1 means sewage helps). Orange: with half the sites removed at random (average of 10 draws). Cross: with no sites. In %d of %d states, losing half the sites raises the error ratio by less than 0.01. The full table, with every removal level, is in stage2/tables/siteloss_by_state_h2.csv.",
  d31[half - full < 0.01, .N], nrow(d31)), 8, 9)

old <- if (file.exists("stage2/FIGURES.md")) readLines("stage2/FIGURES.md") else c("# Stage 2 figures", "")
cut_at <- grep("^## 29", old)
keep <- if (length(cut_at)) old[seq_len(cut_at[1] - 1L)] else old
writeLines(c(keep, unlist(lapply(names(captions), function(n) c(paste0("## ", n), "", captions[[n]], "")))), "stage2/FIGURES.md")
print(cv_fb[order(scheme, h, removed)]); print(diff_vs_B)
