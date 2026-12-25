# Step 11 (M2 check-in): what the rolling stage 1 fits show. Light, runs on the laptop.
# Run from analysis/:  Rscript scripts/11_stage1_rolling_report.R
# Reads stage1/rolling/<mode>/<state>.rds. Writes figures 22 to 23 with captions,
# stage1/rolling_signal.csv (the signal as known on each forecast day) and stage1/tables/.

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
})
source("scripts/lib_stage1.R")

dir.create("stage1/figures", showWarnings = FALSE, recursive = TRUE)
dir.create("stage1/tables", showWarnings = FALSE, recursive = TRUE)
BLUE <- "#2a78d6"; ORANGE <- "#eb6834"; INK <- "#0b0b0b"; INK2 <- "#52514e"; GRID <- "#e4e3df"
theme_set(theme_minimal(base_size = 9) +
            theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = GRID, linewidth = 0.3),
                  axis.text = element_text(colour = INK2), axis.title = element_text(colour = INK2),
                  plot.title = element_text(face = "bold", size = 10.5, colour = INK), plot.title.position = "plot",
                  legend.position = "top", legend.justification = "left", strip.text = element_text(face = "bold", hjust = 0)))
wrap <- function(x, w) paste(strwrap(x, width = w), collapse = "\n")
fig_file <- "stage1/FIGURES.md"
captions <- list()
save_fig <- function(p, name, caption, w = 10, h = 7) {
  captions[[name]] <<- caption
  p <- p + plot_annotation(caption = wrap(caption, round(w * 17)),
                           theme = theme(plot.caption = element_text(hjust = 0, size = 8.5, colour = INK2, lineheight = 1.2)))
  ggsave(file.path("stage1/figures", name), p, width = w, height = h, dpi = 130, bg = "white")
  cat("wrote", name, "\n")
}

read_mode <- function(m) {
  f <- list.files(file.path("stage1/rolling", m), full.names = TRUE)
  r <- lapply(f, readRDS); s <- sub("\\.rds$", "", basename(f))
  list(mu = rbindlist(lapply(seq_along(r), function(i) r[[i]]$mu[, `:=`(state = s[i], mode = m)])),
       diag = rbindlist(lapply(seq_along(r), function(i) r[[i]]$diag[, `:=`(state = s[i], mode = m)]), fill = TRUE))
}
rt <- read_mode("realtime"); or <- read_mode("oracle")
mu <- rbind(rt$mu, or$mu); diag <- rbind(rt$diag, or$diag, fill = TRUE)

# the signal as known on each forecast day: the estimate for the latest week (week = forecast date)
now <- mu[week == origin, .(state, mode, week, mean, sd, rhat)]
fwrite(now, "stage1/rolling_signal.csv")

nh <- readRDS("data/interim/nhsn_weekly.rds")[, .(state = jurisdiction, week = weekendingdate, adm = totalconfc19newadm)]
GAP <- as.IDate(c("2024-05-11", "2024-11-02"))
d <- merge(now, nh, by = c("state", "week"))[!(week %between% GAP) & !is.na(adm)]
d[, ladm := log1p(adm)]
setorder(d, state, mode, week)
# how well the signal's weekly changes match admissions' weekly changes, this week and next week
m <- d[, .(r_change = cor(diff(mean), diff(ladm)),
           r_change_next = cor(head(diff(mean), -1), tail(diff(ladm), -1)),
           jumpiness = sd(diff((mean - mean(mean)) / sd(mean)))), by = .(state, mode)]
fwrite(m, "stage1/tables/rolling_signal_by_state.csv")
conv <- diag[, .(fits = .N, flagged = sum(max_rhat_mu > 1.05), divergent = sum(divergences > 0),
                 median_seconds = median(seconds)), by = .(state, mode)]
fwrite(conv, "stage1/tables/rolling_convergence_by_state.csv")

