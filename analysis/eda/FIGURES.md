# Figure guide

Written by scripts/02_eda_overview.R; the numbers come from the 30 Oct 2026 data freeze.

## 01_network_size_and_national_admissions.png

Top: number of sewage sampling sites sending COVID results each week, split by who runs them. The grey band is the period this paper studies (Oct 2022 to May 2026). In that period about 1,240 sites report in a typical week. Most sites are run by state health departments (blue). Biobot (yellow) was a CDC contractor until Sep 2023; Verily (green) took over from Nov 2023. The fall at the far right is results not yet sent in, not sites lost. Bottom: COVID hospital admissions in the whole country. The big waves were in 2021 and early 2022; since then each winter wave has been smaller.

## 02_sites_per_state.png

Each row is a state. The dot is the number of sites reporting in a typical week; the line runs from the fewest to the most in any week. Big states have many sites (New York about 146, California about 87); small states have only a handful. Orange states (OK, KY, LA, MS, DC, ND) had at least one week with no site reporting at all, so their wastewater record has holes. Across all states and territories, 45 have data in every single week of the study period and 38 have at least 3 sites in almost every week. Territories are left out of this chart.

## 02b_states_with_thin_coverage.png

Each week, we count the states with no site reporting (orange) and with only 1 or 2 sites (blue). Few sites means a state's wastewater signal rests on very little information. Thin coverage jumps when CDC's Biobot contract ended (Sep 2023): several smaller states lost most of their sites at once. The worst week (25 Nov 2023) had 11 states with 2 sites or fewer. This kind of real, contract-driven loss is exactly what the paper's site-removal experiments imitate. Only the 50 states and DC are counted.

## 03_nhsn_percent_reporting.png

Hospitals send CDC their weekly COVID admission counts. The line is the typical state and the shaded band covers most states (the middle 80 percent). Outside one period, nearly all hospitals report. From May 2024 to November 2024 (orange) reporting was voluntary, and in the typical state only about 35 percent of hospitals reported (one week fell as low as 15 percent). Admission counts from those weeks are undercounts and cannot be used as they are, so those weeks are left out of scoring (decision D1). Only the 50 states and DC are shown.

## 04_measurement_quality_over_time.png

Top: share of samples where the virus was below what the lab can measure. In the study period this ranged from 2 to 62 percent of samples in a week, higher when COVID was low. These are not zeros, only 'less than a known small amount', and the model has to treat them that way. Middle: a site usually sends about 2.0 samples a week. Bottom: 13 to 20 different lab methods are in use at any time. Results from different methods are on different scales, so readings can only be compared within a site and method, never across them.

## 05_example_states_signal_vs_admissions.png

Each panel is one state. Orange is the amount of virus in the state's sewage (a rough figure combining its sites); blue is weekly COVID hospital admissions. Both are put on the same scale, so the side axis shows only whether a week was above or below that state's usual level, not counts. Where the two lines rise and fall together, sewage tracks hospital demand. California shows this well. In New York the sewage shows rises in 2024 and 2025 that hospitals barely show. The sharp blue dips in mid 2024 (Minnesota, Texas, Georgia) are not real falls in admissions: they are the hospital reporting gap from figure 03. So sewage follows hospital waves broadly, but not week by week. This rough signal is for looking only; the model will build a proper one.

## 06_crude_lead_lag.png

Does the sewage signal move before hospital admissions do? For each state we compare the week-to-week change in sewage with the week-to-week change in admissions, sliding the sewage series up to 4 weeks earlier or later. Left: higher means a closer match at that shift. Right: the shift where each state matches best. Most states match best with sewage 1 week ahead (19 states) or in the same week (12 states), so any head start is short, about a week. Even the best matches are weak (typical value 0.17 on a scale where 1 is a perfect match), which says weekly sewage readings are noisy. This is why the paper expects wastewater to help mainly at the start of waves, not every week.

## 07_site_noise_by_size.png

Each dot is one sampling site. Up the side: how much a site's reading jumps around from one week to the next beyond its underlying trend, shown as a multiplying factor (2 means a reading is often twice or half what the trend says). Along the bottom: how many people the site serves. The black line is the average pattern. Small sites wobble more: a typical site serving under 10,000 people is off by a factor of about 2.4, a site serving over 1 million by about 1.5. Small sites therefore carry less information each week, and the model gives them less weight. This finding motivated hypothesis H2b, which expected that removing small sites first would cost less than removing sites at random.

## 08_within_state_agreement.png

