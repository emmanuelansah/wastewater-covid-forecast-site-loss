# Stage 1 helpers: turn one state's sewage samples into a weekly virus level.
#
# Model (natural log concentration of sample i, from site-method k, collected in week w):
#   log c_i = mu_w + b_k + e_i,   e_i ~ Normal(0, sigma_i)
#   mu_w  : the state's weekly virus level, a second-order random walk (smooth over time)
#   b_k   : offset for each site + lab method + units + sample matrix (D9, D11)
#   sigma : noise; in Stan log sigma_i = a0 + a1 * log(population served / 100,000) (D10);
#           INLA's left-censored lognormal has one noise level for all sites
# Samples at or below the detection limit enter as "below log LOD" (left-censored, D3).
# WastewaterSCAN rows are excluded (D15).

suppressPackageStartupMessages(library(data.table))

WIN <- as.IDate(c("2022-10-01", "2026-05-30"))
week_end <- function(d) d + (7L - wday(d))

prepare_state <- function(ww, st, from = WIN[1], to = WIN[2], available_by = NULL) {
  d <- ww[toupper(state_territory) == st & source != "WastewaterSCAN" & sample_location == "wwtp" &
            !is.na(pcr_target_avg_conc) & !grepl("log10", pcr_target_units) &
            sample_collect_date %between% c(from, to)]
  if (!is.null(available_by)) d <- d[avail <= available_by]
  d[, cens := pcr_target_detect == "no" | pcr_target_avg_conc <= lod_sewage]
  d <- d[(cens & lod_sewage > 0) | (!cens & pcr_target_avg_conc > 0)]
  d[, y := log(fifelse(cens, lod_sewage, pcr_target_avg_conc))]
  weeks <- seq(week_end(from), week_end(to), by = 7L)
  d[, week := match(week_end(sample_collect_date), weeks)]
  d[, key := paste(site, major_lab_method, pcr_target_units, sample_matrix, sep = "|")]
  d[, key_id := as.integer(factor(key))]
  d[, lp := log(population_served / 1e5)]
  list(d = d[, .(site, key, key_id, week, y, cens, lp, population_served)], weeks = weeks, state = st)
}

fit_inla <- function(p, threads = 4) {
  suppressPackageStartupMessages(library(INLA))
  d <- copy(p$d); W <- length(p$weeks)
  ybar <- mean(d$y)   # centre the logs: raw concentrations run into the millions, which upsets the optimiser
  d[, `:=`(time = exp(y - ybar), event = fifelse(cens, 2L, 1L))]   # inla.surv: 1 = observed, 2 = left-censored
  form <- inla.surv(time, event) ~ 1 +
    f(week, model = "rw2", values = seq_len(W), scale.model = TRUE,
      hyper = list(prec = list(prior = "pc.prec", param = c(1, 0.01)))) +
    f(key_id, model = "iid", hyper = list(prec = list(prior = "pc.prec", param = c(5, 0.01))))
  lc <- inla.make.lincombs("(Intercept)" = rep(1, W), week = diag(W))
  run <- function(ci) inla(form, family = "lognormalsurv", data = as.data.frame(d), lincomb = lc,
                           num.threads = threads, control.compute = list(config = FALSE), control.inla = ci)
  fit <- tryCatch(run(list()), error = function(e) NULL)
  fallback <- is.null(fit)
  if (fallback) {   # safer setting if the default optimiser fails (New York in the pilot)
    fit <- run(list(strategy = "gaussian", int.strategy = "eb", h = 0.001, tolerance = 1e-6))
  }
  s <- fit$summary.lincomb.derived
  list(mu = data.table(week = p$weeks, mean = s$mean + ybar, sd = s$sd,
                       q05 = s$`0.025quant` + ybar, q95 = s$`0.975quant` + ybar),
       hyper = as.data.table(fit$summary.hyperpar, keep.rownames = "param"),
       diagnostics = list(mode_status = fit$mode$mode.status, cpu = fit$cpu.used, fallback = fallback))
}

fit_stan <- function(p, stan_file, chains = 4, warmup = 500, sampling = 500, adapt_delta = 0.95) {
  suppressPackageStartupMessages(library(cmdstanr))
  d <- p$d; W <- length(p$weeks); K <- max(d$key_id)
  o <- d[cens == FALSE]; c <- d[cens == TRUE]
  sd_list <- list(W = W, K = K, No = nrow(o), Nc = nrow(c),
                  wo = o$week, ko = o$key_id, yo = o$y, po = o$lp,
                  wc = c$week, kc = c$key_id, Lc = c$y, pc = c$lp, ybar = mean(d$y))
  mod <- if (inherits(stan_file, "CmdStanModel")) stan_file else cmdstan_model(stan_file)
  init <- function() list(mu = rep(mean(d$y), W), s_rw = 0.1, zb = rep(0, K), s_b = 2, a0 = 0, a1 = 0)
  fit <- mod$sample(data = sd_list, chains = chains, parallel_chains = chains, iter_warmup = warmup, adapt_delta = adapt_delta,
                    iter_sampling = sampling, init = init, refresh = 0, show_messages = FALSE, seed = 1)
  mu <- as.data.table(fit$summary("mu", "mean", "sd", ~quantile(.x, c(0.025, 0.975)), "rhat", "ess_bulk"))
  setnames(mu, c("variable", "mean", "sd", "q05", "q95", "rhat", "ess_bulk"))
  pars <- as.data.table(fit$summary(c("a0", "a1", "s_rw", "s_b")))
  diag <- fit$diagnostic_summary(quiet = TRUE)
  list(mu = data.table(week = p$weeks, mu[, .(mean, sd, q05, q95, rhat)]), hyper = pars,
       diagnostics = list(divergences = sum(diag$num_divergent), max_treedepth = sum(diag$num_max_treedepth),
                          max_rhat_mu = max(mu$rhat, na.rm = TRUE), min_ess_mu = min(mu$ess_bulk, na.rm = TRUE),
                          time = fit$time()$total))
}
