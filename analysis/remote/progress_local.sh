#!/bin/bash
# Progress of the queue runner on Linux: is it alive, last events, site-loss fits left, CPU temperature.
# Usage, from analysis/:  bash remote/progress_local.sh
cd "$(dirname "$0")/.." || exit 1
export R_LIBS_USER=${R_LIBS_USER:-~/R/x86_64-pc-linux-gnu-library/4.6}
echo "== $(date '+%F %H:%M'), runner: $(pgrep -f run_queue_local.sh >/dev/null && echo running || echo NOT running)"
echo "== jobs done: $(wc -l < local_run/queue_done.txt), failures logged: $(grep -c FAIL local_run/logs/runner.log)"
tail -n 3 local_run/logs/runner.log
Rscript -e '
suppressPackageStartupMessages(library(data.table))
fs <- Sys.glob("stage2/siteloss/features/*.rds")
x <- rbindlist(lapply(fs, function(f) { r <- readRDS(f)
  data.table(rows = nrow(r), tech = sum(!is.na(r$error) & !grepl("^fewer", r$error))) }))
left <- sum(2660 - x$rows + x$tech) + 2660 * (53 - length(fs))
cat(sprintf("== site-loss stage 1 fits left: %d (about %.0f hours at 7.5 s per fit)\n", left, left * 7.5 / 3600))
cat(sprintf("== site-loss forecast files: %d of 54\n", length(Sys.glob("stage2/siteloss/scores/*.rds"))))'
echo "== CPU $(( $(cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | sort -n | tail -1) / 1000 )) C"