For every site we ask how closely its weekly readings follow the average of the other sites in the same state; each dot is the typical site in that state, and bigger dots mean more sites. Across states the typical value is 0.74, from 0.47 (MS) to 0.91 (HI). Where sites agree closely, losing some of them should matter little, because the others say the same thing. Where they disagree (lower down), each site adds something of its own, so losing sites may hurt forecasts more. This reasoning motivated hypothesis H2d. States with fewer than 3 sites are left out.

## 09_method_switch_jumps.png

We compare a site's average reading in the 4 weeks before and the 4 weeks after a point in time, after removing the change seen across the rest of the state. Orange: points where the site changed lab method (852 cases). Blue: ordinary weeks with no change of method. Even with no method change a site's level moves around (typical shift a factor of 1.4, and 24 percent of ordinary weeks move 2 times or more), which is the noise seen in figure 07. At a method change the typical shift is larger, a factor of 1.7; 40 percent of changes move the level by 2 times or more, and 58 percent push it up rather than down. So a method change can look like a rise or fall in COVID when it is not. The model must give each site and method its own baseline level, and must not treat a method change as a real change in infection.

## 10_censoring_by_site.png

Each bar counts sites. Most sites can measure the virus in most samples: the typical site has 10 percent of samples below the limit the lab can measure. But some sites sit below that limit a lot: one site in ten is below it in 50 percent or more of samples. For those sites, a careless model would see long stretches of 'nothing', when really the virus is just at low levels. Only sites with at least 50 samples in the study period (Oct 2022 to May 2026) are counted.

## 11_censoring_by_source_2026.png

Why did so many samples fall below the detection limit in 2026? Top: the share below the limit for each group of sites. Bottom: national COVID hospital admissions. All three groups rise and fall together, and the peaks in the top panel line up with the quietest COVID periods in the bottom panel; spring 2026 was the quietest period on record. The detection limits used by Verily and WastewaterSCAN did not change over this time. So the 2026 rise is real low COVID, not a lab or contract problem. One more thing stands out: in every year, state-run sites (blue) are below the limit far more often than Verily or WastewaterSCAN sites, probably because many state labs cannot measure as low. That makes state-run sites less informative when COVID is low, which is exactly when a wave is about to start. Biobot is left out because it stopped in 2023.

## 12_biobot_site_fate.png

CDC paid the company Biobot to test 371 sites until Sep 2023. Each bar is a state, split by what happened to its Biobot sites afterwards. 97 sites stopped reporting for good (orange), 104 were picked up by the next contractor, Verily (green), and 170 carried on under the state or WastewaterSCAN (blue). Losses were uneven: Arkansas alone lost 14 sites, while many states lost none or one, which is the 'whole blocks of sites lost at once' pattern that the paper's site-removal experiments imitate.

## 13_population_coverage_by_state.png

Each row is a state. The dot is the share of the state's residents whose sewage is tested in a typical week; the line runs from the lowest to the highest week. Coverage differs a lot. The typical state covers 31 percent of its residents; the highest is DC at about 100 percent (the chart stops at 100 percent, because overlapping sites can make the raw total come out higher), while 17 states cover under a quarter. Nationally, sites cover about 38 percent of the population in a typical week. A state's wastewater signal speaks only for the people it covers, so low-coverage states may gain less from wastewater, and coverage is a natural way to group results. Uses Census 2025 population estimates; WastewaterSCAN sites are left out.

## 14_nhsn_revisions.png

When a week's COVID admission count for a state is first published, it is not yet final: late reports from hospitals are added later. The line is the typical difference between the published number and today's final number, by how many weeks after the week it was read; the band covers most state-weeks (the middle 80 percent). First counts are almost always too low, never too high. One week after, the typical count is about 4 percent below final and only 54 percent of counts are within 5 percent of final; by 8 weeks, 89 percent are. A forecast made in real time sees these early, too-low numbers, so judging forecasts against final numbers flatters them. This is research question 3, and it can only be checked from November 2024 on, when saved versions begin. State-weeks with fewer than 20 admissions are left out because small counts swing a lot in percent.

## 15_nwss_reporting_delay.png

For samples collected between 26 Feb 2026 and 25 Sep 2026, we checked each weekly release of the public data to see when each sample first appeared. The lines show, for each group of sites, the share of samples already available a given number of days after collection. The typical sample appears 12 days after it was collected; 6 percent are available within a week and 54 percent within two weeks. Samples from the CDC contractor Verily arrive faster (typical 9 days) than samples from state labs (typical 14 days). Of the site-days in today's data for the same months, 94 percent had appeared within five weeks of collection; the other few either came later or could not be matched. So on the day a forecast is made, the most recent week or two of wastewater is missing or incomplete, and the model must only use what was really there. The steps come from the data being released about once a week. Covers 2026 only, because saved versions of the wastewater data start in February 2026; WastewaterSCAN is left out.

