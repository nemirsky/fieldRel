# Nonparametric companions of the Weibull fit: Kaplan-Meier, Nelson-Aalen,
# hazard tables and plots, median ranks and rank regression.

#' Kaplan-Meier estimate of the fraction failed
#'
#' The nonparametric curve the Weibull fit is checked against: the fraction
#' failed by age, with suspensions in the denominator until the day they leave.
#' Log-log (Greenwood) bounds.
#'
#' @param x An `fr_intervals` table / data frame, or `fr_lifedata`.
#' @param time,event,event_value Columns for data frames.
#' @param conf_level Confidence level.
#' @param at_censor Keep rows at censoring-only times (`FALSE`: event times only).
#' @return A data frame of class `km_estimate`: `time`, `n_risk`, `n_event`,
#'   `n_censor`, `S`, `F`, `se`, `lower`, `upper` (bounds on `F`).
#' @seealso [km_at()], [nelson_aalen()], [weibull_plot()]
#' @export
#' @examples
#' km <- kaplan_meier(camera_intervals)
#' km_at(km, c(365, 730))
kaplan_meier <- function(x, time = "runtime_days", event = "failed", event_value = 1, conf_level = 0.90, at_censor = FALSE) {
  ld <- as.data.frame(as_lifedata(x, time = time, event = event, event_value = event_value))
  t <- ifelse(ld$type %in% c("right", "exact"), ld$lower, ifelse(ld$type == "left", ld$upper / 2, (ld$lower + ld$upper) / 2))
  f <- ld$type != "right"; w <- ld$weight
  ok <- is.finite(t) & t > 0 & w > 0
  t <- t[ok]; f <- f[ok]; w <- w[ok]
  ut <- sort(unique(t))
  d <- as.numeric(tapply(w * f, factor(t, levels = ut), sum)); cns <- as.numeric(tapply(w * !f, factor(t, levels = ut), sum))
  n_risk <- sum(w) - c(0, cumsum(d + cns)[-length(ut)])
  S <- cumprod(ifelse(n_risk > 0, 1 - d / n_risk, 1))
  gw <- cumsum(ifelse(n_risk > d & n_risk > 0, d / (n_risk * (n_risk - d)), 0))
  z <- z_two_sided(conf_level)
  Sc <- pmin(pmax(S, 1e-12), 1 - 1e-12); v <- sqrt(gw) / abs(log(Sc))
  out <- data.frame(time = ut, n_risk = n_risk, n_event = d, n_censor = cns, S = S, F = 1 - S, se = S * sqrt(gw),
                    lower = 1 - Sc^exp(-z * v), upper = 1 - Sc^exp(z * v))
  out$lower[d == 0] <- NA; out$upper[d == 0] <- NA
  if (!at_censor) out <- out[d > 0, , drop = FALSE]
  rownames(out) <- NULL
  attr(out, "conf_level") <- conf_level; attr(out, "n") <- sum(w); attr(out, "unit") <- attr(ld, "unit") %||% "days"
  class(out) <- c("km_estimate", "data.frame")
  out
}

#' @export
print.km_estimate <- function(x, ...) {
  cat(sprintf("<Kaplan-Meier> %s units, %s failures at %d distinct ages (%s); %.0f%% log-log bounds on F\n",
              fmt_n(attr(x, "n")), fmt_n(sum(x$n_event)), nrow(x), attr(x, "unit"), 100 * attr(x, "conf_level")))
  d <- as.data.frame(x); d[c("S", "F", "se", "lower", "upper")] <- lapply(d[c("S", "F", "se", "lower", "upper")], round, 4)
  print(utils::head(d, 10), row.names = FALSE, ...)
  if (nrow(d) > 10) cat("# ...", nrow(d) - 10, "more ages; km_at(km, ages) reads it off\n")
  invisible(x)
}

#' Read the Kaplan-Meier curve at given ages
#'
#' @param km A `km_estimate`.
#' @param t Ages.
#' @return A data frame: `t`, `F`, `lower`, `upper`.
#' @export
km_at <- function(km, t) {
  idx <- findInterval(t, km$time)
  pick <- function(v) ifelse(idx == 0, NA_real_, v[pmax(idx, 1)])
  data.frame(t = t, F = ifelse(idx == 0, 0, km$F[pmax(idx, 1)]), lower = pick(km$lower), upper = pick(km$upper))
}

