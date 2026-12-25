// Stage 2: weekly COVID admissions h weeks ahead, negative binomial, states partially pooled.
// log mean = log(1 + latest admissions) + state level + recent admission changes
//            [+ wastewater level and change from stage 1, with state-specific slopes]
// The wastewater level enters with its stage 1 uncertainty (measurement error, known sd).
// use_ww = 0 gives the admissions-only model (the fair control) with the same rows and priors.
// v2 (4 Nov 2026, calibration rerun, decision S2-D14): dispersion varies by state, partially pooled on the
// log scale (inverse square root of phi = exp(mu_isp + tau_isp * z_isp[s])). Everything else as v1.
// 1 Nov 2026: latent level written non-centred (lev + lev_sd * z): the same model, faster sampling
// when lev_sd is tiny (stale rows, S2-D4); the latent values are no longer written to the output files.
data {
  int<lower=1> N;                         // training rows (state x forecast date, target observed)
  int<lower=1> S;                         // states
  array[N] int<lower=1, upper=S> s;
  array[N] int<lower=0> y;                // admissions in the target week
  vector[N] off;                          // log(1 + admissions in the latest known week)
  vector[N] d1;                           // latest weekly change in log admissions
  vector[N] d2;                           // the change one week earlier
  int<lower=0, upper=1> use_ww;
  vector[N] lev;                          // wastewater level (stage 1, relative to the past year)
  vector<lower=0>[N] lev_sd;
  vector[N] chg;                          // wastewater change over the last 2 weeks
  int<lower=0> M;                         // forecast rows
  array[M] int<lower=1, upper=S> s_new;
  vector[M] off_new;
  vector[M] d1_new;
  vector[M] d2_new;
  vector[M] lev_new;
  vector<lower=0>[M] lev_sd_new;
  vector[M] chg_new;
}
parameters {
  real a0;
  real<lower=0> sa;
  vector[S] za;
  real b1;
  real b2;
  vector[use_ww] c1;
  vector[use_ww] c2;
  vector<lower=0>[use_ww] s1;
  vector<lower=0>[use_ww] s2;
  vector[use_ww ? S : 0] z1;
  vector[use_ww ? S : 0] z2;
  vector[use_ww ? N : 0] lev_z;
  real mu_isp;
  real<lower=0> tau_isp;
  vector[S] z_isp;
}
transformed parameters {
  vector[S] phi = inv_square(exp(mu_isp + tau_isp * z_isp));
}
model {
  vector[N] eta = off + a0 + sa * za[s] + b1 * d1 + b2 * d2;
  if (use_ww) {
    eta += (c1[1] + s1[1] * z1[s]) .* (lev + lev_sd .* lev_z) + (c2[1] + s2[1] * z2[s]) .* chg;   // kept out of the output files
    lev_z ~ std_normal();
    c1 ~ normal(0, 1); c2 ~ normal(0, 1);
    s1 ~ normal(0, 0.5); s2 ~ normal(0, 0.5);
    z1 ~ std_normal(); z2 ~ std_normal();
  }
  a0 ~ normal(0, 1);
  sa ~ normal(0, 0.5);
  za ~ std_normal();
  b1 ~ normal(0, 1);
  b2 ~ normal(0, 1);
  mu_isp ~ normal(-1, 1);
  tau_isp ~ normal(0, 0.5);
  z_isp ~ std_normal();
  y ~ neg_binomial_2_log(eta, phi[s]);
}
generated quantities {
  array[M] int y_new;
  {
    vector[M] eta = off_new + a0 + sa * za[s_new] + b1 * d1_new + b2 * d2_new;
    if (use_ww) {
      vector[M] lt = to_vector(normal_rng(lev_new, lev_sd_new));
      eta += (c1[1] + s1[1] * z1[s_new]) .* lt + (c2[1] + s2[1] * z2[s_new]) .* chg_new;
    }
    for (m in 1:M) y_new[m] = neg_binomial_2_log_rng(fmin(eta[m], 15), phi[s_new[m]]);
  }
}
