# Weibull probability plot and reliability curves.

# percent-failed breaks on the Weibull scale, chosen from the range of F shown
weibull_axis <- function(F) {
  F <- F[is.finite(F) & F > 0 & F < 1]
  lo <- if (length(F)) min(F) else 0.001; hi <- if (length(F)) max(F) else 0.99
  cand <- c(0.0001, 0.0002, 0.0005, 0.001, 0.002, 0.005, 0.01, 0.02, 0.05, 0.1, 0.2, 0.3, 0.5, 0.7, 0.9, 0.99)
  br <- cand[cand >= lo / 3 & cand <= min(0.999, hi * 1.5)]
  if (length(br) < 3) br <- cand[cand >= 0.001 & cand <= 0.9]
  list(breaks = weibull_y(br), labels = ifelse(br < 0.01, paste0(100 * br, "%"), paste0(round(100 * br), "%")))
}

log_breaks <- function(xr) {
  lo <- floor(log10(max(xr[1], 1e-6))); hi <- ceiling(log10(xr[2]))
  b <- as.vector(outer(c(1, 2, 5), 10^(lo:hi)))
  b <- b[b >= xr[1] / 1.5 & b <= xr[2] * 1.5]
  if (length(b) > 8) b <- as.vector(outer(c(1, 3), 10^(lo:hi)))
  b[b >= xr[1] / 1.5 & b <= xr[2] * 1.5]
}

