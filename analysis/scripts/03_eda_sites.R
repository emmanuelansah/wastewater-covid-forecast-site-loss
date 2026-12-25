# Step 3: second exploratory pass, at the level of individual sites.
#
# Questions: how noisy is each site, do sites in the same state agree, what does a
# change of lab method do to a site's readings, how often is each site below the
# detection limit (and why that rose in 2026), and what happened to the Biobot sites
# in Sept 2023. Figures 07 to 12 with plain captions; captions appended to eda/FIGURES.md.
# Descriptive only: non-detects are set to LOD/2 here for looking, never for modelling.
# Run from analysis/ after 01 and 02:  Rscript scripts/03_eda_sites.R

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
})

BLUE <- "#2a78d6"; ORANGE <- "#eb6834"; AQUA <- "#1baf7a"; YELLOW <- "#eda100"
INK <- "#0b0b0b"; INK2 <- "#52514e"; GRID <- "#e4e3df"
theme_set(theme_minimal(base_size = 9) +
            theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = GRID, linewidth = 0.3),
                  axis.text = element_text(colour = INK2), axis.title = element_text(colour = INK2),
                  plot.title = element_text(face = "bold", size = 10.5, colour = INK),
                  plot.title.position = "plot", legend.position = "top", legend.justification = "left"))

WIN <- as.IDate(c("2022-10-01", "2026-05-30"))
STATES <- c(state.abb, "DC")
week_end <- function(d) d + (7L - wday(d))
fmt_date <- function(d) format(d, "%b %Y")
pct <- function(x) as.integer(round(100 * x))

captions <- list()
wrap <- function(x, w) paste(strwrap(x, width = w), collapse = "\n")
save_fig <- function(p, name, caption, w = 9, h = 5) {
  captions[[name]] <<- caption
  p <- p + plot_annotation(caption = wrap(caption, round(w * 17)),
                           theme = theme(plot.caption = element_text(hjust = 0, size = 8.5, colour = INK2,
                                                                     lineheight = 1.2)))
  ggsave(file.path("eda/figures", name), p, width = w, height = h, dpi = 130, bg = "white")
  cat("wrote", name, "\n")
}

# ------------------------------------------------------------------ load and build site-method weekly series
ww <- readRDS("data/interim/ww_samples.rds")
ww <- ww[!is.na(pcr_target_avg_conc) & !grepl("log10", pcr_target_units)]
ww[, `:=`(state = toupper(state_territory), week = week_end(sample_collect_date),
          censored = pcr_target_detect == "no" | pcr_target_avg_conc <= lod_sewage)]
# a "method" is lab method + units + sample matrix: readings are comparable only within one
ww[, key := paste(site, major_lab_method, pcr_target_units, sample_matrix, sep = "|")]
ww[, val := fifelse(censored | pcr_target_avg_conc <= 0, lod_sewage / 2, pcr_target_avg_conc)]
ww <- ww[val > 0]
ww[, l10 := log10(val)]

inwin <- ww[week %between% WIN & sample_location == "wwtp"]
sw <- inwin[, .(l10 = mean(l10), cens = mean(censored), pop = population_served[1]),
            by = .(state, site, key, source, week)]

# ------------------------------------------------------------------ 07. how noisy is each site
roll_med <- function(x) frollapply(x, 5, function(v) median(v, na.rm = TRUE), align = "center")
noise <- sw[, {
  full <- data.table(week = seq(min(week), max(week), by = 7L))
  d <- .SD[full, on = "week"]
  r <- d$l10 - roll_med(d$l10)
  .(n_weeks = sum(!is.na(d$l10)), noise = sd(r, na.rm = TRUE), pop = pop[!is.na(pop)][1])
}, by = .(state, site, key)][n_weeks >= 26 & is.finite(noise)]
noise <- noise[order(-n_weeks)][!duplicated(site)]          # one (the longest) method per site
noise[, size := cut(pop, c(0, 1e4, 1e5, 1e6, Inf), labels = c("under 10k", "10k to 100k", "100k to 1M", "over 1M"))]
nsum <- noise[, .(med = median(noise), n = .N), by = size][order(size)]
fwrite(noise, "eda/tables/site_noise.csv")
print(nsum)

p <- ggplot(noise, aes(pop, 10^noise)) +
  geom_point(colour = BLUE, alpha = 0.25, size = 1.2) +
  geom_smooth(method = "loess", se = FALSE, colour = INK, linewidth = 0.9, formula = y ~ x) +
  scale_x_log10(labels = scales::label_number(scale_cut = scales::cut_short_scale())) +
  scale_y_log10(breaks = c(1.2, 1.5, 2, 3, 5)) +
  labs(x = "people served by the site", y = "typical week-to-week wobble (times up or down)",
       title = "Smaller sites give noisier readings")
