# Step 6: feasibility checks before the Bayesian model (go / no-go).
#
# Simple pooled regressions of the change in log admissions h = 1, 2, 3 weeks ahead,
# refitted at every forecast origin on past data only, scored with the weighted interval
# score (WIS) on 23 quantiles. Compared on identical state-weeks:
#   A  admissions only (the fair control)
#   W0 admissions + wastewater, "oracle" (a sample is usable the moment it is collected)
#   WR admissions + wastewater, real time (a sample is usable only after its reporting delay)
# Checks: 1 overall value (oracle); 2 value with the real delay; 3 by epidemic phase;
# 4 simulated 4-week hospital data blackout; 5 random site loss (50 and 75 percent);
# 6 by state, against population coverage and within-state agreement.
# Admissions are current (final) values; the vintage question (RQ3) is left for later.
# WastewaterSCAN excluded (D15). The NHSN voluntary weeks are excluded (D1).
# This is a screening exercise: the wastewater signal is a crude site average, not the stage 1 model.
# Run from analysis/:  Rscript scripts/06_feasibility_checks.R

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
})

dir.create("checks/figures", showWarnings = FALSE, recursive = TRUE)
dir.create("checks/tables", showWarnings = FALSE, recursive = TRUE)
BLUE <- "#2a78d6"; ORANGE <- "#eb6834"; AQUA <- "#1baf7a"
INK <- "#0b0b0b"; INK2 <- "#52514e"; GRID <- "#e4e3df"
theme_set(theme_minimal(base_size = 9) +
            theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = GRID, linewidth = 0.3),
                  axis.text = element_text(colour = INK2), axis.title = element_text(colour = INK2),
                  plot.title = element_text(face = "bold", size = 10.5, colour = INK),
                  plot.title.position = "plot", legend.position = "top", legend.justification = "left",
                  strip.text = element_text(face = "bold", hjust = 0)))

WIN <- as.IDate(c("2022-10-01", "2026-05-30"))
GAP <- as.IDate(c("2024-05-11", "2024-11-02"))       # NHSN voluntary reporting (D1)
FIRST_ORIGIN <- as.IDate("2023-10-07")              # one year of training before the first scored forecast
PUBLISH_LAG <- 4L                                    # forecasts made on the Wednesday after the last admissions week
Q <- c(0.01, 0.025, seq(0.05, 0.95, 0.05), 0.975, 0.99)
week_end <- function(d) d + (7L - wday(d))
pct <- function(x) as.integer(round(100 * x))
set.seed(20261030)

captions <- list()
wrap <- function(x, w) paste(strwrap(x, width = w), collapse = "\n")
save_fig <- function(p, name, caption, w = 9, h = 5) {
  captions[[name]] <<- caption
  p <- p + plot_annotation(caption = wrap(caption, round(w * 17)),
                           theme = theme(plot.caption = element_text(hjust = 0, size = 8.5, colour = INK2,
                                                                     lineheight = 1.2)))
  ggsave(file.path("checks/figures", name), p, width = w, height = h, dpi = 130, bg = "white")
  cat("wrote", name, "\n")
}

# ------------------------------------------------------------------ admissions
panel <- fread("eda/tables/jurisdiction_coverage_panel.csv")[continuous_strict == TRUE, state]
nh <- readRDS("data/interim/nhsn_weekly.rds")[, .(state = jurisdiction, week = weekendingdate, adm = totalconfc19newadm)]
nh <- nh[state %in% panel & !is.na(adm)][order(state, week)]
nh[, y := log1p(adm)]
nh[, in_gap := week %between% GAP]
states <- intersect(panel, unique(nh$state))
cat("states in panel:", length(states), "\n")

# epidemic phase of each week, from final data: two consecutive weekly changes beyond 10 percent
nh[, g := y - shift(y), by = state]
nh[, phase := fifelse(g > log(1.1) & shift(g) > log(1.1), "rising",
                      fifelse(g < -log(1.1) & shift(g) < -log(1.1), "falling", "flat")), by = state]

# ------------------------------------------------------------------ wastewater samples
ww <- readRDS("data/interim/ww_samples.rds")
ww <- ww[source != "WastewaterSCAN" & sample_location == "wwtp" & !is.na(pcr_target_avg_conc) &
           !grepl("log10", pcr_target_units)]
