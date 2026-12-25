# Step 2: first exploratory pass over the frozen data.
#
# Figures go to eda/figures/, tables to eda/tables/. Every figure carries a plain-words
# caption, built from the data, and the same captions are written to eda/FIGURES.md.
# The "crude state signal" (median over sites of within-site-and-method z-scored
# log concentration, non-detects at LOD/2) is for looking only, never a model input.
# Run from analysis/:  Rscript scripts/02_eda_overview.R

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
})

dir.create("eda/figures", showWarnings = FALSE, recursive = TRUE)
BLUE <- "#2a78d6"; ORANGE <- "#eb6834"; AQUA <- "#1baf7a"; YELLOW <- "#eda100"
INK <- "#0b0b0b"; INK2 <- "#52514e"; GRID <- "#e4e3df"
theme_set(theme_minimal(base_size = 9) +
            theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = GRID, linewidth = 0.3),
                  axis.text = element_text(colour = INK2), axis.title = element_text(colour = INK2),
                  plot.title = element_text(face = "bold", size = 10.5, colour = INK),
                  plot.caption = element_text(hjust = 0, size = 8.5, colour = INK2, lineheight = 1.2,
                                              margin = margin(t = 10)),
                  plot.caption.position = "plot", plot.title.position = "plot",
                  legend.position = "top", legend.justification = "left"))

WIN <- as.IDate(c("2022-10-01", "2026-05-30"))   # plan's study window
STATES <- c(state.abb, "DC")                     # 50 states + DC; territories left out of the figures
week_end <- function(d) d + (7L - wday(d))       # Saturday ending the Sun-Sat week, as NHSN
fmt_date <- function(d) format(d, "%b %Y")
win_band <- annotate("rect", xmin = WIN[1], xmax = WIN[2], ymin = -Inf, ymax = Inf, fill = GRID, alpha = 0.35)

captions <- list()
wrap <- function(x, w) paste(strwrap(x, width = w), collapse = "\n")
save_fig <- function(p, name, caption, w = 9, h = 6) {
  captions[[name]] <<- caption
  p <- p + plot_annotation(caption = wrap(caption, round(w * 17)),
                           theme = theme(plot.caption = element_text(hjust = 0, size = 8.5, colour = INK2,
                                                                     lineheight = 1.2)))
  ggsave(file.path("eda/figures", name), p, width = w, height = h, dpi = 130, bg = "white")
  cat("wrote", name, "\n")
}

# ------------------------------------------------------------------ load
ww <- readRDS("data/interim/ww_samples.rds")
ww <- ww[!is.na(pcr_target_avg_conc) & !grepl("log10", pcr_target_units)]
ww[, `:=`(state = toupper(state_territory), week = week_end(sample_collect_date),
          method_key = paste(site, major_lab_method, pcr_target_units, sep = "|"),
          censored = pcr_target_detect == "no" | pcr_target_avg_conc <= lod_sewage)]

nh <- readRDS("data/interim/nhsn_weekly.rds")
nh <- nh[, .(week = weekendingdate, state = jurisdiction, adm = totalconfc19newadm,
             pct_rep = totalconfc19newadmperchosprep)]
if (max(nh$pct_rep, na.rm = TRUE) <= 1.5) nh[, pct_rep := 100 * pct_rep]   # fraction in some vintages
states_nh <- nh[!grepl("^Region", state) & state != "USA"]
usa <- nh[state == "USA"][order(week)]
last_full <- max(ww$week) - 14L   # last two weeks are partial because of reporting lag

# ------------------------------------------------------------------ 1. network size
src <- ww[, .(sites = uniqueN(site)), by = .(week, source)]
tot <- ww[, .(sites = uniqueN(site), source = "All sources"), by = week]
med_sites <- tot[week %between% WIN, median(sites)]
biobot_end <- ww[source == "CDC_Biobot", max(week)]
verily_start <- ww[source == "CDC_Verily", min(week)]
src <- rbind(tot, src)
src[, source := factor(gsub("_", " ", source),
                       levels = c("All sources", "State Territory", "WastewaterSCAN", "CDC Verily", "CDC Biobot"))]