#' Nelson-Aalen cumulative hazard
#'
#' @inheritParams kaplan_meier
#' @return A data frame: `time`, `n_risk`, `n_event`, `H`, `se`, `lower`, `upper`.
#' @export
#' @examples
#' head(nelson_aalen(camera_intervals))
nelson_aalen <- function(x, time = "runtime_days", event = "failed", event_value = 1, conf_level = 0.90) {
  km <- kaplan_meier(x, time = time, event = event, event_value = event_value, conf_level = conf_level, at_censor = TRUE)
  inc <- ifelse(km$n_risk > 0, km$n_event / km$n_risk, 0)
  H <- cumsum(inc); se <- sqrt(cumsum(ifelse(km$n_risk > 0, km$n_event / km$n_risk^2, 0)))
  z <- z_two_sided(conf_level); Hc <- pmax(H, 1e-12)
  out <- data.frame(time = km$time, n_risk = km$n_risk, n_event = km$n_event, H = H, se = se, lower = Hc * exp(-z * se / Hc), upper = Hc * exp(z * se / Hc))
  out[km$n_event > 0, , drop = FALSE]
}

#' Hazard by age bin, with the Weibull hazard over it
#'
#' The bathtub curve read from the data: failures divided by the time at risk
#' in each age bin, as points, with the fitted Weibull hazard as a line. A
#' single Weibull is monotone, so an early-life mode shows as points falling
#' away above the line at the start, and a plateau as points flat where the
#' line keeps rising.
#'
#' @inheritParams kaplan_meier
#' @param fit Optional `weibull_fit` to draw over the points.
#' @param bins Number of equal-count age bins.
#' @param unit Time unit label.
#' @return `hazard_table()`: a data frame with `bin_start`, `bin_end`,
#'   `failures`, `exposure`, `hazard`, `lower`, `upper`. `hazard_plot()`: a ggplot.
#' @export
#' @examples
#' hazard_table(infant_intervals, bins = 8)
#' hazard_plot(infant_intervals, fit_weibull(infant_intervals), bins = 10)
hazard_table <- function(x, bins = 10, time = "runtime_days", event = "failed", event_value = 1, conf_level = 0.90) {
  ld <- as.data.frame(as_lifedata(x, time = time, event = event, event_value = event_value))
  t <- ifelse(ld$type == "right", ld$lower, ifelse(ld$type == "exact", ld$lower, (ld$lower + ld$upper) / 2)); f <- ld$type != "right"; w <- ld$weight
  br <- unique(stats::quantile(rep(t, pmax(1, round(w))), probs = seq(0, 1, length.out = bins + 1), names = FALSE)); br[1] <- 0
  if (length(br) < 3) stop("too few distinct ages for the bins", call. = FALSE)
  a <- br[-length(br)]; b <- br[-1]
  rows <- lapply(seq_along(a), function(k) {
    expo <- sum(w * pmax(0, pmin(t, b[k]) - a[k]))                           # time at risk inside the bin
    d <- sum(w[f & t > a[k] & t <= b[k]])
    alpha <- 1 - conf_level
    data.frame(bin_start = a[k], bin_end = b[k], failures = d, exposure = expo, hazard = if (expo > 0) d / expo else NA_real_,
               lower = if (expo > 0 && d > 0) stats::qchisq(alpha / 2, 2 * d) / (2 * expo) else 0,
               upper = if (expo > 0) stats::qchisq(1 - alpha / 2, 2 * (d + 1)) / (2 * expo) else NA_real_)
  })
  out <- do.call(rbind, rows); attr(out, "unit") <- attr(ld, "unit") %||% "days"
  out
}

