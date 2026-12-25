# Moving-block bootstrap over forecast dates (S2-D12). Consecutive forecast weeks are autocorrelated, so
# dates are resampled in blocks of about BLOCK_WEEKS weeks (6 by default; set the environment variable
# BLOCK_WEEKS for a sensitivity run). Returns a resampled vector of dates of the same length.
BLOCK_WEEKS <- as.numeric(Sys.getenv("BLOCK_WEEKS", "6"))
resample_dates <- function(o) {
  o <- sort(unique(o)); n <- length(o)
  step <- if (n > 1) median(as.numeric(diff(o))) / 7 else 1
  L <- min(n, max(1L, as.integer(round(BLOCK_WEEKS / step))))
  starts <- sample.int(n - L + 1L, ceiling(n / L), replace = TRUE)
  o[unlist(lapply(starts, function(s) s:(s + L - 1L)))[seq_len(n)]]
}
