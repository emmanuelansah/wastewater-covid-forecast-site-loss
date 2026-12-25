# Step 22: sensitivity of the main intervals (RQ1, RQ1b) to the bootstrap block length (S2-D12).
# Light. Run from analysis/ after script 14:  Rscript scripts/22_block_sensitivity.R
# Writes stage2/tables/block_sensitivity.csv.
suppressPackageStartupMessages(library(data.table))
fc <- readRDS("stage2/scored_forecasts.rds")
res <- rbindlist(lapply(c(1, 4, 6, 8, 12), function(bw) {
  Sys.setenv(BLOCK_WEEKS = bw)
  source(file.path(dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)))), "lib_boot.R"))
  set.seed(20261104)
  rbindlist(lapply(list(c("WR", 0), c("WO", 0), c("WR", 4)), function(z) {
    x <- merge(fc[model == z[1] & blackout == as.integer(z[2]), .(state, origin, h, m = wis_log)],
               fc[model == "A" & blackout == as.integer(z[2]), .(state, origin, h, a = wis_log)], by = c("state", "origin", "h"))
    x[, {
      idx <- split(seq_len(.N), origin)
      boot <- replicate(1000, { i <- unlist(idx[as.character(resample_dates(origin))]); sum(m[i]) / sum(a[i]) })
      .(rel = sum(m) / sum(a), lo = quantile(boot, 0.05), hi = quantile(boot, 0.95))
    }, by = h][, `:=`(model = z[1], blackout = as.integer(z[2]), block_weeks = bw)]
  }))
}))
fwrite(res, "stage2/tables/block_sensitivity.csv")
print(dcast(res, model + blackout + h ~ block_weeks, value.var = c("lo", "hi"))[, lapply(.SD, function(v) if (is.numeric(v)) round(v, 3) else v)])