#' @rdname hazard_table
#' @export
hazard_plot <- function(x, fit = NULL, bins = 10, time = "runtime_days", event = "failed", event_value = 1, conf_level = 0.90, unit = NULL) {
  ht <- hazard_table(x, bins = bins, time = time, event = event, event_value = event_value, conf_level = conf_level)
  unit <- unit %||% attr(ht, "unit")
  ht$mid <- (ht$bin_start + ht$bin_end) / 2
  p <- ggplot2::ggplot(ht, ggplot2::aes(x = .data$mid, y = .data$hazard)) +
    ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$lower, ymax = .data$upper), width = 0, colour = "grey60") +
    ggplot2::geom_point(size = 2, colour = "grey20")
  if (!is.null(fit)) {
    tt <- seq(max(ht$bin_start[1], 1), max(ht$bin_end), length.out = 200)
    p <- p + ggplot2::geom_line(data = data.frame(tt = tt, hz = predict(fit, tt, type = "h", conf_level = NULL)$estimate),
                                ggplot2::aes(x = .data$tt, y = .data$hz), colour = "steelblue4", linewidth = 0.9)
  }
  p + ggplot2::labs(x = paste0("age (", unit, ")"), y = paste0("hazard (failures per unit-", unit, ")"), title = "Hazard by age",
                    subtitle = if (!is.null(fit)) sprintf("points: %d equal-count bins with %.0f%% bounds; line: Weibull beta %.2f", bins, 100 * conf_level, fit$beta) else sprintf("%d equal-count bins with %.0f%% bounds", bins, 100 * conf_level)) +
    ggplot2::theme_minimal(base_size = 11)
}

#' Median ranks: the plotting positions of the hand calculation
#'
#' Sort the times, give every failure its rank (Johnson's adjusted rank when
#' suspensions sit between failures) and turn the rank into a plotting position
#' with Bernard's approximation (default), the exact beta median rank, or Hazen's
#' formula. The 5 % and 95 % ranks give the usual rank bounds. The points are what
#' a Weibull plot "by hand" is drawn from, and [rank_regression()] fits them.
#'
#' @param x A data frame (or `fr_intervals`), or a numeric vector of times.
#' @param time,event Column names (vector input: `event` is a 0/1 vector or
#'   `NULL` for all failures).
#' @param method `"bernard"`, `"exact"` or `"hazen"`.
#' @return A data frame of class `median_ranks` with `time`, `event`, `order`,
#'   `adjusted_rank`, `median_rank`, `rank_5`, `rank_95`, `ln_t`, `weibull_y`.
#' @export
#' @examples
#' median_ranks(bench_test, time = "hours")
#' plot(median_ranks(bench_test, time = "hours"))
median_ranks <- function(x, time = "runtime_days", event = "failed", method = c("bernard", "exact", "hazen")) {
  method <- match.arg(method)
  if (is.data.frame(x)) {
    check_cols(x, time, "x")
    tt <- as.numeric(x[[time]])
    ev <- if (is.character(event) && event %in% names(x)) as.integer(x[[event]] %in% 1) else rep(1L, length(tt))
  } else {
    tt <- as.numeric(x)
    ev <- if (is.null(event) || is.character(event)) rep(1L, length(tt)) else as.integer(as.numeric(event) %in% 1)
    if (length(ev) != length(tt)) stop("`event` must have one value per time", call. = FALSE)
  }
  ok <- is.finite(tt) & tt > 0
  tt <- tt[ok]; ev <- ev[ok]
  o <- order(tt, -ev); tt <- tt[o]; ev <- ev[o]
  N <- length(tt); adj <- rep(NA_real_, N); prev <- 0
  for (i in seq_len(N)) if (ev[i] == 1) { prev <- prev + (N + 1 - prev) / (N - i + 2); adj[i] <- prev }
  mr <- switch(method, bernard = (adj - 0.3) / (N + 0.4), exact = stats::qbeta(0.5, adj, N - adj + 1), hazen = (adj - 0.5) / N)
  out <- data.frame(time = tt, event = ev, order = seq_len(N), adjusted_rank = adj, median_rank = mr,
                    rank_5 = stats::qbeta(0.05, adj, N - adj + 1), rank_95 = stats::qbeta(0.95, adj, N - adj + 1), ln_t = log(tt), weibull_y = log(-log(1 - mr)))
  attr(out, "method") <- method; attr(out, "n") <- N
  class(out) <- c("median_ranks", "data.frame")
  out
}

#' @export
print.median_ranks <- function(x, digits = 4, ...) {
  cat(sprintf("<median ranks> %d units, %d failures, %d suspensions; %s positions, Johnson's adjusted ranks\n", attr(x, "n"), sum(x$event == 1), sum(x$event == 0), attr(x, "method")))
  d <- as.data.frame(x)
  for (cn in c("adjusted_rank", "median_rank", "rank_5", "rank_95", "ln_t", "weibull_y")) d[[cn]] <- round(d[[cn]], digits)
  print(d, row.names = FALSE, na.print = "-", ...)
  invisible(x)
}

