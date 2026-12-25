# Step 5: third exploratory pass. How much of each state's population the sites cover,
# how much the hospital counts change after first publication, and how long a wastewater
# sample takes to appear in the public data. Figures 13 to 15, captions appended to
# eda/FIGURES.md. WastewaterSCAN rows are excluded (decision D15).
# Run from analysis/ after 01 to 04:  Rscript scripts/05_eda_coverage_and_delays.R

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
})

BLUE <- "#2a78d6"; ORANGE <- "#eb6834"; AQUA <- "#1baf7a"
INK <- "#0b0b0b"; INK2 <- "#52514e"; GRID <- "#e4e3df"
theme_set(theme_minimal(base_size = 9) +
            theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = GRID, linewidth = 0.3),
                  axis.text = element_text(colour = INK2), axis.title = element_text(colour = INK2),
                  plot.title = element_text(face = "bold", size = 10.5, colour = INK),
                  plot.title.position = "plot", legend.position = "top", legend.justification = "left"))

raw <- "data/raw/2026-10-30"
WIN <- as.IDate(c("2022-10-01", "2026-05-30"))
STATES <- c(state.abb, "DC")
week_end <- function(d) d + (7L - wday(d))
pct <- function(x) as.integer(round(100 * x))
# MMWR week YYYYWW to the Saturday that ends it (week 1 contains 4 January)
epiweek_end <- function(yw) {
  y <- yw %/% 100L; w <- yw %% 100L
  jan4 <- as.IDate(sprintf("%d-01-04", y))
  jan4 - (wday(jan4) - 1L) + 7L * (w - 1L) + 6L
}

captions <- list()
wrap <- function(x, w) paste(strwrap(x, width = w), collapse = "\n")
source("scripts/lib_paperfig.R")
save_fig <- function(p, name, caption, w = 9, h = 5) {
  captions[[name]] <<- caption
  p <- p + plot_annotation(caption = wrap(caption, round(w * 17)),
                           theme = theme(plot.caption = element_text(hjust = 0, size = 8.5, colour = INK2,
                                                                     lineheight = 1.2)))
  ggsave(file.path("eda/figures", name), p, width = w, height = h, dpi = 130, bg = "white")
  paper_save(name, p, w, h)
  cat("wrote", name, "\n")
}

ww <- readRDS("data/interim/ww_samples.rds")[source != "WastewaterSCAN"]
ww[, `:=`(state = toupper(state_territory), week = week_end(sample_collect_date))]

# ------------------------------------------------------------------ 13. population coverage
cen <- fread(file.path(raw, "census_co-est2025-alldata.csv"), encoding = "Latin-1")
cen <- cen[SUMLEV == 40]
pop <- melt(cen[, c("STNAME", grep("^POPESTIMATE20(2[2-5])$", names(cen), value = TRUE)), with = FALSE],
            id.vars = "STNAME", variable.name = "year", value.name = "pop")
pop[, `:=`(year = as.integer(sub("POPESTIMATE", "", year)),
           state = fifelse(STNAME == "District of Columbia", "DC", state.abb[match(STNAME, state.name)]))]
pop <- pop[!is.na(state), .(state, year, pop)]

served <- ww[sample_location == "wwtp" & week %between% WIN,
             .(pop_served = population_served[1]), by = .(state, site, week)]
