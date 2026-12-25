# Step 23: calibration rerun (S2-D14). Compares the stage 2 forecasts with state-level dispersion (v2,
# stage2/fc_v2/, from script 13 with "A:v2" and "WR:v2") with the original ones (v1, stage2/fc/) on the
# same rows: interval coverage, PIT tails, WIS, and the sewage gain WR/A under each version.
# Light. Run from analysis/ after the six v2 jobs:  Rscript scripts/23_calib_score.R
# Writes stage2/tables/calib_v2_*.csv, figure 35 and its caption (stage2/FIGURES.md, from "## 35" on).

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
})
source(file.path(dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)))), "lib_boot.R"))   # block bootstrap (S2-D12)
set.seed(20261104)
BLUE <- "#2a78d6"; ORANGE <- "#eb6834"; INK <- "#0b0b0b"; INK2 <- "#52514e"; GRID <- "#e4e3df"
theme_set(theme_minimal(base_size = 9.5) +
            theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = GRID, linewidth = 0.3),
                  axis.text = element_text(colour = INK2), axis.title = element_text(colour = INK2),
                  plot.title = element_text(face = "bold", size = 11, colour = INK), plot.title.position = "plot",
                  legend.position = "top", legend.justification = "left", strip.text = element_text(face = "bold", hjust = 0)))
wrap <- function(x, w) paste(strwrap(x, width = w), collapse = "\n")
Q <- c(0.01, 0.025, seq(0.05, 0.95, 0.05), 0.975, 0.99)
qcols <- sprintf("q%03d", round(1000 * Q))
wis_of <- function(y, q) rowMeans(2 * sweep(-q, 1, y, "+") * (outer(rep(1, length(y)), Q) - (outer(y, rep(1, length(Q))) < q)))
cdf_at <- function(qrow, x) { if (x < qrow[1]) return(0.005); if (x > qrow[23]) return(0.995)
  suppressWarnings(approx(qrow, Q, xout = x, ties = mean)$y) }   # as script 21

# ------------------------------------------------------------------ forecasts, both versions, same rows
fc <- rbindlist(lapply(c("v1", "v2"), function(v) rbindlist(lapply(c("A", "WR"), function(m) rbindlist(lapply(1:3, function(hh) {
  f <- sprintf("stage2/%s/%s_b0_h%d.rds", if (v == "v1") "fc" else "fc_v2", m, hh)
  if (!file.exists(f)) { cat("missing", f, "\n"); return(NULL) }
  readRDS(f)$fc[, `:=`(model = m, version = v)]
}))))))
keys <- c("state", "origin", "h")
both <- fc[, .N, by = keys][N == 4, ..keys]   # rows present for A and WR under v1 and v2
fc <- fc[both, on = keys]
qm <- as.matrix(fc[, ..qcols])
fc[, `:=`(wis_log = wis_of(log1p(adm_h), log1p(qm)),
          in50 = adm_h >= q250 & adm_h <= q750, in80 = adm_h >= q100 & adm_h <= q900, in95 = adm_h >= q025 & adm_h <= q975,
          pit = vapply(seq_len(.N), function(i) cdf_at(qm[i, ], adm_h[i]), numeric(1)))]
cat(sprintf("%d rows per model and version (%d dates at h1)\n", nrow(both), both[h == 1, uniqueN(origin)]))

# ------------------------------------------------------------------ tables
cover <- fc[, .(rows = .N, in50 = mean(in50), in80 = mean(in80), in95 = mean(in95),
                pit_low10 = mean(pit < 0.1), pit_high10 = mean(pit > 0.9), pit_mean = mean(pit), wis_log = mean(wis_log)),
            by = .(version, model, h)][order(h, model, version)]
fwrite(cover, "stage2/tables/calib_v2_coverage.csv"); print(cover)