save_fig(p, "07_site_noise_by_size.png", sprintf(
  "Each dot is one sampling site. Up the side: how much a site's reading jumps around from one week to the next beyond its underlying trend, shown as a multiplying factor (2 means a reading is often twice or half what the trend says). Along the bottom: how many people the site serves. The black line is the average pattern. Small sites wobble more: a typical site serving under 10,000 people is off by a factor of about %.1f, a site serving over 1 million by about %.1f. Small sites therefore carry less information each week, and the model gives them less weight. This finding motivated hypothesis H2b, which expected that removing small sites first would cost less than removing sites at random.",
  10^nsum[size == "under 10k", med], 10^nsum[size == "over 1M", med]), 9, 5.2)

# ------------------------------------------------------------------ 08. do sites in the same state agree
main_key <- noise$key
sz <- sw[key %in% main_key][, z := (l10 - mean(l10)) / sd(l10), by = key][is.finite(z)]   # drop series that never vary
sz[, `:=`(n_st = .N, sum_st = sum(z)), by = .(state, week)]
sz <- sz[n_st >= 3]
sz[, others := (sum_st - z) / (n_st - 1)]                    # mean of the other sites that week
agree_site <- sz[, .(r = if (.N >= 26) cor(z, others) else NA_real_, n = .N), by = .(state, site)][is.finite(r)]
agree <- agree_site[, .(r = median(r), sites = .N), by = state][state %in% STATES & sites >= 3][order(r)]
fwrite(agree, "eda/tables/within_state_agreement.csv")
agree[, state := factor(state, levels = state)]
p <- ggplot(agree, aes(r, state)) +
  geom_segment(aes(x = 0, xend = r, yend = state), colour = GRID, linewidth = 0.6) +
  geom_point(aes(size = sites), colour = BLUE) +
  scale_size_area(max_size = 4, name = "sites in state", breaks = c(5, 20, 50, 100)) +
  scale_x_continuous(limits = c(0, 1), breaks = seq(0, 1, 0.2)) +
  labs(x = "how closely a site follows the other sites in its state (1 = perfectly)", y = NULL,
       title = "Do sites in the same state tell the same story?") +
  theme(axis.text.y = element_text(size = 7), panel.grid.major.y = element_blank())
save_fig(p, "08_within_state_agreement.png", sprintf(
  "For every site we ask how closely its weekly readings follow the average of the other sites in the same state; each dot is the typical site in that state, and bigger dots mean more sites. Across states the typical value is %.2f, from %.2f (%s) to %.2f (%s). Where sites agree closely, losing some of them should matter little, because the others say the same thing. Where they disagree (lower down), each site adds something of its own, so losing sites may hurt forecasts more. This reasoning motivated hypothesis H2d. States with fewer than 3 sites are left out.",
  median(agree$r), min(agree$r), as.character(agree$state[1]), max(agree$r), as.character(agree$state[nrow(agree)])), 8, 9)

# ------------------------------------------------------------------ 09. what a change of lab method does
site_wk <- ww[sample_location == "wwtp", .(l10 = mean(l10), meth = major_lab_method[1],
                                           units = pcr_target_units[1]), by = .(state, site, week)]
setorder(site_wk, site, week)
site_wk[, `:=`(prev_meth = shift(meth), prev_units = shift(units)), by = site]
state_sig <- sw[, .(s = median(l10)), by = .(state, week)]     # rough state trend, to remove epidemic change

jump_at <- function(d, i) {   # mean of 4 readings after minus 4 before, minus the same for others in the state
  b <- d[(i - 4):(i - 1)]; a <- d[i:(i + 3)]
  if (any(is.na(c(b$l10, a$l10)))) return(NA_real_)
  mean(a$l10) - mean(b$l10)
}
jumps <- site_wk[, {
  out <- list()
  if (.N >= 9) for (i in 5:(.N - 3)) {
    sw_i <- !is.na(prev_meth[i]) && meth[i] != prev_meth[i]
    same_before <- all(meth[(i - 4):(i - 1)] == meth[i - 1]); same_after <- all(meth[i:(i + 3)] == meth[i])
    contiguous <- as.integer(week[i + 3] - week[i - 4]) == 49L
    if (!(same_before && same_after && contiguous && units[i] == units[i - 1])) next
    out[[length(out) + 1]] <- list(week = week[i], switch = sw_i, raw = mean(l10[i:(i + 3)]) - mean(l10[(i - 4):(i - 1)]))
  }
  rbindlist(out)
}, by = .(state, site)]
jumps <- merge(jumps, state_sig[, .(state, week, s)], by = c("state", "week"), all.x = TRUE)
# adjust by the state's change over the same 8 weeks
st_change <- state_sig[order(state, week)][, .(week, sc = frollmean(shift(s, -3), 4, align = "right") -
                                                  frollmean(shift(s, 1), 4, align = "right")), by = state]
