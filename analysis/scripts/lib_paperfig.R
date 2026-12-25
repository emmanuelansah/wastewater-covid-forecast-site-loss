# Paper versions of the figures: the same plots without the plain-words caption
# and without the overall question-style title (the manuscript caption does that job).
# Active only when the environment variable PAPER_FIGS=1; writes to paper_figures/.
# The canvas is shrunk by PAPER_SCALE (default 0.62) so that text and lines are
# larger relative to the plot once the figure is scaled to a journal column.
paper_save <- function(name, p, w, h) {
  eid_save(name, p, w, h)
  if (Sys.getenv("PAPER_FIGS") != "1") return(invisible(NULL))
  dir.create("paper_figures", showWarnings = FALSE)
  if (inherits(p, "patchwork")) {
    p$patches$annotation$caption <- NULL
    p$patches$annotation$title <- NULL
    if (length(p$patches$plots) == 0) p <- p + theme(plot.title = element_blank())
  } else {
    p <- p + theme(plot.title = element_blank(), plot.caption = element_blank())
  }
  k <- as.numeric(Sys.getenv("PAPER_SCALE", "0.62"))
  # figures with long legends or panel titles need a little more room
  wider <- c("29_siteloss_curves.png", "32_vintage_check.png", "33_pit_histograms.png",
             "34_siteloss_coverage.png", "35_calibration_rerun.png")
  if (basename(name) %in% wider) k <- max(k, 0.8)
  ggsave(file.path("paper_figures", basename(name)), p, width = w * k, height = h * k, dpi = 300, bg = "white")
  cat("wrote paper figure", basename(name), "\n")
}

# EID submission versions (Emerging Infectious Diseases rules): active when EID_FIGS=1,
# written to eid_figures/. No title or caption in the image, sans-serif text at 10 pt
# (Arial, as EID requires; install it if missing), terms matching the manuscript
# (wastewater, admissions-only), at most 6.7 in on each side and at least 5 in wide,
# 600 dpi TIFF (LZW) for submission plus a 300 dpi PNG preview. A patchwork of separate
# panels is saved as one file per panel (name_A, name_B), since EID uploads panels separately.
eid_relabel <- function(x) {
  if (!is.character(x)) return(x)
  rep <- c(" (greedy, Kaur-style)" = "",
           "hospital-only (A)" = "admissions-only", "with sewage, real time (WR)" = "wastewater\n(real time)",
           "with sewage, oracle (WO)" = "wastewater\n(oracle)", "flat baseline (P)" = "reference forecast",
           "percent of outcomes inside the 80% range" = "% inside the 80% interval",
           "every sample, the moment it is taken (oracle)" = "oracle (every sample on collection day)",
           "published sewage results only (real time)" = "real time (published results)",
           "sites with most non-detects first" = "lowest share of detectable samples first",
           "smallest sites first" = "smallest population served first",
           "percent of the state's residents living where sewage is tested" = "% of residents living where wastewater is tested",
           "flat baseline" = "reference forecast",
           "sewage sites" = "wastewater sites", "Sewage" = "Wastewater", "sewage" = "wastewater",
           "hospital-only" = "admissions-only", "hospital only" = "admissions only",
           "hospital numbers" = "admissions",
           "CDC Verily" = "CDC contract laboratory (Verily)",
           "State Territory" = "state or territorial laboratory")
  for (k in names(rep)) x <- gsub(k, rep[[k]], x, fixed = TRUE)
  x <- sub("^1 week\\(s\\)", "1 week", x)
  gsub("week(s)", "weeks", x, fixed = TRUE)
}
eid_relabel_df <- function(d) {
  if (!is.data.frame(d)) return(d)
  for (v in names(d)) {
    if (is.factor(d[[v]])) levels(d[[v]]) <- eid_relabel(levels(d[[v]]))
    else if (is.character(d[[v]])) d[[v]] <- eid_relabel(d[[v]])
  }
  d
}
eid_prepare <- function(q) {
  # q is a plain ggplot. Only displayed text is relabelled (legend and axis labels of discrete
  # scales, facet strips, titles), never the data, so manual colour values still match.
  for (sc in q$scales$scales) {
    if (is.character(sc$name)) sc$name <- eid_relabel(sc$name)
    if (inherits(sc, "ScaleDiscrete")) {
      if (is.character(sc$labels)) sc$labels <- eid_relabel(sc$labels)
      else if (inherits(sc$labels, "waiver")) sc$labels <- function(b) eid_relabel(as.character(b))
    }
  }
  f <- q$facet
  if (!inherits(f, "FacetNull")) { pr <- f$params; pr$labeller <- ggplot2::as_labeller(eid_relabel); f$params <- pr }
  labs_now <- q$labels
  if (length(labs_now)) {
    keep <- Filter(is.character, as.list(labs_now))
    if (length(keep)) q <- q + do.call(labs, lapply(keep, eid_relabel))
  }
  q + theme(plot.title = element_blank(), plot.subtitle = element_blank(), plot.caption = element_blank(),
            text = element_text(family = "Arial", size = 10),
            axis.text = element_text(size = 10), axis.title = element_text(size = 10),
            legend.text = element_text(size = 10), legend.title = element_text(size = 10),
            strip.text = element_text(size = 10, face = "bold"))
}
eid_write <- function(stem, p, w, h) {
  W <- 6.5; H <- h * W / w
  if (H > 6.7) { W <- max(5, W * 6.7 / H); H <- h * W / w }
  ggsave(file.path("eid_figures", paste0(stem, ".tif")), p, width = W, height = H, dpi = 600,
         bg = "white", device = "tiff", compression = "lzw")
  ggsave(file.path("eid_figures", paste0(stem, ".png")), p, width = W, height = H, dpi = 300, bg = "white")
  cat("wrote EID figure", stem, sprintf("(%.2f x %.2f in)\n", W, H))
}
eid_two_row <- function(stem, q) {
  if (stem %in% c("27_calibration", "29_siteloss_curves", "34_siteloss_coverage", "35_calibration_rerun"))
    q <- q + guides(colour = guide_legend(nrow = 2, byrow = TRUE, title.position = "top"), shape = guide_legend(nrow = 2, byrow = TRUE, title.position = "top"))
  q
}
eid_save <- function(name, p, w, h) {
  if (Sys.getenv("EID_FIGS") != "1") return(invisible(NULL))
  dir.create("eid_figures", showWarnings = FALSE)
  stem <- sub("\\.png$", "", basename(name))
  if (inherits(p, "patchwork")) {
    n <- length(p)
    if (n == 1) eid_write(stem, eid_two_row(stem, eid_prepare(p[[1]])), w, h)
    else for (i in seq_len(n)) eid_write(paste0(stem, "_", LETTERS[i]), eid_prepare(p[[i]]), w / n * 1.25, h)
  } else eid_write(stem, eid_two_row(stem, eid_prepare(p)), w, h)
}