ratio <- function(x, num, den) x[, {
  idx <- split(seq_len(.N), origin)
  boot <- replicate(1000, { i <- unlist(idx[as.character(resample_dates(origin))]); sum(get(num)[i]) / sum(get(den)[i]) })
  .(rel = sum(get(num)) / sum(get(den)), lo = quantile(boot, 0.05), hi = quantile(boot, 0.95), dates = uniqueN(origin))
}, by = h]
w <- dcast(fc, state + origin + h ~ model + version, value.var = "wis_log")
rel <- rbind(ratio(w, "WR_v1", "A_v1")[, what := "WR / A, v1"], ratio(w, "WR_v2", "A_v2")[, what := "WR / A, v2"],
             ratio(w, "A_v2", "A_v1")[, what := "A: v2 / v1"], ratio(w, "WR_v2", "WR_v1")[, what := "WR: v2 / v1"])
fwrite(rel, "stage2/tables/calib_v2_relative_wis.csv"); print(rel)

# ------------------------------------------------------------------ figure 35: coverage before and after
d35 <- melt(cover, id.vars = c("version", "model", "h"), measure.vars = c("in50", "in80", "in95"), variable.name = "range", value.name = "covered")
d35[, `:=`(nominal = c(in50 = 0.5, in80 = 0.8, in95 = 0.95)[as.character(range)],
           vlab = factor(fifelse(version == "v1", "original (one spread for all states)", "rerun (spread varies by state)")),
           mlab = factor(fifelse(model == "A", "hospital-only", "with sewage, real time"), levels = c("hospital-only", "with sewage, real time")))]
p <- ggplot(d35, aes(nominal, covered, colour = vlab, shape = factor(h))) + geom_abline(colour = INK2, linewidth = 0.4) +
  geom_point(size = 2, position = position_dodge(width = 0.02)) + facet_wrap(~ mlab, nrow = 1) +
  scale_colour_manual(values = c(BLUE, ORANGE), name = NULL) + scale_shape_manual(values = c(16, 17, 15), name = "weeks ahead") +
  scale_x_continuous(breaks = c(0.5, 0.8, 0.95), labels = c("50%", "80%", "95%")) + scale_y_continuous(labels = function(v) paste0(round(100 * v), "%")) +
  labs(x = "what the forecast range promises", y = "share of outcomes inside the range", title = "Do the forecast ranges get more honest when the spread varies by state?")
g <- function(v, m, hh) cover[version == v & model == m & h == hh, in80]
cap <- sprintf(paste(
  "For honest forecasts the dots sit on the grey line. Blue is the original model, which uses one spread for all states; orange is the rerun, in which each state has its own spread, pulled towards the average (%d forecast dates, 45 states).",
  "Two weeks ahead, the 80 percent ranges of the sewage model contained %d percent of outcomes before and %d percent after; for the hospital-only model %d and %d percent.",
  "The sewage gain (error ratio with sewage over hospital-only, two weeks ahead) is %.3f before and %.3f after."),
  both[h == 2, uniqueN(origin)], round(100 * g("v1", "WR", 2)), round(100 * g("v2", "WR", 2)), round(100 * g("v1", "A", 2)), round(100 * g("v2", "A", 2)),
  rel[what == "WR / A, v1" & h == 2, rel], rel[what == "WR / A, v2" & h == 2, rel])
p <- p + labs(caption = wrap(cap, 150)) + theme(plot.caption = element_text(hjust = 0, size = 8.5, colour = INK2, lineheight = 1.2))
ggsave("stage2/figures/35_calibration_rerun.png", p, width = 9, height = 5, dpi = 130, bg = "white")
source("scripts/lib_paperfig.R"); paper_save("35_calibration_rerun.png", p, 9, 5)
old <- readLines("stage2/FIGURES.md")
cut_at <- grep("^## 35", old)
keep <- if (length(cut_at)) old[seq_len(cut_at[1] - 1L)] else old
writeLines(c(keep, "## 35_calibration_rerun.png", "", cap, ""), "stage2/FIGURES.md")
cat("wrote 35_calibration_rerun.png\n")