#' @export
plot.median_ranks <- function(x, ...) {
  d <- as.data.frame(x); d <- d[d$event == 1, , drop = FALSE]
  rr <- stats::lm(weibull_y ~ ln_t, data = d)
  b <- unname(stats::coef(rr)[2]); eta <- exp(-unname(stats::coef(rr)[1]) / b)
  ax <- weibull_axis(d$median_rank)
  xr <- range(d$time); tt <- exp(seq(log(xr[1] * 0.8), log(xr[2] * 1.2), length.out = 50))
  line <- data.frame(t = tt, y = b * (log(tt) - log(eta)))
  d$ylo <- weibull_y(d$rank_5); d$yhi <- weibull_y(d$rank_95)
  ggplot2::ggplot(d, ggplot2::aes(x = .data$time, y = .data$weibull_y)) +
    ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$ylo, ymax = .data$yhi), width = 0, colour = "grey70") +
    ggplot2::geom_point(size = 2, colour = "grey20") +
    ggplot2::geom_line(data = line, ggplot2::aes(x = .data$t, y = .data$y), colour = "steelblue4") +
    ggplot2::scale_x_continuous(trans = "log10", breaks = log_breaks(xr)) +
    ggplot2::scale_y_continuous(breaks = ax$breaks, labels = ax$labels) +
    ggplot2::labs(x = "time (log scale)", y = "percent failed (Weibull scale)", title = "Median-rank plot",
                  subtitle = sprintf("%s positions with 5-95%% rank bounds; least-squares line: beta %.2f, eta %s", attr(x, "method"), b, fmt_n(eta))) +
    ggplot2::theme_minimal(base_size = 11)
}

#' Rank regression on Weibull paper
#'
#' The least-squares line through the median-rank points (Weibull transform of
#' the rank against log time), the way the fit was done before computers and
#' still the first thing a class does. Regression of `y` on `x` (`"yx"`, the
#' textbook default) or of `x` on `y` (`"xy"`, favoured when the x-error is
#' larger). With many failures it tracks the MLE; with few, the two differ and
#' the MLE has the better statistical footing.
#'
#' @inheritParams median_ranks
#' @param on `"yx"` or `"xy"`.
#' @return A list of class `weibull_rr` with `beta`, `eta`, `r_squared`, `n_fail`, `n_susp`, `ranks`.
#' @export
#' @examples
#' rank_regression(bench_test, time = "hours")
#' fit_weibull(bench_test, time = "hours", unit = "hours")
rank_regression <- function(x, time = "runtime_days", event = "failed", method = c("bernard", "exact", "hazen"), on = c("yx", "xy")) {
  on <- match.arg(on)
  mr <- median_ranks(x, time = time, event = event, method = method)
  d <- mr[mr$event == 1, , drop = FALSE]
  if (nrow(d) < 2) stop("rank regression needs at least two failures", call. = FALSE)
  if (on == "yx") {
    m <- stats::lm(weibull_y ~ ln_t, data = d); b <- unname(stats::coef(m)[2]); a <- unname(stats::coef(m)[1])
  } else {
    m <- stats::lm(ln_t ~ weibull_y, data = d); b <- 1 / unname(stats::coef(m)[2]); a <- -unname(stats::coef(m)[1]) * b
  }
  structure(list(beta = b, eta = exp(-a / b), r_squared = summary(m)$r.squared, n_fail = nrow(d), n_susp = sum(mr$event == 0), on = on,
                 method = attr(mr, "method"), ranks = mr), class = "weibull_rr")
}

#' @export
print.weibull_rr <- function(x, digits = 4, ...) {
  cat(sprintf("Weibull rank regression (%s positions, %s): beta = %s, eta = %s, r^2 = %s; %d failures, %d suspensions\n",
              x$method, if (x$on == "yx") "y on x" else "x on y", format(x$beta, digits = digits), fmt_n(x$eta), format(x$r_squared, digits = 3), x$n_fail, x$n_susp))
  invisible(x)
}