jumps <- merge(jumps, st_change, by = c("state", "week"), all.x = TRUE)
jumps[, adj := raw - fcoalesce(sc, 0)]
jumps <- jumps[week %between% WIN]
set.seed(1)
ordinary <- jumps[switch == FALSE][sample(.N, min(.N, 20000))]
js <- rbind(jumps[switch == TRUE][, grp := "at a change of lab method"], ordinary[, grp := "ordinary weeks, same method"])
js[, fold := 10^abs(adj)]
jsum <- js[, .(med_fold = median(fold), share_2x = mean(fold >= 2), share_up = mean(adj > 0), n = .N), by = grp]
print(jsum)
fwrite(jumps[switch == TRUE], "eda/tables/method_switch_jumps.csv")
p <- ggplot(js, aes(adj, after_stat(density), fill = grp)) +
  geom_histogram(binwidth = 0.1, position = "identity", alpha = 0.55, boundary = 0) +
  scale_fill_manual(values = c(ORANGE, BLUE), name = NULL) +
  scale_x_continuous(limits = c(-2, 2), breaks = log10(c(0.01, 0.1, 0.5, 1, 2, 10, 100)),
                     labels = c("100x down", "10x down", "2x down", "no change", "2x up", "10x up", "100x up")) +
  labs(x = "change in a site's level over 8 weeks, after allowing for the state's trend", y = "how common",
       title = "Changing lab method shifts a site's readings")
save_fig(p, "09_method_switch_jumps.png", sprintf(
  "We compare a site's average reading in the 4 weeks before and the 4 weeks after a point in time, after removing the change seen across the rest of the state. Orange: points where the site changed lab method (%d cases). Blue: ordinary weeks with no change of method. Even with no method change a site's level moves around (typical shift a factor of %.1f, and %d percent of ordinary weeks move 2 times or more), which is the noise seen in figure 07. At a method change the typical shift is larger, a factor of %.1f; %d percent of changes move the level by 2 times or more, and %d percent push it up rather than down. So a method change can look like a rise or fall in COVID when it is not. The model must give each site and method its own baseline level, and must not treat a method change as a real change in infection.",
  jsum[grp == "at a change of lab method", n], jsum[grp != "at a change of lab method", med_fold],
  pct(jsum[grp != "at a change of lab method", share_2x]), jsum[grp == "at a change of lab method", med_fold],
  pct(jsum[grp == "at a change of lab method", share_2x]), pct(jsum[grp == "at a change of lab method", share_up])), 9, 5)

# ------------------------------------------------------------------ 10. below the detection limit, by site
cs <- inwin[, .(cens = mean(censored), n = .N, pop = population_served[1]), by = .(state, site)][n >= 50]
cs_q <- quantile(cs$cens, c(0.5, 0.9))
p <- ggplot(cs, aes(100 * cens)) +
  geom_histogram(binwidth = 5, boundary = 0, fill = BLUE, colour = "white", linewidth = 0.3) +
  labs(x = "percent of a site's samples with too little virus to measure", y = "number of sites",
       title = "How often each site's samples fall below the detection limit")
save_fig(p, "10_censoring_by_site.png", sprintf(
  "Each bar counts sites. Most sites can measure the virus in most samples: the typical site has %d percent of samples below the limit the lab can measure. But some sites sit below that limit a lot: one site in ten is below it in %d percent or more of samples. For those sites, a careless model would see long stretches of 'nothing', when really the virus is just at low levels. Only sites with at least 50 samples in the study period (Oct 2022 to May 2026) are counted.",
  pct(cs_q[1]), pct(cs_q[2])), 9, 4.5)

cens_src <- ww[week >= as.IDate("2022-10-01") & week <= max(ww$week) - 14L & source != "CDC_Biobot",
               .(cens = 100 * mean(censored), n = .N), by = .(week, source)][n >= 50]