p1 <- ggplot(src, aes(week, sites, colour = source)) + win_band +
  geom_line(linewidth = 0.7) +
  scale_colour_manual(values = c(INK, BLUE, ORANGE, AQUA, YELLOW), name = NULL) +
  labs(x = NULL, y = "sites reporting", title = "How many sewage sampling sites report each week")
p2 <- ggplot(usa, aes(week, adm / 1000)) + win_band + geom_line(colour = BLUE, linewidth = 0.7) +
  labs(x = NULL, y = "thousands", title = "COVID-19 hospital admissions per week, whole US")
save_fig(p1 / p2 + plot_layout(heights = c(3, 2)), "01_network_size_and_national_admissions.png", sprintf(
  "Top: number of sewage sampling sites sending COVID results each week, split by who runs them. The grey band is the period this paper studies (Oct 2022 to May 2026). In that period about %s sites report in a typical week. Most sites are run by state health departments (blue). Biobot (yellow) was a CDC contractor until %s; Verily (green) took over from %s. The fall at the far right is results not yet sent in, not sites lost. Bottom: COVID hospital admissions in the whole country. The big waves were in 2021 and early 2022; since then each winter wave has been smaller.",
  format(round(med_sites, -1), big.mark = ","), fmt_date(biobot_end), fmt_date(verily_start)))

# ------------------------------------------------------------------ 2. coverage by state
weeks <- seq(week_end(WIN[1]), WIN[2], by = 7L)
grid <- ww[week %between% WIN, .(n = uniqueN(site)), by = .(state, week)]
grid <- grid[CJ(state = unique(grid$state), week = weeks), on = .(state, week)][is.na(n), n := 0L]

longest_zero_run <- function(n) { r <- rle(n == 0); if (any(r$values)) max(r$lengths[r$values]) else 0L }
panel <- grid[, .(weeks_with_zero_sites = sum(n == 0), longest_run_zero_weeks = longest_zero_run(n),
                  min_sites = min(n), median_sites = median(n), max_sites = max(n), weeks_lt3_sites = sum(n < 3)),
              by = state][order(-median_sites)]
panel[, `:=`(continuous_strict = weeks_with_zero_sites == 0,
             continuous_gap_le2 = longest_run_zero_weeks <= 2,
             ge3_sites_95pct_weeks = weeks_lt3_sites <= 0.05 * length(weeks))]
fwrite(panel, "eda/tables/jurisdiction_coverage_panel.csv")
cat(sprintf("\nwindow weeks %d; jurisdictions with any data %d\n", length(weeks), nrow(panel)))
cat("strictly continuous (>=1 site every week):", sum(panel$continuous_strict), "\n")
cat("continuous allowing gaps <=2 weeks:      ", sum(panel$continuous_gap_le2), "\n")
cat(">=3 sites in >=95% of weeks:              ", sum(panel$ge3_sites_95pct_weeks), "\n")
cat("not strictly continuous:", panel[!(continuous_strict), state], "\n")

ps <- panel[state %in% STATES]
ps[, state := factor(state, levels = rev(ps[order(-median_sites), state]))]
ps[, gaps := factor(fifelse(continuous_strict, "Data every week", "Some weeks with no data"),
                    levels = c("Data every week", "Some weeks with no data"))]
gap_states <- ps[gaps == "Some weeks with no data", as.character(state)]
p <- ggplot(ps, aes(y = state, colour = gaps)) +
  geom_segment(aes(x = min_sites, xend = max_sites, yend = state), linewidth = 0.6, alpha = 0.6) +
  geom_point(aes(x = median_sites), size = 2.2) +
  scale_x_continuous(trans = scales::pseudo_log_trans(base = 10), breaks = c(0, 1, 3, 10, 30, 100, 200)) +
  scale_colour_manual(values = c(BLUE, ORANGE), name = NULL) +
  labs(x = "sites reporting in a week (stretched scale so small numbers are visible)", y = NULL,
       title = "Sewage sampling sites per state, Oct 2022 to May 2026") +
  theme(axis.text.y = element_text(size = 7), panel.grid.major.y = element_blank())