#' Weibull probability plot
#'
#' Age on a log axis, percent failed on the Weibull scale, so a Weibull
#' population is a straight line with slope `beta`. Points are the
#' nonparametric estimate (Kaplan-Meier by default, which is right for a fleet
#' with staggered entry; or median ranks, the hand-calculation positions) and
#' the line is the fit with its confidence band. A strip above the plot shows
#' the still-running units at their age today, so the eye sees how much of the
#' fleet has not failed yet. Several fits (from `fit_weibull(by = )`) draw as
#' several lines; `colour` and `facet` pick which factor does what.
#'
#' @param x A `weibull_fit`, `weibull_fits` or `weibull_bayes` object.
#' @param conf_level Band level; `NULL` for no band.
#' @param points `"km"`, `"ranks"` or `"none"` (`TRUE`/`FALSE` also work).
#' @param point_bounds Draw the points' own bounds (KM log-log, or 5-95 % ranks).
#' @param max_points Thin the points to about this many per group.
#' @param t_range Age range to draw the line over (default: the data).
#' @param colour,facet For multi-factor fits: which factor sets the colour and
#'   which the panels.
#' @param censored Draw the still-running strip.
#' @param title Plot title.
#' @param ... Ignored.
#' @return A ggplot object.
#' @export
#' @examples
#' weibull_plot(fit_weibull(camera_intervals))
#' weibull_plot(fit_weibull(camera_intervals, by = "climate"))
#' weibull_plot(fit_weibull(bench_test, time = "hours", unit = "hours"),
#'              points = "ranks", point_bounds = TRUE)
weibull_plot <- function(x, conf_level = 0.90, points = "km", point_bounds = FALSE, max_points = 60, t_range = NULL, colour = NULL, facet = NULL,
                         censored = TRUE, title = "Weibull probability plot", ...) {
  points <- if (isTRUE(points)) "km" else if (isFALSE(points)) "none" else match.arg(points, c("km", "ranks", "none"))
  fits <- if (inherits(x, "weibull_fits")) unclass(x) else list(x)
  names(fits) <- vapply(fits, function(f) f$group %||% "all", character(1))
  by <- attr(x, "by")
  for (v in c(colour, facet)) if (!v %in% by) stop(sprintf("'%s' is not one of the grouping factors (%s)", v, paste(by, collapse = ", ")), call. = FALSE)
  add_vars <- function(d, f) { for (v in names(f$group_vars)) d[[v]] <- f$group_vars[[v]]; d }
  lines <- list(); pts <- list(); cens <- list(); n_cens <- 0
  for (g in names(fits)) {
    f <- fits[[g]]; ld <- as.data.frame(f$data)
    obs <- ld$lower[is.finite(ld$lower) & ld$lower > 0]
    if (censored) {
      rc <- ld[ld$type == "right" & is.finite(ld$lower) & ld$lower > 0, , drop = FALSE]
      if (nrow(rc)) { ages <- rep(rc$lower, pmax(1L, as.integer(round(rc$weight)))); n_cens <- n_cens + length(ages); cens[[g]] <- add_vars(data.frame(t = ages, group = g), f) }
    }
    tr <- t_range %||% c(max(min(obs), 1), max(obs))
    tt <- exp(seq(log(tr[1]), log(tr[2]), length.out = 100))
    pr <- predict(f, tt, type = "F", conf_level = if (!is.null(conf_level) && all(is.finite(f$cov))) conf_level else NULL)
    if (!"lower" %in% names(pr)) { pr$lower <- NA_real_; pr$upper <- NA_real_ }
    pr$group <- g; lines[[g]] <- add_vars(pr, f)
    if (points != "none") {
      if (points == "ranks" && all(ld$type %in% c("exact", "right"))) {
        w <- pmax(1L, as.integer(round(ld$weight)))
        mr <- median_ranks(rep(ld$lower, w), event = rep(as.integer(ld$type == "exact"), w))
        mr <- mr[mr$event == 1, , drop = FALSE]
        pd <- data.frame(t = mr$time, F = mr$median_rank, lo = mr$rank_5, hi = mr$rank_95)
      } else {
        km <- kaplan_meier(f$data)
        pd <- data.frame(t = km$time, F = km$F, lo = km$lower, hi = km$upper)
      }
      if (nrow(pd) > max_points) pd <- pd[unique(round(seq(1, nrow(pd), length.out = max_points))), , drop = FALSE]
      pd$group <- g; pts[[g]] <- add_vars(pd, f)
    }
  }
  L <- do.call(rbind, lines); P <- if (length(pts)) do.call(rbind, pts) else NULL
  L$y <- weibull_y(L$estimate); L$ylo <- weibull_y(L$lower); L$yhi <- weibull_y(L$upper)
  if (!is.null(P)) { P$y <- weibull_y(P$F); P$ylo <- weibull_y(P$lo); P$yhi <- weibull_y(P$hi) }
  ax <- weibull_axis(c(L$estimate, if (!is.null(P)) P$F))
  multi <- length(fits) > 1; cv <- colour %||% "group"
  p <- ggplot2::ggplot()
  if (any(is.finite(L$ylo))) {
    p <- p + if (multi) ggplot2::geom_ribbon(data = L, ggplot2::aes(x = .data$t, ymin = .data$ylo, ymax = .data$yhi, fill = .data[[cv]], group = .data$group), alpha = 0.15) else
      ggplot2::geom_ribbon(data = L, ggplot2::aes(x = .data$t, ymin = .data$ylo, ymax = .data$yhi), alpha = 0.15, fill = "steelblue")
  }
  if (!is.null(P) && point_bounds) {
    Pb <- P[is.finite(P$ylo) & is.finite(P$yhi), , drop = FALSE]
    p <- p + if (multi) ggplot2::geom_errorbar(data = Pb, ggplot2::aes(x = .data$t, ymin = .data$ylo, ymax = .data$yhi, colour = .data[[cv]]), width = 0, alpha = 0.5) else
      ggplot2::geom_errorbar(data = Pb, ggplot2::aes(x = .data$t, ymin = .data$ylo, ymax = .data$yhi), width = 0, colour = "grey60")
  }
  if (!is.null(P)) {
    p <- p + if (multi) ggplot2::geom_point(data = P, ggplot2::aes(x = .data$t, y = .data$y, colour = .data[[cv]]), size = 1.4, alpha = 0.8) else
      ggplot2::geom_point(data = P, ggplot2::aes(x = .data$t, y = .data$y), size = 1.4, alpha = 0.8, colour = "grey30")
  }
  p <- p + if (multi) ggplot2::geom_line(data = L, ggplot2::aes(x = .data$t, y = .data$y, colour = .data[[cv]], group = .data$group), linewidth = 0.8) else
    ggplot2::geom_line(data = L, ggplot2::aes(x = .data$t, y = .data$y), linewidth = 0.8, colour = "steelblue4")
  if (censored && length(cens)) {
    C <- do.call(rbind, cens)
    per_dot <- max(1L, as.integer(ceiling(nrow(C) / 1500)))
    keep <- unlist(lapply(split(seq_len(nrow(C)), C$group), function(i) i[unique(round(seq(1, length(i), length.out = max(1, ceiling(length(i) / per_dot)))))]))
    C <- C[sort(keep), , drop = FALSE]
    y_top <- max(c(ax$breaks, L$y, if (!is.null(P)) P$y), na.rm = TRUE)
    strip_lo <- y_top + 0.35; strip_hi <- strip_lo + 0.9
    C$y <- strip_lo + 0.12 + 0.66 * (((seq_len(nrow(C)) * 7919L) %% 101L) / 100)
    p <- p + ggplot2::annotation_custom(grid::rectGrob(gp = grid::gpar(fill = "grey95", col = NA)), xmin = -Inf, xmax = Inf, ymin = strip_lo, ymax = strip_hi)
    p <- p + if (multi) ggplot2::geom_point(data = C, ggplot2::aes(x = .data$t, y = .data$y, colour = .data[[cv]]), size = 0.6, alpha = 0.35, shape = 16, show.legend = FALSE) else
      ggplot2::geom_point(data = C, ggplot2::aes(x = .data$t, y = .data$y), size = 0.6, alpha = 0.35, shape = 16, colour = "grey25")
    lab <- data.frame(t = min(L$t), y = strip_hi + 0.12, txt = sprintf("still running: %s units, 1 dot = %s", fmt_n(n_cens), fmt_n(per_dot)))
    if (!is.null(facet)) {
      cnt <- vapply(split(cens, vapply(cens, function(d) d[[facet]][1], character(1))), function(l) sum(vapply(l, nrow, integer(1))), numeric(1))
      lab <- data.frame(t = min(L$t), y = strip_hi + 0.12, txt = sprintf("still running: %s, 1 dot = %s", fmt_n(cnt), per_dot)); lab[[facet]] <- names(cnt)
    }
    p <- p + ggplot2::geom_text(data = lab, ggplot2::aes(x = .data$t, y = .data$y, label = .data$txt), hjust = 0, vjust = 0, size = 3, colour = "grey35")
  }
  xr <- range(L$t)
  sub <- if (multi) {
    txt <- vapply(fits, function(f) sprintf("%s: beta %.2f, eta %s", f$group %||% "all", f$beta, fmt_n(f$eta)), character(1))
    if (length(txt) > 6) txt <- c(txt[1:6], sprintf("... %d more", length(txt) - 6))
    paste(txt, collapse = " | ")
  } else {
    f <- fits[[1]]
    sprintf("beta = %.3f, eta = %s %s%s; %s failures / %s units", f$beta, fmt_n(f$eta), f$unit,
            if (inherits(f, "weibull_bayes")) " (posterior medians, credible band)" else "", fmt_n(f$n_fail), fmt_n(f$n))
  }
  p <- p + ggplot2::scale_x_continuous(trans = "log10", breaks = log_breaks(xr), labels = function(b) format(b, big.mark = ",", trim = TRUE, scientific = FALSE)) +
    ggplot2::scale_y_continuous(breaks = ax$breaks, labels = ax$labels) +
    ggplot2::labs(x = paste0("age (", fits[[1]]$unit, ", log scale)"), y = "percent failed (Weibull scale)", title = title, subtitle = sub,
                  caption = if (points == "ranks") "points: median ranks (Johnson-adjusted)" else if (points == "km") "points: Kaplan-Meier" else NULL) +
    ggplot2::theme_minimal(base_size = 11) + ggplot2::theme(panel.grid.minor = ggplot2::element_blank())
  if (multi) p <- p + ggplot2::labs(colour = if (cv == "group") paste(by, collapse = " x ") else cv, fill = if (cv == "group") paste(by, collapse = " x ") else cv)
  if (!is.null(facet)) p <- p + ggplot2::facet_wrap(ggplot2::vars(.data[[facet]]))
  p
}