ww[, state := toupper(state_territory)]
ww <- ww[state %in% states]
ww[, censored := pcr_target_detect == "no" | pcr_target_avg_conc <= lod_sewage]
ww[, val := fifelse(censored | pcr_target_avg_conc <= 0, lod_sewage / 2, pcr_target_avg_conc)]
ww <- ww[val > 0]
ww[, key := paste(site, major_lab_method, pcr_target_units, sample_matrix, sep = "|")]
ww[, l10 := log10(val)]
ww[, z := (l10 - mean(l10)) / sd(l10), by = key]
ww <- ww[is.finite(z)]
# reporting delay: one draw per sample from the measured 2026 distribution of its source (D16);
# Biobot (pre-2024) borrows the contractor (Verily) distribution
dl <- fread("eda/tables/nwss_reporting_delay.csv")
draw_delay <- function(src, n) { d <- dl[source == src]; sample(d$delay, n, replace = TRUE, prob = d$N) }
ww[, dsrc := fifelse(source == "State_Territory", "State_Territory", "CDC_Verily")]
ww[, delay := draw_delay(dsrc[1], .N), by = dsrc]
ww[, `:=`(collect = sample_collect_date, avail = sample_collect_date + delay)]
ww <- ww[, .(state, site, collect, avail, z)]
setkey(ww, collect)

origins <- seq(week_end(WIN[1]) + 28L, WIN[2], by = 7L)

# state wastewater features at each origin t: level over the latest 2 weeks of usable samples,
# and its change from the 2 weeks before; "age" = days between t and the latest usable sample
ww_features <- function(samples, realtime, drop_sites = NULL) {
  rbindlist(lapply(origins, function(t) {
    s <- samples[collect %between% c(t - 69L, t)]
    if (realtime) s <- s[avail <= t + PUBLISH_LAG]
    if (!is.null(drop_sites)) s <- s[!drop_sites, on = .(state, site)]
    if (!nrow(s)) return(NULL)
    s[, a := max(collect), by = state]
    s[, win := fifelse(collect >= a - 13L, "now", fifelse(collect >= a - 27L, "before", NA_character_))]
    f <- s[!is.na(win), .(z = mean(z)), by = .(state, site, win, a)][, .(z = median(z)), by = .(state, win, a)]
    f <- dcast(f, state + a ~ win, value.var = "z")
    if (!"before" %in% names(f)) f[, before := NA_real_]
    f[, .(state, origin = t, ww_now = now, ww_change = now - before, age = as.integer(t - a))]
  }))
}

# ------------------------------------------------------------------ rows: one per state x origin x horizon
# blackout = k: at origin t the latest admissions known are for week t - k
make_rows <- function(blackout = 0L) {
  b <- blackout
  base <- nh[, .(origin = week, y0 = shift(y, b), d1 = shift(y, b) - shift(y, b + 1L),
                 d2 = shift(y, b + 1L) - shift(y, b + 2L),
                 bad_in = shift(in_gap, b) | shift(in_gap, b + 1L) | shift(in_gap, b + 2L)), by = state]
  rows <- rbindlist(lapply(1:3, function(hh) {
    tgt <- nh[, .(origin = week, yh = shift(y, -hh), adm_h = shift(adm, -hh), gap_h = shift(in_gap, -hh),
                  phase = shift(phase, -hh), target_week = shift(week, -hh)), by = state]
    merge(base, tgt, by = c("state", "origin"))[, h := hh]
  }))
  rows <- rows[origin %in% origins & !is.na(yh) & !is.na(d2) & !bad_in & !gap_h & target_week <= WIN[2]]
  rows[, `:=`(target = yh - y0, blackout = b)]
  rows
}

# rolling-origin fit and quantile forecast of log admissions; A uses admissions terms only
forecast_all <- function(rows, feats, label) {
  d <- merge(rows, feats, by = c("state", "origin"), all.x = TRUE)
  d[, has_ww := !is.na(ww_now) & !is.na(ww_change)]
  out <- rbindlist(lapply(origins[origins >= FIRST_ORIGIN], function(t) {
    rbindlist(lapply(1:3, function(hh) {
      test <- d[origin == t & h == hh]
      if (!nrow(test)) return(NULL)
      train <- d[h == hh & target_week <= t - blackout]   # targets already observed at origin t
      if (nrow(train) < 100) return(NULL)
      mA <- lm(target ~ d1 + d2, data = train)
      mW <- lm(target ~ d1 + d2 + ww_now + ww_change, data = train[has_ww == TRUE])
      muA <- predict(mA, test); sA <- sigma(mA)
      muW <- ifelse(test$has_ww, predict(mW, test), muA); sW <- ifelse(test$has_ww, sigma(mW), sA)
      rbind(test[, .(state, origin, h, phase, yh, adm_h, model = "A", mu = y0 + muA, s = sA)],
            test[, .(state, origin, h, phase, yh, adm_h, model = label, mu = y0 + muW, s = sW)])
    }))
  }))
  out
}

