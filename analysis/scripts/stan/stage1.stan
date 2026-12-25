// Stage 1: weekly state virus level from site samples, with left-censoring at the
// detection limit, site-method offsets and noise that depends on population served.
// v2 (31 Oct 2026): offsets sum to zero so the level is identified, and the weekly level is
// written directly (centred) because every week has many samples. v1 did not converge.
data {
  int<lower=3> W;                         // weeks
  int<lower=1> K;                         // site-method series
  int<lower=0> No;                        // samples above the detection limit
  int<lower=0> Nc;                        // samples at or below the detection limit
  array[No] int<lower=1, upper=W> wo;
  array[No] int<lower=1, upper=K> ko;
  vector[No] yo;                          // log concentration
  vector[No] po;                          // log(population served / 100,000)
  array[Nc] int<lower=1, upper=W> wc;
  array[Nc] int<lower=1, upper=K> kc;
  vector[Nc] Lc;                          // log detection limit
  vector[Nc] pc;
  real ybar;
}
parameters {
  vector[W] mu;                           // weekly state level, second-order random walk
  real<lower=0> s_rw;
  sum_to_zero_vector[K] zb;
  real<lower=0> s_b;
  real a0;
  real a1;
}
model {
  vector[K] b = s_b * zb;
  mu[1] ~ normal(ybar, 5);
  mu[2] - mu[1] ~ normal(0, 1);
  mu[3:W] - 2 * mu[2:(W - 1)] + mu[1:(W - 2)] ~ normal(0, s_rw);
  s_rw ~ normal(0, 0.3);
  s_b ~ normal(0, 5);
  zb ~ normal(0, 1);
  a0 ~ normal(0, 1.5);
  a1 ~ normal(0, 0.5);
  yo ~ normal(mu[wo] + b[ko], exp(a0 + a1 * po));
  target += normal_lcdf(Lc | mu[wc] + b[kc], exp(a0 + a1 * pc));
}