cov <- served[, .(served = sum(pop_served), sites = .N), by = .(state, week)]
cov[, year := pmin(year(week), 2025L)]
cov <- merge(cov, pop, by = c("state", "year"))
cov[, share := pmin(served / pop, 1)]          # overlapping sewersheds can push the sum above 100 percent
weeks <- seq(week_end(WIN[1]), WIN[2], by = 7L)
cov <- cov[CJ(state = STATES, week = weeks), on = .(state, week)][is.na(share), share := 0]
cs <- cov[, .(typical = median(share), low = min(share), high = max(share)), by = state][order(-typical)]
fwrite(cs, "eda/tables/population_coverage_by_state.csv")
us <- cov[, .(share = sum(served, na.rm = TRUE) / sum(pop, na.rm = TRUE)), by = week]
cs[, state := factor(state, levels = rev(state))]
top <- cs[1]; under25 <- cs[typical < 0.25, .N]; med_state <- median(cs$typical)
if (Sys.getenv("EID_FIGS") == "1") {  # EID figure: the 45 states of the forecasting panel, as in the manuscript text
  cs <- cs[as.character(state) %in% unique(fread("stage1/rolling_signal.csv")$state)]
  cs[, state := droplevels(state)]
}
p <- ggplot(cs, aes(y = state)) +
  geom_segment(aes(x = 100 * low, xend = 100 * high, yend = state), colour = BLUE, alpha = 0.45, linewidth = 0.6) +
  geom_point(aes(x = 100 * typical), colour = BLUE, size = 2.2) +
  scale_x_continuous(limits = c(0, 100), breaks = seq(0, 100, 20)) +
  labs(x = "percent of the state's residents living where sewage is tested", y = NULL,
       title = "How much of each state's population the sewage sites cover") +
  theme(axis.text.y = element_text(size = 7), panel.grid.major.y = element_blank())
save_fig(p, "13_population_coverage_by_state.png", sprintf(
  "Each row is a state. The dot is the share of the state's residents whose sewage is tested in a typical week; the line runs from the lowest to the highest week. Coverage differs a lot. The typical state covers %d percent of its residents; the highest is %s at about %d percent (the chart stops at 100 percent, because overlapping sites can make the raw total come out higher), while %d states cover under a quarter. Nationally, sites cover about %d percent of the population in a typical week. A state's wastewater signal speaks only for the people it covers, so low-coverage states may gain less from wastewater, and coverage is a natural way to group results. Uses Census 2025 population estimates; WastewaterSCAN sites are left out.",
  pct(med_state), as.character(top$state), pct(top$typical), under25, pct(median(us$share))), 8, 9)

# ------------------------------------------------------------------ 14. how much hospital counts are revised
ver <- fread(file.path(raw, "delphi_nhsn_covid_admissions_by_lag.csv"))
ver[, `:=`(state = toupper(geo_value), week = epiweek_end(time_value))]
nh <- readRDS("data/interim/nhsn_weekly.rds")[, .(state = jurisdiction, week = weekendingdate, final = totalconfc19newadm)]
last_settled <- max(nh$week) - 56L                         # weeks that have had at least 8 weeks to settle
rev <- merge(ver[state %in% STATES], nh, by = c("state", "week"))[week <= last_settled & final >= 20]
rev[, change := value / final - 1]
rs <- rev[, .(med = median(change), lo = quantile(change, 0.1), hi = quantile(change, 0.9),
              within5 = mean(abs(change) <= 0.05), n = .N), by = lag][order(lag)]
print(rs)
fwrite(rs, "eda/tables/nhsn_revision_by_lag.csv")
p <- ggplot(rs, aes(lag)) +
  geom_hline(yintercept = 0, colour = INK2, linewidth = 0.4) +
  geom_ribbon(aes(ymin = 100 * lo, ymax = 100 * hi), fill = BLUE, alpha = 0.18) +
  geom_line(aes(y = 100 * med), colour = BLUE, linewidth = 0.9) + geom_point(aes(y = 100 * med), colour = BLUE, size = 2.2) +
  scale_x_continuous(breaks = rs$lag) +
  labs(x = "weeks after the end of the week being counted", y = "percent different from the final count",
       title = "How much a week's hospital count changes after it is first published")
save_fig(p, "14_nhsn_revisions.png", sprintf(
  "When a week's COVID admission count for a state is first published, it is not yet final: late reports from hospitals are added later. The line is the typical difference between the published number and today's final number, by how many weeks after the week it was read; the band covers most state-weeks (the middle 80 percent). First counts are almost always too low, never too high. One week after, the typical count is about %s percent below final and only %d percent of counts are within 5 percent of final; by %d weeks, %d percent are. A forecast made in real time sees these early, too-low numbers, so judging forecasts against final numbers flatters them. This is research question 3, and it can only be checked from November 2024 on, when saved versions begin. State-weeks with fewer than 20 admissions are left out because small counts swing a lot in percent.",
  formatC(-100 * rs[lag == 1, med], format = "f", digits = 0), pct(rs[lag == 1, within5]),
  max(rs$lag), pct(rs[lag == max(lag), within5])), 9, 4.6)