save_fig(p, "02_sites_per_state.png", sprintf(
  "Each row is a state. The dot is the number of sites reporting in a typical week; the line runs from the fewest to the most in any week. Big states have many sites (New York about %d, California about %d); small states have only a handful. Orange states (%s) had at least one week with no site reporting at all, so their wastewater record has holes. Across all states and territories, %d have data in every single week of the study period and %d have at least 3 sites in almost every week. Territories are left out of this chart.",
  as.integer(ps[state == "NY", median_sites]), as.integer(ps[state == "CA", median_sites]),
  paste(gap_states, collapse = ", "), sum(panel$continuous_strict), sum(panel$ge3_sites_95pct_weeks)), 8, 9)

thin <- grid[state %in% STATES, .(`No site reporting` = sum(n == 0), `Only 1 or 2 sites` = sum(n %in% 1:2)), by = week]
thin <- melt(thin, id.vars = "week", variable.name = "level", value.name = "states")
peak_thin <- thin[, .(s = sum(states)), by = week][which.max(s)]
p <- ggplot(thin, aes(week, states, colour = level)) +
  geom_vline(xintercept = biobot_end, linetype = "dashed", colour = INK2, linewidth = 0.4) +
  annotate("text", x = biobot_end, y = Inf, label = "Biobot contract ends ", hjust = 1, vjust = 1.5,
           size = 3, colour = INK2) +
  geom_step(linewidth = 0.7) +
  scale_colour_manual(values = c(ORANGE, BLUE), name = NULL) +
  scale_y_continuous(breaks = 0:20) +
  labs(x = NULL, y = "number of states", title = "How many states had thin wastewater coverage each week")
save_fig(p, "02b_states_with_thin_coverage.png", sprintf(
  "Each week, we count the states with no site reporting (orange) and with only 1 or 2 sites (blue). Few sites means a state's wastewater signal rests on very little information. Thin coverage jumps when CDC's Biobot contract ended (%s): several smaller states lost most of their sites at once. The worst week (%s) had %d states with 2 sites or fewer. This kind of real, contract-driven loss is exactly what the paper's site-removal experiments imitate. Only the 50 states and DC are counted.",
  fmt_date(biobot_end), format(peak_thin$week, "%d %b %Y"), peak_thin$s), 9, 4.5)

# ------------------------------------------------------------------ 3. NHSN reporting quality
rep <- states_nh[week %between% WIN & state %in% STATES & !is.na(pct_rep)]
band <- rep[, .(med = median(pct_rep), lo = quantile(pct_rep, 0.1), hi = quantile(pct_rep, 0.9)), by = week]
gap <- band[med < 80]
cat("\nweeks with typical state <80% reporting:", format(min(gap$week)), "to", format(max(gap$week)), "\n")
p <- ggplot(band, aes(week)) +
  annotate("rect", xmin = min(gap$week), xmax = max(gap$week), ymin = -Inf, ymax = Inf, fill = ORANGE, alpha = 0.12) +
  annotate("text", x = min(gap$week), y = 8, label = " reporting voluntary", hjust = 0, size = 3, colour = INK2) +
  geom_ribbon(aes(ymin = lo, ymax = hi), fill = BLUE, alpha = 0.18) +
  geom_line(aes(y = med), colour = BLUE, linewidth = 0.8) +
  scale_y_continuous(limits = c(0, 100), breaks = seq(0, 100, 20)) +
  labs(x = NULL, y = "percent of hospitals reporting",
       title = "Share of each state's hospitals that reported COVID-19 admissions")