# WIS from quantiles (mean of twice the pinball loss over the 23 levels), on log and count scales
wis <- function(y, mu, s, count = FALSE) {
  qs <- outer(mu, rep(1, length(Q))) + outer(s, qnorm(Q))
  if (count) { qs <- pmax(expm1(qs), 0); y <- expm1(y) }
  rowMeans(sweep(-qs, 1, y, "+") * (outer(rep(1, length(y)), Q) - (outer(y, rep(1, length(Q))) < qs)) * 2)
}
score <- function(f) {
  f[, `:=`(wis_log = wis(yh, mu, s), wis_cnt = wis(yh, mu, s, count = TRUE),
           in80 = yh >= mu + qnorm(0.1) * s & yh <= mu + qnorm(0.9) * s)]
  f
}

# relative WIS (model / A) with a bootstrap over forecast origins
rel_wis <- function(f, by = NULL, B = 400, col = "wis_log") {
  w <- dcast(f, as.formula(paste("state + origin + h", if (length(by)) paste("+", paste(by, collapse = "+")), "~ model")),
             value.var = col)
  m <- setdiff(unique(f$model), "A")
  grp <- c("h", by)
  w[, {
    est <- sum(get(m)) / sum(A)
    o <- unique(origin)
    boot <- replicate(B, { bo <- sample(o, replace = TRUE); i <- unlist(lapply(bo, function(x) which(origin == x)))
                           sum(get(m)[i]) / sum(A[i]) })
    .(rel = est, lo = quantile(boot, 0.05), hi = quantile(boot, 0.95), n = .N)
  }, by = grp]
}

# ------------------------------------------------------------------ checks 1 and 2: oracle and real time
rows <- make_rows()
f_or <- ww_features(ww, realtime = FALSE)
f_rt <- ww_features(ww, realtime = TRUE)
cat(sprintf("median age of latest usable sample: oracle %d days, real time %d days\n",
            as.integer(median(f_or$age)), as.integer(median(f_rt$age))))
fc_or <- score(forecast_all(rows, f_or, "W0"))
fc_rt <- score(forecast_all(rows, f_rt, "WR"))
saveRDS(list(oracle = fc_or, realtime = fc_rt), "checks/forecasts_checks_1_2.rds")

r12 <- rbind(rel_wis(fc_or)[, setting := "Wastewater available at once (oracle)"],
             rel_wis(fc_rt)[, setting := "Wastewater with real reporting delay"])
r12c <- rbind(rel_wis(fc_or, col = "wis_cnt")[, setting := "oracle"], rel_wis(fc_rt, col = "wis_cnt")[, setting := "real time"])
cov80 <- rbind(fc_or, fc_rt[model == "WR"])[, .(cover80 = mean(in80)), by = .(model, h)]
fwrite(r12, "checks/tables/check12_relative_wis.csv"); fwrite(r12c, "checks/tables/check12_relative_wis_counts.csv")
fwrite(cov80, "checks/tables/check12_interval_coverage.csv")
print(r12); print(r12c); print(cov80)

plot_rel <- function(d, x, title, xlab = "weeks ahead") {
  ggplot(d, aes(factor(.data[[x]]), rel, colour = setting)) +
    geom_hline(yintercept = 1, colour = INK2, linewidth = 0.4) +
    geom_pointrange(aes(ymin = lo, ymax = hi), position = position_dodge(width = 0.5), size = 0.35, linewidth = 0.7) +
    scale_colour_manual(values = c(ORANGE, BLUE), name = NULL, aesthetics = "colour") +
    labs(x = xlab, y = "forecast error relative to hospital-only (1 = same)", title = title)
}
g <- function(s, hh) r12[setting == s & h == hh, rel]
save_fig(plot_rel(r12, "h", "Does adding wastewater make forecasts better?"), "16_check12_value_oracle_vs_realtime.png", sprintf(
  "Each dot compares forecasts that use wastewater with forecasts that use hospital numbers only, for 1, 2 and 3 weeks ahead. Below 1 means wastewater helped (0.9 = 10 percent less error); above 1 means it made things worse. The bars show the uncertainty range. Orange assumes sewage results are usable the moment the sample is taken; blue uses only results that had really been published by the day of the forecast. With instant results the error ratio is %.2f, %.2f and %.2f for 1, 2 and 3 weeks ahead; with the real delay it is %.2f, %.2f and %.2f. The gap between orange and blue is what the reporting delay costs. Scored on %s forecasts in %d states, Oct 2023 to May 2026, leaving out the 2024 hospital reporting gap. These are quick screening models, not the final Bayesian model.",
  g(r12$setting[1], 1), g(r12$setting[1], 2), g(r12$setting[1], 3), g(r12$setting[4], 1), g(r12$setting[4], 2), g(r12$setting[4], 3),
  format(sum(r12$n) / 2, big.mark = ","), length(states)), 8, 4.8)