# ---------------------------------------------------------------- figure 22: every state, 3 pages
zs <- function(x) (x - mean(x)) / sd(x)
pl <- rbind(d[mode == "realtime", .(week, series = "sewage signal, as known each forecast day", value = zs(mean)), by = state],
            d[mode == "realtime", .(week, series = "hospital admissions", value = zs(ladm)), by = state])
pl[, series := factor(series, levels = c("hospital admissions", "sewage signal, as known each forecast day"))]
states <- sort(unique(pl$state)); pages <- split(states, ceiling(seq_along(states) / 15))
mr <- m[mode == "realtime"]
for (i in seq_along(pages)) {
  s <- pages[[i]]
  p <- ggplot(pl[state %in% s], aes(week, value, colour = series)) + geom_line(linewidth = 0.45) +
    facet_wrap(~state, ncol = 3) + scale_colour_manual(values = c(INK, BLUE), name = NULL) +
    labs(x = NULL, y = "above or below the state's usual level",
         title = sprintf("The sewage signal as forecasters would have seen it, states %s to %s", s[1], tail(s, 1)))
  best <- mr[state %in% s][order(-r_change)]
  save_fig(p, sprintf("22%s_rolling_signal_states.png", letters[i]), sprintf(
    "Each panel is one state. Black is weekly COVID hospital admissions; blue is the Bayesian sewage signal for the latest week, re-estimated every week from Oct 2023 to May 2026 using only sewage results that had been published by the forecast day. Both are put on the same scale so the shapes can be compared. On this page the weekly ups and downs of the blue line match those of admissions best in %s (%.2f) and worst in %s (%.2f), on a scale where 1 is a perfect match. The 2024 hospital reporting gap is left out.",
    best$state[1], best$r_change[1], tail(best$state, 1), tail(best$r_change, 1)), 10, 10)
}

# ---------------------------------------------------------------- figure 23: what the reporting delay costs
w <- dcast(m, state ~ mode, value.var = "r_change")
w[, state := factor(state, levels = w[order(realtime), state])]
p <- ggplot(w) + geom_segment(aes(x = realtime, xend = oracle, y = state, yend = state), colour = GRID, linewidth = 1) +
  geom_point(aes(realtime, state, colour = "published results only (real time)"), size = 2) +
  geom_point(aes(oracle, state, colour = "every sample, the moment it is taken"), size = 2) +
  scale_colour_manual(values = c(ORANGE, BLUE), name = NULL) +
  labs(x = "match between weekly changes in the signal and in admissions", y = NULL,
       title = "The reporting delay weakens the signal in about two thirds of states")
save_fig(p, "23_rolling_signal_delay_cost.png", sprintf(
  "Each row is one state. The dots show how well the weekly ups and downs of the latest sewage signal match the ups and downs of hospital admissions (1 = perfect match). Orange uses every sample the moment it is collected; blue uses only results that had been published by the forecast day, as a forecaster really would. The typical state scores %.2f with instant results and %.2f with the real delay; the delay lowers the score in %d of %d states. In the other states the real-time signal does slightly better, possibly because the newest samples are few and noisy and the delay leaves them out. The real-time signal matches next week's admissions change less well than this week's (typical %.2f), so on its own it gives little head start.",
  median(w$oracle), median(w$realtime), w[, sum(realtime < oracle)], nrow(w), median(mr$r_change_next)), 9, 10)

# convergence summary for the notes
cat("\nconvergence (fits with max R-hat of the level above 1.05):\n")
print(conv[, .(fits = sum(fits), flagged = sum(flagged), divergent = sum(divergent)), by = mode])
print(conv[mode == "realtime"][order(-flagged)][1:8])
cat("\nmedian r_change by mode:\n"); print(m[, .(r_change = median(r_change), r_next = median(r_change_next), jumpiness = median(jumpiness)), by = mode])

old <- if (file.exists(fig_file)) readLines(fig_file) else "# Stage 1 figures"
keep <- old[seq_len(if (length(grep("^## 22", old))) grep("^## 22", old)[1] - 1L else length(old))]
writeLines(c(keep, unlist(lapply(names(captions), function(n) c(paste0("## ", n), "", captions[[n]], "")))), fig_file)
