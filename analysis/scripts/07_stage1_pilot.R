# Step 7 (M1): stage 1 pilot. Fits one state with one engine on the full study window.
# Usage (from analysis/):  Rscript scripts/07_stage1_pilot.R CA stan
# Writes stage1/pilot/<state>_<engine>.rds

args <- commandArgs(trailingOnly = TRUE)
st <- args[1]; engine <- args[2]
script_dir <- dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE))))
source(file.path(script_dir, "lib_stage1.R"))

ww <- readRDS("data/interim/ww_samples.rds")
p <- prepare_state(ww, st)
cat(sprintf("%s: %d samples (%d below detection), %d site-methods, %d weeks\n", st, nrow(p$d),
            sum(p$d$cens), max(p$d$key_id), length(p$weeks)))

t0 <- Sys.time()
res <- if (engine == "inla") fit_inla(p) else fit_stan(p, file.path(script_dir, "stan", "stage1.stan"))
res$seconds <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
res$state <- st; res$engine <- engine
res$n <- c(samples = nrow(p$d), censored = sum(p$d$cens), series = max(p$d$key_id))

dir.create("stage1/pilot", showWarnings = FALSE, recursive = TRUE)
saveRDS(res, sprintf("stage1/pilot/%s_%s.rds", st, engine))
cat(sprintf("%s %s done in %.0f s\n", st, engine, res$seconds))
print(res$hyper)
str(res$diagnostics)