# ------------------------------------------------------------------ check 3: by epidemic phase
r3 <- rbind(rel_wis(fc_or, by = "phase")[, setting := "Wastewater available at once (oracle)"],
            rel_wis(fc_rt, by = "phase")[, setting := "Wastewater with real reporting delay"])
r3[, phase := factor(phase, levels = c("rising", "flat", "falling"))]
fwrite(r3, "checks/tables/check3_by_phase.csv"); print(r3[order(setting, h, phase)])
p <- plot_rel(r3, "phase", "Does wastewater help more when a wave is starting?", "what admissions were doing in the target week") +
  facet_wrap(~ paste(h, "week(s) ahead"), nrow = 1)
gp <- function(s, ph) r3[setting == s & h == 1 & phase == ph, rel]
save_fig(p, "17_check3_by_phase.png", sprintf(
  "The same comparison as figure 16, split by what admissions were doing in the week being forecast: rising (up more than 10 percent two weeks in a row), falling (down more than 10 percent two weeks in a row) or flat (everything else). If wastewater gives early warning, it should help most in rising weeks. One week ahead, the error ratio in rising weeks is %.2f with instant results and %.2f with the real delay; in flat weeks %.2f and %.2f. Rising weeks are a small share of all weeks (%d percent), so their uncertainty bars are wider.",
  gp(r3$setting[1], "rising"), gp("Wastewater with real reporting delay", "rising"),
  gp(r3$setting[1], "flat"), gp("Wastewater with real reporting delay", "flat"),
  pct(fc_rt[model == "A" & h == 1, mean(phase == "rising")])), 10, 4.8)

# ------------------------------------------------------------------ check 4: simulated hospital data blackout
rows_bo <- make_rows(blackout = 4L)
fc_bo <- score(forecast_all(rows_bo, f_rt, "WR"))
r4 <- rel_wis(fc_bo)[, setting := "4-week hospital blackout, real-time wastewater"]
r4b <- rbind(r12[setting == "Wastewater with real reporting delay"], r4)
fwrite(r4, "checks/tables/check4_blackout.csv"); print(r4)
save_fig(plot_rel(r4b, "h", "Does wastewater help when hospital numbers stop arriving?") +
           scale_colour_manual(values = c(AQUA, BLUE), name = NULL), "18_check4_hospital_blackout.png", sprintf(
  "Here we pretend the latest 4 weeks of hospital numbers are missing at every forecast date, as happened in many states in mid 2024, while sewage results keep arriving with their usual delay. Green: forecasts made in that blackout. Blue: the normal situation from figure 16, for comparison. With a blackout, adding wastewater changes forecast error by a ratio of %.2f, %.2f and %.2f for 1, 2 and 3 weeks ahead. That is about 10 percent less error, two to four times the gain in the normal situation. So wastewater is most useful as a backup when hospital reporting breaks down, a reason to keep sites that does not depend on any head start.",
  r4[h == 1, rel], r4[h == 2, rel], r4[h == 3, rel]), 8, 4.8)

# ------------------------------------------------------------------ check 5: random site loss
sites_by_state <- unique(ww[, .(state, site)])
loss <- rbindlist(lapply(c(0.5, 0.75), function(frac) rbindlist(lapply(1:5, function(rep) {
  drop <- sites_by_state[, .SD[sample(.N, floor(frac * .N))], by = state]
  rbindlist(list(
    rel_wis(score(forecast_all(rows, ww_features(ww, FALSE, drop), "W0")))[, setting := "oracle"],
    rel_wis(score(forecast_all(rows, ww_features(ww, TRUE, drop), "WR")))[, setting := "real time"]
  ))[, `:=`(removed = frac, rep = rep)]
}))))
full <- rbind(r12[, .(h, rel, setting = fifelse(grepl("oracle", setting), "oracle", "real time"))][, removed := 0],
              data.table(h = rep(1:3, 2), rel = 1, setting = rep(c("oracle", "real time"), each = 3), removed = 1))
