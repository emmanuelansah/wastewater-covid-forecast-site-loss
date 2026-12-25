# Step 19 (M6, RQ3, exploratory): does scoring on revised admissions flatter the forecasts?
# Light. Run from analysis/:  Rscript scripts/19_vintage_score.R
# Compares, on the same states, dates and horizons (Dec 2024 on), the script 18 forecasts (admissions as
# published at the time) with the script 13 forecasts (final admissions), both scored against final counts:
# WIS on log(1 + admissions), the WR against A relative WIS under each, 80 percent coverage, 90 percent
# bootstrap intervals over forecast dates. Writes stage2/tables/vintage_*.csv, figure 32 and its caption.

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
})
source(file.path(dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)))), "lib_boot.R"))   # block bootstrap (S2-D12)
set.seed(20261103)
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
score <- function(x) {
  qm <- as.matrix(x[, ..qcols])
  x[, .(state, origin, h, wis = wis_of(log1p(adm_h), log1p(qm)), in80 = adm_h >= q100 & adm_h <= q900)]
}
fc <- rbindlist(lapply(c("A", "WR"), function(m) rbindlist(lapply(1:3, function(hh) {
  f <- sprintf("stage2/vintage/%s_h%d.rds", m, hh)
  if (!file.exists(f)) return(NULL)
  v <- score(readRDS(f)$fc)
  o <- score(readRDS(sprintf("stage2/fc/%s_b0_h%d.rds", m, hh))$fc)
  merge(v, o, by = c("state", "origin", "h"), suffixes = c("_v", "_f"))[, model := m]
}))))
# keep rows present for both models, so every comparison uses the same rows
both <- fc[, .N, by = .(state, origin, h)][N == 2, .(state, origin, h)]
fc <- fc[both, on = .(state, origin, h)]

boot_by_date <- function(x, f, B = 1000) {
  o <- unique(x$origin); idx <- split(seq_len(nrow(x)), x$origin)
  b <- replicate(B, f(x[unlist(idx[as.character(resample_dates(o))])]))
  list(est = f(x), lo = quantile(b, 0.05, names = FALSE), hi = quantile(b, 0.95, names = FALSE), dates = length(o), n = nrow(x))
}
# H3, part 1: WIS with inputs as published, relative to WIS with final inputs (above 1 = final data flatter)
flatter <- fc[, as.data.table(boot_by_date(.SD, function(z) sum(z$wis_v) / sum(z$wis_f))), by = .(model, h)]
# H3, part 2: the wastewater gain (WR against A) under each kind of input
w <- merge(fc[model == "WR", .(state, origin, h, wr_v = wis_v, wr_f = wis_f)], fc[model == "A", .(state, origin, h, a_v = wis_v, a_f = wis_f)],
           by = c("state", "origin", "h"))
gain <- rbind(w[, as.data.table(boot_by_date(.SD, function(z) sum(z$wr_f) / sum(z$a_f))), by = h][, inputs := "final"],
              w[, as.data.table(boot_by_date(.SD, function(z) sum(z$wr_v) / sum(z$a_v))), by = h][, inputs := "as published"])
gain_diff <- w[, as.data.table(boot_by_date(.SD, function(z) sum(z$wr_v) / sum(z$a_v) - sum(z$wr_f) / sum(z$a_f))), by = h]
cover <- fc[, .(in80_final = mean(in80_f), in80_published = mean(in80_v), rows = .N), by = .(model, h)]
dir.create("stage2/tables", showWarnings = FALSE, recursive = TRUE)
fwrite(flatter, "stage2/tables/vintage_wis_ratio.csv"); fwrite(gain, "stage2/tables/vintage_relative_wis.csv")
fwrite(gain_diff, "stage2/tables/vintage_relative_wis_difference.csv"); fwrite(cover, "stage2/tables/vintage_coverage.csv")
print(flatter); print(gain); print(gain_diff); print(cover)

# ------------------------------------------------------------------ figure 32
lab_m <- c(A = "hospital-only", WR = "with sewage (real time)")
p1 <- ggplot(flatter[, mlab := lab_m[model]], aes(factor(h), est, colour = mlab)) + geom_hline(yintercept = 1, colour = INK2, linewidth = 0.4) +
  geom_pointrange(aes(ymin = lo, ymax = hi), position = position_dodge(width = 0.4), size = 0.4) +
  scale_colour_manual(values = setNames(c(INK2, BLUE), lab_m), name = NULL) +
  labs(x = "weeks ahead", y = "error with counts as first published,\nrelative to error with final counts", title = "Forecasts fitted on counts as first published")
p2 <- ggplot(gain, aes(factor(h), est, colour = inputs)) + geom_hline(yintercept = 1, colour = INK2, linewidth = 0.4) +
  geom_pointrange(aes(ymin = lo, ymax = hi), position = position_dodge(width = 0.4), size = 0.4) +
  scale_colour_manual(values = c(final = INK2, "as published" = ORANGE), name = "hospital counts:") +
  labs(x = "weeks ahead", y = "error with sewage, relative to hospital-only", title = "Does sewage help more with real-time counts?")
g <- function(tab, ...) { a <- list(...); r <- tab; for (k in names(a)) r <- r[get(k) == a[[k]]]; r$est }
cap <- sprintf(paste(
  "Exploratory check of RQ3 on %d to %d forecast dates (every second week) from December 2024 to May 2026, when past versions of the hospital counts exist.",
  "Left: forecast error when the models are fitted on hospital counts as they were first published (then revised), relative to the same models fitted on today's final counts; both are scored against final counts.",
  "A value above 1 means that using final counts, as most published evaluations do, makes the forecasts look better than they were. Two weeks ahead the ratio is %.2f for the hospital-only model and %.2f with sewage.",
  "Right: the sewage model's error relative to hospital-only, with final counts (grey) and with counts as published (orange): two weeks ahead %.3f and %.3f.",
  "Bars are 90 percent intervals from resampling forecast dates."),
  min(flatter$dates), max(flatter$dates), g(flatter, model = "A", h = 2), g(flatter, model = "WR", h = 2), g(gain, inputs = "final", h = 2), g(gain, inputs = "as published", h = 2))
p <- (p1 | p2) + plot_annotation(caption = wrap(cap, 175),
                                 theme = theme(plot.caption = element_text(hjust = 0, size = 8.5, colour = INK2, lineheight = 1.2)))
ggsave("stage2/figures/32_vintage_check.png", p, width = 10.5, height = 5, dpi = 130, bg = "white")
source("scripts/lib_paperfig.R"); paper_save("32_vintage_check.png", p, 10.5, 5)
old <- if (file.exists("stage2/FIGURES.md")) readLines("stage2/FIGURES.md") else c("# Stage 2 figures", "")
cut_at <- grep("^## 32", old)
keep <- if (length(cut_at)) old[seq_len(cut_at[1] - 1L)] else old
writeLines(c(keep, "## 32_vintage_check.png", "", cap, ""), "stage2/FIGURES.md")
cat("wrote 32_vintage_check.png\n")
