# Progress of the site-loss run on the Tulane PC (Windows): jobs done, last runner events, stage 1 fits left.
# Usage, from analysis/:  Rscript remote/progress_windows.R
suppressPackageStartupMessages(library(data.table))
done <- readLines("local_run/queue_done.txt")
log <- readLines("local_run/logs/runner.log")
cat(sprintf("== %s, jobs done: %d, failures logged: %d\n", format(Sys.time(), "%F %H:%M"), length(done), sum(grepl("FAIL", log))))
writeLines(tail(log, 5))
fs <- Sys.glob("stage2/siteloss/features/*.rds")
x <- rbindlist(lapply(fs, function(f) { r <- tryCatch(readRDS(f), error = function(e) NULL)
  if (is.null(r)) return(data.table(file = basename(f), rows = 0L, tech = 0L, secs = NA_real_))
  data.table(file = basename(f), rows = nrow(r), tech = sum(!is.na(r$error) & !grepl("^fewer", r$error)),
             secs = median(tail(r$seconds, 50))) }))
x[, left := 2660L - rows + tech]
left <- sum(x$left) + 2660L * (53L - length(fs))
cat(sprintf("== site-loss stage 1 fits left: %d in %d unfinished files\n", left, sum(x$left > 0)))
if (any(x$left > 0)) print(x[left > 0, .(file, rows, tech, left)], row.names = FALSE)
cat(sprintf("== site-loss forecast files: %d of 54 (53 scenarios plus D)\n", length(Sys.glob("stage2/siteloss/scores/*.rds"))))