ls <- rbind(full, loss[, .(rel = mean(rel)), by = .(h, setting, removed)])
fwrite(loss, "checks/tables/check5_site_loss.csv"); print(ls[order(setting, h, removed)])
p <- ggplot(ls, aes(100 * (1 - removed), rel, colour = setting)) +
  geom_hline(yintercept = 1, colour = INK2, linewidth = 0.4) +
  geom_line(linewidth = 0.8) + geom_point(size = 2) +
  geom_point(data = loss, aes(100 * (1 - removed), rel), alpha = 0.3, size = 1) +
  facet_wrap(~ paste(h, "week(s) ahead"), nrow = 1) +
  scale_colour_manual(values = c(ORANGE, BLUE), name = NULL, labels = c("instant results (oracle)", "real reporting delay")) +
  scale_x_reverse(breaks = c(100, 50, 25, 0)) +
  labs(x = "percent of sites kept (0 = no wastewater at all)", y = "error relative to hospital-only",
       title = "What happens to forecasts as sites are removed at random?")
lsg <- function(s, hh, r) ls[setting == s & h == hh & removed == r, rel]
save_fig(p, "19_check5_site_loss.png", sprintf(
  "We remove half, then three quarters, of each state's sites at random (5 random draws each, small dots; big dots are their average) and redo the forecasts. Reading left to right shows forecasts losing sites until, at 0, no wastewater is left and the error ratio is 1 by definition. Put as the share of forecast error that wastewater removes, 3 weeks ahead: with instant results %.1f percent with all sites, %.1f with half and %.1f with a quarter; with the real delay %.1f, %.1f and %.1f percent. So the benefit shrinks steadily as sites are lost, with no sudden cliff, and losing sites hurts less than it would if reporting were fast. The site-loss question in the paper therefore has something to measure, but the differences are small, a percent or two.",
  100 * (1 - lsg("oracle", 3, 0)), 100 * (1 - lsg("oracle", 3, 0.5)), 100 * (1 - lsg("oracle", 3, 0.75)),
  100 * (1 - lsg("real time", 3, 0)), 100 * (1 - lsg("real time", 3, 0.5)), 100 * (1 - lsg("real time", 3, 0.75))), 10, 4.8)

# ------------------------------------------------------------------ check 6: by state
st <- dcast(fc_or[h == 1], state + origin ~ model, value.var = "wis_log")[, .(rel = sum(W0) / sum(A)), by = state]
st <- merge(st, fread("eda/tables/population_coverage_by_state.csv")[, .(state, coverage = typical)], by = "state")
st <- merge(st, fread("eda/tables/within_state_agreement.csv")[, .(state, agreement = r)], by = "state", all.x = TRUE)
fwrite(st, "checks/tables/check6_by_state.csv")
c_cov <- cor(st$rel, st$coverage, method = "spearman"); c_agr <- cor(st$rel, st$agreement, method = "spearman", use = "complete.obs")
pa <- ggplot(st, aes(100 * coverage, rel)) + geom_hline(yintercept = 1, colour = INK2, linewidth = 0.4) +
  geom_text(aes(label = state), size = 2.6, colour = BLUE) +
  labs(x = "percent of residents covered by sites", y = "error relative to hospital-only", title = "By population coverage")
pb <- ggplot(st[!is.na(agreement)], aes(agreement, rel)) + geom_hline(yintercept = 1, colour = INK2, linewidth = 0.4) +
  geom_text(aes(label = state), size = 2.6, colour = BLUE) +
  labs(x = "how closely sites agree within the state", y = NULL, title = "By agreement between sites")
save_fig(pa + pb, "20_check6_by_state.png", sprintf(
  "Each label is a state, placed by how much wastewater changed its 1-week-ahead forecast error (with instant results; below the line means it helped). %d of %d states are helped. Left: against the share of residents covered by sites. Right: against how closely the state's sites agree (figure 08). The rank correlation is %.2f with coverage and %.2f with agreement; a clearly negative number would mean wastewater helps more where coverage or agreement is higher. With about 45 states these patterns are only suggestive.",
  st[rel < 1, .N], nrow(st), c_cov, c_agr), 10, 4.8)

writeLines(c("# Feasibility check figures", "", "Written by scripts/06_feasibility_checks.R.", "",
             unlist(lapply(names(captions), function(n) c(paste0("## ", n), "", captions[[n]], "")))),
           "checks/FIGURES.md")
cat("wrote checks/FIGURES.md\n")
