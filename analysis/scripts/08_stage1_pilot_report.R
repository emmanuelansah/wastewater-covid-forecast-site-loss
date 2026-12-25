# Step 8: compare the stage 1 pilot fits (INLA, Stan) with the crude signal used in the checks.
# Light: reads stage1/pilot/*.rds; runs on the laptop in seconds.
# Run from analysis/:  Rscript scripts/08_stage1_pilot_report.R

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
})
source("scripts/lib_stage1.R")

dir.create("stage1/figures", showWarnings = FALSE, recursive = TRUE)
BLUE <- "#2a78d6"; ORANGE <- "#eb6834"; AQUA <- "#1baf7a"; INK <- "#0b0b0b"; INK2 <- "#52514e"; GRID <- "#e4e3df"
theme_set(theme_minimal(base_size = 9) +
            theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = GRID, linewidth = 0.3),
                  axis.text = element_text(colour = INK2), axis.title = element_text(colour = INK2),
                  plot.title = element_text(face = "bold", size = 10.5, colour = INK), plot.title.position = "plot",
                  legend.position = "top", legend.justification = "left", strip.text = element_text(face = "bold", hjust = 0)))
wrap <- function(x, w) paste(strwrap(x, width = w), collapse = "\n")
captions <- list()
save_fig <- function(p, name, caption, w = 10, h = 7) {
  captions[[name]] <<- caption
  p <- p + plot_annotation(caption = wrap(caption, round(w * 17)),
                           theme = theme(plot.caption = element_text(hjust = 0, size = 8.5, colour = INK2, lineheight = 1.2)))
  ggsave(file.path("stage1/figures", name), p, width = w, height = h, dpi = 130, bg = "white")
  cat("wrote", name, "\n")
}

files <- list.files("stage1/pilot", pattern = "\\.rds$", full.names = TRUE)
res <- lapply(files, readRDS)
mu <- rbindlist(lapply(res, function(r) r$mu[, .(state = r$state, engine = r$engine, week, mean, sd, q05, q95)]))

# crude signal, as in the feasibility checks (non-detects at LOD/2, z per site-method, median over sites)
ww <- readRDS("data/interim/ww_samples.rds")
crude <- rbindlist(lapply(unique(mu$state), function(st) {
  d <- prepare_state(ww, st)$d
  d[, v := fifelse(cens, y - log(2), y)][, z := (v - mean(v)) / sd(v), by = key_id]
  w <- d[is.finite(z), .(z = mean(z)), by = .(site, week)][, .(mean = median(z)), by = week]
  w[, .(state = st, engine = "crude", week = prepare_state(ww, st)$weeks[week], mean)]
}))
nh <- readRDS("data/interim/nhsn_weekly.rds")[, .(state = jurisdiction, week = weekendingdate, adm = totalconfc19newadm)]
GAP <- as.IDate(c("2024-05-11", "2024-11-02"))

all <- rbind(mu[, .(state, engine, week, mean)], crude)
all <- merge(all, nh, by = c("state", "week"))[!(week %between% GAP)]
all[, ladm := log1p(adm)]
# how well each signal tracks admissions, and how jumpy it is week to week (on a common z scale)
metrics <- all[order(week), {
  z <- (mean - mean(mean)) / sd(mean)
  .(r_level = cor(mean, ladm), r_lead1 = cor(head(mean, -1), tail(ladm, -1)),
    r_change = cor(diff(mean), diff(ladm)), jumpiness = sd(diff(z)))
}, by = .(state, engine)]
runs <- rbindlist(lapply(res, function(r) data.table(
  state = r$state, engine = r$engine, minutes = round(r$seconds / 60, 1), samples = r$n[["samples"]],
  censored_pct = round(100 * r$n[["censored"]] / r$n[["samples"]]), series = r$n[["series"]],
  divergences = if (!is.null(r$diagnostics$divergences)) r$diagnostics$divergences else NA,
  max_rhat = if (!is.null(r$diagnostics$max_rhat_mu)) round(r$diagnostics$max_rhat_mu, 3) else NA,
  a1 = if (r$engine == "stan") round(r$hyper[variable == "a1", mean], 3) else NA)))
summary_tab <- merge(runs, metrics, by = c("state", "engine"), all = TRUE)
fwrite(summary_tab, "stage1/pilot_summary.csv")
print(summary_tab)

# figure: the three signals and admissions, each standardised within state
zs <- function(x) (x - mean(x, na.rm = TRUE)) / sd(x, na.rm = TRUE)
pl <- rbind(all[, .(week, series = engine, value = zs(mean)), by = .(state, engine)][, engine := NULL],
            unique(all[, .(state, week, ladm)])[, .(week, series = "hospital admissions", value = zs(ladm)), by = state],
            use.names = TRUE)
pl[, series := factor(series, levels = c("hospital admissions", "crude", "inla", "stan"),
                      labels = c("hospital admissions", "rough signal (checks)", "Bayesian, INLA", "Bayesian, Stan"))]
p <- ggplot(pl, aes(week, value, colour = series, linewidth = series)) + geom_line() +
  facet_wrap(~state, ncol = 1) +
  scale_colour_manual(values = c(INK, "#b8b7b1", BLUE, ORANGE), name = NULL) +
  scale_linewidth_manual(values = c(0.5, 0.5, 0.8, 0.8), name = NULL) +
  labs(x = NULL, y = "above or below the state's usual level", title = "State virus level from the stage 1 models, five pilot states")
m <- function(e, col) metrics[engine == e, mean(get(col))]
save_fig(p, "21_stage1_pilot_signals.png", sprintf(
  "Each panel is one pilot state. Black is hospital admissions; grey is the rough sewage signal used in the feasibility checks; blue and orange are the new Bayesian virus levels, fitted with INLA and with Stan. Everything is put on the same scale so the shapes can be compared. Averaged over the states each method was run on (INLA: %s; Stan: %s), the week-to-week jumpiness (lower is smoother) is %.2f for the rough signal, %.2f for INLA and %.2f for Stan, and the match between weekly changes in the signal and weekly changes in admissions is %.2f, %.2f and %.2f. The 2024 hospital reporting gap is left out.",
  paste(sort(unique(mu[engine == "inla", state])), collapse = ", "), paste(sort(unique(mu[engine == "stan", state])), collapse = ", "),
  m("crude", "jumpiness"), m("inla", "jumpiness"), m("stan", "jumpiness"),
  m("crude", "r_change"), m("inla", "r_change"), m("stan", "r_change")), 10, 11)

writeLines(c("# Stage 1 figures", "", unlist(lapply(names(captions), function(n) c(paste0("## ", n), "", captions[[n]], "")))),
           "stage1/FIGURES.md")