# ------------------------------------------------------------------ 15. how long wastewater samples take to appear
rel <- fread(file.path(raw, "delphi_nwss_covid_first_release.csv"), colClasses = "character")
rel <- rel[nwss_source != "WastewaterSCAN"]
rel[, `:=`(report = as.IDate(substr(report_time, 1, 10)), collected = as.IDate(reference_time))]
first_rt <- min(rel$report)
first <- rel[, .(first_report = min(report), collected = collected[1], source = nwss_source[1]),
             by = .(geo_value, sample_index)]
first <- first[collected > first_rt]                       # earlier samples could predate the archive
first[, delay := as.integer(first_report - collected)]
# samples in the freeze collected in the same months that never showed up within 5 weeks
span <- range(first$collected); span[2] <- max(rel$report) - 35L
# Delphi's sample_index is its own number, so match on site and collection date instead
in_freeze <- unique(ww[sample_collect_date %between% span, paste(site, sample_collect_date)])
matched <- mean(in_freeze %chin% first[, paste(geo_value, collected)])
first <- first[collected <= span[2]]
dsum <- first[, .(med = as.numeric(median(delay)), within7 = mean(delay <= 7), within14 = mean(delay <= 14),
                  within21 = mean(delay <= 21), n = .N), by = source]
print(dsum); cat("share of freeze samples found within 35 days:", round(matched, 3), "\n")
fwrite(first[, .N, by = .(source, delay)][order(source, delay)], "eda/tables/nwss_reporting_delay.csv")
cdf <- first[, .(delay = 0:35, share = ecdf(delay)(0:35)), by = source]
cdf[, source := gsub("_", " ", source)]
p <- ggplot(cdf, aes(delay, 100 * share, colour = source)) + geom_step(linewidth = 0.8) +
  scale_colour_manual(values = c(AQUA, BLUE), name = NULL) +
  scale_x_continuous(breaks = seq(0, 35, 7)) + scale_y_continuous(limits = c(0, 100)) +
  labs(x = "days from sample collection to first appearing in the public data", y = "percent of samples available",
       title = "How long a sewage sample takes to reach the public data")
all_med <- median(first$delay)
save_fig(p, "15_nwss_reporting_delay.png", sprintf(
  "For samples collected between %s and %s, we checked each weekly release of the public data to see when each sample first appeared. The lines show, for each group of sites, the share of samples already available a given number of days after collection. The typical sample appears %d days after it was collected; %d percent are available within a week and %d percent within two weeks. Samples from the CDC contractor Verily arrive faster (typical %d days) than samples from state labs (typical %d days). Of the site-days in today's data for the same months, %d percent had appeared within five weeks of collection; the other few either came later or could not be matched. So on the day a forecast is made, the most recent week or two of wastewater is missing or incomplete, and the model must only use what was really there. The steps come from the data being released about once a week. Covers 2026 only, because saved versions of the wastewater data start in February 2026; WastewaterSCAN is left out.",
  format(span[1], "%d %b %Y"), format(span[2], "%d %b %Y"), as.integer(all_med),
  pct(mean(first$delay <= 7)), pct(mean(first$delay <= 14)), as.integer(dsum[source == "CDC_Verily", med]),
  as.integer(dsum[source == "State_Territory", med]), pct(matched)), 9, 4.6)

# ------------------------------------------------------------------ append captions to the figure guide
guide <- readLines("eda/FIGURES.md")
start <- grep("^## 13_", guide)
if (length(start)) guide <- guide[seq_len(start[1] - 1)]
guide <- c(guide, unlist(lapply(names(captions), function(n) c(paste0("## ", n), "", captions[[n]], ""))))
writeLines(guide, "eda/FIGURES.md")
cat("updated eda/FIGURES.md\n")
