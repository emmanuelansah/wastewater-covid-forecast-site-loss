#!/bin/bash
# Queue runner: runs the job lines of local_run/queue.txt, several at a time, at low priority, honouring BARRIER lines.
# Rules: jobs are lines in local_run/queue.txt, finished jobs go to local_run/queue_done.txt,
# a job that fails 3 times is skipped, "BARRIER" waits for every job above it. Scripts resume from saved files.
# Runs PARALLEL jobs at once (default 1: each Stan fit already uses 4 chains on the 4 threads), at low priority,
# and stops when nothing is left.
# Usage, from analysis/:  nohup bash remote/run_queue_local.sh > local_run/logs/runner.out 2>&1 &

cd "$(dirname "$0")/.." || exit 1
export R_LIBS_USER=${R_LIBS_USER:-~/R/x86_64-pc-linux-gnu-library/4.6}
PARALLEL=${PARALLEL:-1}
Q=local_run
mkdir -p $Q/logs
touch $Q/queue.txt $Q/queue_done.txt $Q/queue_failed.txt

run_one() {
  job="$1"
  name=$(echo "$job" | tr ' /;:' '____')   # ':' is not allowed in Windows file names
  echo "$(date '+%F %T') start $job" >> $Q/logs/runner.log
  if nice -n 15 Rscript "scripts/${job%% *}" ${job#* } >> "$Q/logs/$name.log" 2>&1; then
    echo "$job" >> $Q/queue_done.txt
    echo "$(date '+%F %T') done  $job" >> $Q/logs/runner.log
  else
    echo "$job" >> $Q/queue_failed.txt
    echo "$(date '+%F %T') FAIL  $job (see $Q/logs/$name.log)" >> $Q/logs/runner.log
  fi
}
export -f run_one
export Q

echo "$(date '+%F %T') local runner started (parallel $PARALLEL)" >> $Q/logs/runner.log
while true; do
  pending=$(grep -v '^\s*$' $Q/queue.txt | grep -v '^#' | while read -r job; do
    if [ "$job" = "BARRIER" ]; then [ -n "$found" ] && break; continue; fi
    grep -qxF "$job" $Q/queue_done.txt && continue
    [ "$(grep -cxF "$job" $Q/queue_failed.txt)" -ge 3 ] && continue
    found=1
    echo "$job"
  done)
  [ -z "$pending" ] && { echo "$(date '+%F %T') queue empty, runner stops" >> $Q/logs/runner.log; break; }
  echo "$pending" | xargs -d '\n' -P "$PARALLEL" -I{} bash -c 'run_one "$1"' _ {}
done