save_fig(p, "03_nhsn_percent_reporting.png", sprintf(
  "Hospitals send CDC their weekly COVID admission counts. The line is the typical state and the shaded band covers most states (the middle 80 percent). Outside one period, nearly all hospitals report. From %s to %s (orange) reporting was voluntary, and in the typical state only about %d percent of hospitals reported (one week fell as low as %d percent). Admission counts from those weeks are undercounts and cannot be used as they are; we will leave those weeks out of scoring or treat them separately. Only the 50 states and DC are shown.",
  format(min(gap$week), "%B %Y"), format(max(gap$week), "%B %Y"), as.integer(round(median(gap$med))),
  as.integer(round(min(gap$med)))), 9, 4.5)

# ------------------------------------------------------------------ 4. measurement quality over time
mq <- ww[week <= last_full, .(censored = 100 * mean(censored), samples_per_site = uniqueN(sample_id) / uniqueN(site),
                              methods = as.numeric(uniqueN(major_lab_method))), by = week]
mqw <- mq[week %between% WIN]
mql <- melt(mq, id.vars = "week")
mql[, variable := factor(variable, labels = c("Share of samples with too little virus to measure (percent)",
                                              "Samples sent per site per week",
                                              "Number of different lab methods in use"))]
p <- ggplot(mql, aes(week, value)) + win_band + geom_line(colour = BLUE, linewidth = 0.6) +
  facet_wrap(~variable, ncol = 1, scales = "free_y") + labs(x = NULL, y = NULL,
                                                            title = "Quality of the sewage measurements over time") +
  theme(strip.text = element_text(face = "bold", hjust = 0))
save_fig(p, "04_measurement_quality_over_time.png", sprintf(
  "Top: share of samples where the virus was below what the lab can measure. In the study period this ranged from %d to %d percent of samples in a week, higher when COVID was low. These are not zeros, only 'less than a known small amount', and the model has to treat them that way. Middle: a site usually sends about %.1f samples a week. Bottom: %d to %d different lab methods are in use at any time. Results from different methods are on different scales, so readings can only be compared within a site and method, never across them.",
  as.integer(round(min(mqw$censored))), as.integer(round(max(mqw$censored))), median(mqw$samples_per_site),
  as.integer(min(mqw$methods)), as.integer(max(mqw$methods))), 9, 6.5)

# ------------------------------------------------------------------ 5. crude state signal vs admissions
w <- ww[sample_location == "wwtp"]
w[, val := fifelse(censored | pcr_target_avg_conc <= 0, lod_sewage / 2, pcr_target_avg_conc)]
w <- w[val > 0]
w[, lv := log(val)]
w[, z := (lv - mean(lv)) / sd(lv), by = method_key]
sig <- w[, .(z = mean(z)), by = .(state, site, week)][, .(ww = median(z, na.rm = TRUE)), by = .(state, week)]
both <- merge(sig, states_nh, by = c("state", "week"))[week %between% WIN][order(state, week)]
both[, ladm := log1p(adm)]
saveRDS(both, "data/interim/crude_state_week.rds")

zs <- function(x) (x - mean(x, na.rm = TRUE)) / sd(x, na.rm = TRUE)
ex <- both[state %in% c("CA", "NY", "TX", "MN", "GA", "WA")]
ex <- ex[, .(week, `virus in sewage` = zs(ww), `hospital admissions` = zs(ladm)), by = state]
ex <- melt(ex, id.vars = c("state", "week"), variable.name = "series")
ex[, label := paste0(state, " (about ", round(panel[match(ex$state, panel$state), median_sites]), " sites)")]
p <- ggplot(ex, aes(week, value, colour = series)) + geom_line(linewidth = 0.6) +
  facet_wrap(~label, ncol = 2) + scale_colour_manual(values = c(ORANGE, BLUE), name = NULL) +
  labs(x = NULL, y = "above or below the state's usual level",
       title = "Virus in sewage and COVID-19 hospital admissions in six states") +
  theme(strip.text = element_text(face = "bold", hjust = 0))