#' Reliability or unreliability curves
#'
#' `F(t)` or `S(t)` against age on linear axes, with bands, for one fit or
#' several.
#'
#' @param x A `weibull_fit` or `weibull_fits`.
#' @param type `"F"` (fraction failed) or `"S"` (surviving).
#' @param t_max Age to draw to (default: the longest observed age).
#' @param conf_level Band level; `NULL` for none.
#' @param facet One panel per group.
#' @param ... Ignored.
#' @return A ggplot object.
#' @export
#' @examples
#' reliability_plot(fit_weibull(camera_intervals, by = "climate"))
reliability_plot <- function(x, type = c("F", "S"), t_max = NULL, conf_level = 0.90, facet = FALSE, ...) {
  type <- match.arg(type)
  fits <- if (inherits(x, "weibull_fits")) unclass(x) else list(x)
  names(fits) <- vapply(fits, function(f) f$group %||% "all", character(1))
  D <- do.call(rbind, lapply(names(fits), function(g) {
    f <- fits[[g]]; ld <- as.data.frame(f$data)
    tm <- t_max %||% max(ld$lower[is.finite(ld$lower)])
    pr <- predict(f, seq(0, tm, length.out = 200), type = type, conf_level = if (!is.null(conf_level) && all(is.finite(f$cov))) conf_level else NULL)
    if (!"lower" %in% names(pr)) { pr$lower <- NA_real_; pr$upper <- NA_real_ }
    pr$group <- g; pr
  }))
  multi <- length(fits) > 1
  p <- ggplot2::ggplot(D, ggplot2::aes(x = .data$t, y = .data$estimate, group = .data$group))
  if (any(is.finite(D$lower))) p <- p + if (multi) ggplot2::geom_ribbon(ggplot2::aes(ymin = .data$lower, ymax = .data$upper, fill = .data$group), alpha = 0.15) else
    ggplot2::geom_ribbon(ggplot2::aes(ymin = .data$lower, ymax = .data$upper), alpha = 0.15, fill = "steelblue")
  p <- p + if (multi) ggplot2::geom_line(ggplot2::aes(colour = .data$group), linewidth = 0.8) else ggplot2::geom_line(colour = "steelblue4", linewidth = 0.8)
  if (isTRUE(facet) && multi) p <- p + ggplot2::facet_wrap(ggplot2::vars(.data$group))
  p + ggplot2::scale_y_continuous(labels = function(v) paste0(round(100 * v), "%")) +
    ggplot2::labs(x = paste0("age (", fits[[1]]$unit, ")"), y = if (type == "F") "fraction failed" else "fraction surviving",
                  title = if (type == "F") "Unreliability F(t)" else "Reliability S(t)",
                  colour = if (multi) paste(attr(x, "by"), collapse = " x ") else NULL, fill = if (multi) paste(attr(x, "by"), collapse = " x ") else NULL) +
    ggplot2::theme_minimal(base_size = 11)
}

#' @export
plot.weibull_fit <- function(x, ...) weibull_plot(x, ...)

#' @export
plot.weibull_fits <- function(x, ...) weibull_plot(x, ...)