cens_src[, source := gsub("_", " ", source)]
nh <- readRDS("data/interim/nhsn_weekly.rds")[jurisdiction == "USA", .(week = weekendingdate, adm = totalconfc19newadm)]
nh <- nh[week >= as.IDate("2022-10-01")]
pa <- ggplot(cens_src, aes(week, cens, colour = source)) + geom_line(linewidth = 0.6) +
  scale_colour_manual(values = c(AQUA, BLUE, ORANGE), name = NULL) +
  labs(x = NULL, y = "percent below limit", title = "Share of samples below the detection limit, by who runs the site")
pb <- ggplot(nh, aes(week, adm / 1000)) + geom_line(colour = INK, linewidth = 0.6) +
  labs(x = NULL, y = "thousands", title = "COVID-19 hospital admissions per week, whole US")
save_fig(pa / pb + plot_layout(heights = c(3, 2)), "11_censoring_by_source_2026.png",
  "Why did so many samples fall below the detection limit in 2026? Top: the share below the limit for each group of sites. Bottom: national COVID hospital admissions. All three groups rise and fall together, and the peaks in the top panel line up with the quietest COVID periods in the bottom panel; spring 2026 was the quietest period on record. The detection limits used by Verily and WastewaterSCAN did not change over this time. So the 2026 rise is real low COVID, not a lab or contract problem. One more thing stands out: in every year, state-run sites (blue) are below the limit far more often than Verily or WastewaterSCAN sites, probably because many state labs cannot measure as low. That makes state-run sites less informative when COVID is low, which is exactly when a wave is about to start. Biobot is left out because it stopped in 2023.", 9, 5.5)

# ------------------------------------------------------------------ 12. what happened to the Biobot sites
biobot_end <- ww[source == "CDC_Biobot", max(week)]
bb <- ww[source == "CDC_Biobot", .(state = state[1], last_biobot = max(week)), by = site]
later <- ww[source != "CDC_Biobot" & week > biobot_end, .(next_source = source[which.min(week)]), by = site]
bb <- merge(bb, later, by = "site", all.x = TRUE)
bb[, fate := fifelse(is.na(next_source), "Stopped reporting",
                     fifelse(next_source == "CDC_Verily", "Continued with Verily", "Continued under the state or SCAN"))]
fwrite(bb, "eda/tables/biobot_site_fate.csv")
fates <- bb[, .N, by = .(state, fate)]
ord <- fates[, .(tot = sum(N)), by = state][order(tot), state]
fates[, `:=`(state = factor(state, levels = ord),
             fate = factor(fate, levels = c("Stopped reporting", "Continued with Verily", "Continued under the state or SCAN")))]
ftot <- bb[, .N, by = fate]
p <- ggplot(fates, aes(N, state, fill = fate)) + geom_col(width = 0.7, colour = "white", linewidth = 0.3) +
  scale_fill_manual(values = c(ORANGE, AQUA, BLUE), name = NULL) +
  labs(x = "number of Biobot sites", y = NULL, title = "What happened to CDC's Biobot sites when the contract ended") +
  theme(axis.text.y = element_text(size = 7), panel.grid.major.y = element_blank())
worst <- bb[fate == "Stopped reporting", .N, by = state][order(-N)][1]
save_fig(p, "12_biobot_site_fate.png", sprintf(
  "CDC paid the company Biobot to test %d sites until %s. Each bar is a state, split by what happened to its Biobot sites afterwards. %d sites stopped reporting for good (orange), %d were picked up by the next contractor, Verily (green), and %d carried on under the state or WastewaterSCAN (blue). Losses were uneven: %s alone lost %d sites, while many states lost none or one, which is the 'whole blocks of sites lost at once' pattern that the paper's site-removal experiments imitate.",
  nrow(bb), fmt_date(biobot_end), ftot[fate == "Stopped reporting", N],
  fcoalesce(ftot[fate == "Continued with Verily", N][1], 0L),
  fcoalesce(ftot[fate == "Continued under the state or SCAN", N][1], 0L), state.name[match(worst$state, state.abb)], worst$N), 8, 8)

# ------------------------------------------------------------------ append captions to the figure guide
guide <- readLines("eda/FIGURES.md")
start <- grep("^## 07_", guide)
if (length(start)) guide <- guide[seq_len(start[1] - 1)]
guide <- c(guide, unlist(lapply(names(captions), function(n) c(paste0("## ", n), "", captions[[n]], ""))))
writeLines(guide, "eda/FIGURES.md")
cat("updated eda/FIGURES.md\n")