save_fig(p, "05_example_states_signal_vs_admissions.png",
  "Each panel is one state. Orange is the amount of virus in the state's sewage (a rough figure combining its sites); blue is weekly COVID hospital admissions. Both are put on the same scale, so the side axis shows only whether a week was above or below that state's usual level, not counts. Where the two lines rise and fall together, sewage tracks hospital demand. California shows this well. In New York the sewage shows rises in 2024 and 2025 that hospitals barely show. The sharp blue dips in mid 2024 (Minnesota, Texas, Georgia) are not real falls in admissions: they are the hospital reporting gap from figure 03. So sewage follows hospital waves broadly, but not week by week. This rough signal is for looking only; the model will build a proper one.", 10, 7.8)

# ------------------------------------------------------------------ 6. crude lead/lag
shift_cor <- function(x, y, k) suppressWarnings(cor(shift(x, k), y, use = "complete.obs"))
cc <- both[, {
  full <- data.table(week = seq(min(week), max(week), by = 7L))
  d <- .SD[full, on = "week"]
  dw <- c(NA, diff(d$ww)); da <- c(NA, diff(d$ladm))   # differences remove the shared slow trend
  .(lag = -4:4,                                         # lag > 0: wastewater leads admissions
    r_level = sapply(-4:4, function(k) shift_cor(d$ww, d$ladm, k)),
    r_diff = sapply(-4:4, function(k) shift_cor(dw, da, k)))
}, by = state]
fwrite(cc, "eda/tables/crude_crosscorrelation_by_state.csv")
best <- cc[cc[, .I[which.max(r_diff)], by = state]$V1]
cat("\nbest lag (weeks wastewater leads, on differences):\n"); print(table(best$lag))

med <- cc[, .(r = median(r_diff, na.rm = TRUE)), by = lag]
pa <- ggplot(cc, aes(lag, r_diff, group = state)) + geom_vline(xintercept = 0, colour = INK2, linewidth = 0.3) +
  geom_line(colour = BLUE, alpha = 0.2, linewidth = 0.4) +
  geom_line(data = med, aes(lag, r, group = 1), colour = INK, linewidth = 1) +
  scale_x_continuous(breaks = -4:4) +
  labs(x = "weeks sewage is shifted (positive = sewage earlier)", y = "how closely weekly changes match",
       title = "Match at each shift (one line per state, black = typical)")
pb <- ggplot(best, aes(factor(lag, levels = -4:4))) + geom_bar(fill = BLUE, width = 0.7) +
  scale_x_discrete(drop = FALSE) +
  labs(x = "best shift (weeks)", y = "number of states", title = "Shift at which each state matches best")
save_fig(pa + pb, "06_crude_lead_lag.png", sprintf(
  "Does the sewage signal move before hospital admissions do? For each state we compare the week-to-week change in sewage with the week-to-week change in admissions, sliding the sewage series up to 4 weeks earlier or later. Left: higher means a closer match at that shift. Right: the shift where each state matches best. Most states match best with sewage %d week ahead (%d states) or in the same week (%d states), so any head start is short, about a week. Even the best matches are weak (typical value %.2f on a scale where 1 is a perfect match), which says weekly sewage readings are noisy. This is why the paper expects wastewater to help mainly at the start of waves, not every week.",
  1L, best[lag == 1, .N], best[lag == 0, .N], med[lag == 1, r]), 10, 4.6)

# ------------------------------------------------------------------ figure guide
guide <- c("# Figure guide", "", "Written by scripts/02_eda_overview.R; the numbers come from the 30 Oct 2026 data freeze.", "",
           unlist(lapply(names(captions), function(n) c(paste0("## ", n), "", captions[[n]], ""))))
writeLines(guide, "eda/FIGURES.md")
cat("wrote eda/FIGURES.md\n")
