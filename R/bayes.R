# Bayesian Weibull on a grid: a prior on the shape for the programme with three
# failures, exact posterior summaries, no sampler.

# weighted quantiles of x with weights w, interpolating between grid values
wquant <- function(x, w, probs) {
  o <- order(x); x <- x[o]; w <- w[o] / sum(w)
  cw <- cumsum(w)
  vapply(probs, function(p) {
    i <- which(cw >= p)[1]
    if (is.na(i)) return(x[length(x)])
    if (i == 1) return(x[1])
    c0 <- cw[i - 1]
    x[i - 1] + (p - c0) / (cw[i] - c0) * (x[i] - x[i - 1])
  }, numeric(1))
}

#' Bayesian Weibull with a prior on the shape
#'
#' The new-programme problem: three failures, two years of warranty to
#' forecast, and a shape the data alone cannot pin down. Engineers know the
#' mechanism, and the mechanism has a shape: wear-out lives at `beta` 1.5-3,
#' infant defects below 1. This fit puts a lognormal prior on `beta` (and
#' optionally on `eta`), evaluates the exact posterior on an adaptive grid of
#' `(log beta, log eta)` - no sampler - and returns posterior medians, credible
#' intervals, and B-lives and `F(t)` with credible bands. The object behaves
#' like a `weibull_fit`: [weibull_plot()] draws the posterior band,
#' [forecast_returns()] uses the posterior medians, [explain()] reads it out.
#' With a flat prior and plenty of failures it reproduces the maximum-likelihood fit.
#'
#' @param x An intervals table / data frame (exact and right-censored times) or
#'   `fr_lifedata` (any censoring; a coarser grid is used).
#' @param beta_prior `c(median, sd_log)` of a lognormal prior on `beta`, e.g.
#'   `c(1.8, 0.25)` (90 % of the prior between about 1.2 and 2.7); `NULL` for
#'   flat on `log beta`.
#' @param eta_prior `c(median, sd_log)` of a lognormal prior on `eta`, or `NULL`.
#' @param time,event,event_value Columns for data frames.
#' @param conf_level Credible level for the intervals and bands.
#' @param n_grid Grid points per parameter.
#' @param unit Time unit label.
#' @return An object of class `c("weibull_bayes", "weibull_fit")` with `beta`,
#'   `eta` (posterior medians), `beta_ci`, `eta_ci`, `beta_mean`, `eta_mean`,
#'   `map`, `cov` (posterior covariance of the log parameters), `grid`, `prior`,
#'   `b10` (posterior median) and the data.
#' @export
#' @examples
#' few <- camera_intervals[camera_intervals$site == "S05" &
#'                          camera_intervals$in_service >= as.Date("2024-07-01"), ]
#' fit_weibull(few)                                   # wide bounds, shape anywhere
#' fb <- fit_weibull_bayes(few, beta_prior = c(1.5, 0.25))
#' fb
#' quantile(fb, c(0.01, 0.10))
#' weibull_plot(fb)
fit_weibull_bayes <- function(x, beta_prior = NULL, eta_prior = NULL, time = "runtime_days", event = "failed", event_value = 1,
                              conf_level = 0.90, n_grid = 120, unit = if (time == "runtime_days") "days" else time) {
  ld_obj <- if (inherits(x, "fr_lifedata")) x else as_lifedata(x, time = time, event = event, event_value = event_value, unit = unit)
  ld <- as.data.frame(ld_obj)
  if (!"trunc" %in% names(ld)) ld$trunc <- 0
  ld <- ld[ld$weight > 0, , drop = FALSE]
  code <- type_to_code(ld$type)
  lower <- as.numeric(ld$lower); upper <- as.numeric(ld$upper); weight <- as.numeric(ld$weight); trunc <- as.numeric(ld$trunc)
  n_fail <- sum(weight[code != 2L]); n_susp <- sum(weight[code == 2L])
  simple <- all(code %in% c(1L, 2L)) && all(trunc == 0)
  lb_range <- if (!is.null(beta_prior)) log(beta_prior[1]) + c(-4, 4) * beta_prior[2] else log(c(0.2, 8))
  tf <- lower[code != 2L]
  le_centre <- if (length(tf)) log(mean(c(tf, lower[code == 2L]))) else log(mean(lower[is.finite(lower)]))
  le_range <- if (!is.null(eta_prior)) range(c(log(eta_prior[1]) + c(-4, 4) * eta_prior[2], le_centre + c(-3, 5))) else le_centre + c(-3, 6)
  ng <- if (simple) n_grid else max(40, n_grid %/% 2)
  lb <- seq(lb_range[1], lb_range[2], length.out = ng); le <- seq(le_range[1], le_range[2], length.out = ng)
  A <- if (simple) sum(weight[code == 1L] * log(lower[code == 1L])) else 0
  posterior <- function(lb, le) {
    if (simple) {
      LL <- matrix(0, length(lb), length(le))
      for (i in seq_along(lb)) { b <- exp(lb[i]); S <- sum(weight * lower^b); LL[i, ] <- n_fail * lb[i] - n_fail * b * le + (b - 1) * A - exp(-b * le) * S }
    } else {
      LL <- matrix(NA_real_, length(lb), length(le))
      for (i in seq_along(lb)) for (j in seq_along(le)) LL[i, j] <- -weibull_nll(c(lb[i], le[j]), lower, upper, weight, trunc, code)
    }
    lp <- LL
    if (!is.null(beta_prior)) lp <- lp + stats::dnorm(lb, log(beta_prior[1]), beta_prior[2], log = TRUE)
    if (!is.null(eta_prior)) lp <- lp + matrix(stats::dnorm(le, log(eta_prior[1]), eta_prior[2], log = TRUE), length(lb), length(le), byrow = TRUE)
    w <- exp(lp - max(lp, na.rm = TRUE)); w[is.na(w)] <- 0; w <- w / sum(w)
    list(LL = LL, w = w)
  }
  # a wide first pass finds the posterior; the same number of points is then spent on that region
  refine <- function(g, m) {
    cm <- cumsum(m)
    i1 <- max(1, which(cm >= 1e-6)[1] - 1); i2 <- which(cm >= 1 - 1e-6)[1]; i2 <- if (is.na(i2)) length(g) else min(length(g), i2 + 1)
    if (i2 - i1 < 2) { i1 <- max(1, i1 - 1); i2 <- min(length(g), i2 + 1) }
    seq(g[i1], g[i2], length.out = length(g))
  }
  post <- posterior(lb, le)
  for (pass in seq_len(if (simple) 2 else 1)) { lb <- refine(lb, rowSums(post$w)); le <- refine(le, colSums(post$w)); post <- posterior(lb, le) }
  LL <- post$LL; w <- post$w; wb <- rowSums(w); we <- colSums(w)
  a <- (1 - conf_level) / 2
  beta_med <- exp(wquant(lb, wb, 0.5)); eta_med <- exp(wquant(le, we, 0.5))
  beta_ci <- exp(wquant(lb, wb, c(a, 1 - a))); eta_ci <- exp(wquant(le, we, c(a, 1 - a)))
  map_i <- which(w == max(w), arr.ind = TRUE)[1, ]
  mlb <- sum(wb * lb); mle <- sum(we * le)
  vb <- sum(wb * (lb - mlb)^2); ve <- sum(we * (le - mle)^2); cb <- sum(w * outer(lb - mlb, le - mle))
  cov <- matrix(c(vb, cb, cb, ve), 2, 2, dimnames = list(c("log_beta", "log_eta"), c("log_beta", "log_eta")))
  edge <- wb[1] + wb[ng] + we[1] + we[ng]
  if (edge > 0.01) warning("posterior mass at the edge of the grid (", sprintf("%.1f%%", 100 * edge), "): widen the prior or check the data", call. = FALSE)
  fit <- structure(list(beta = beta_med, eta = eta_med, theta = c(log_beta = log(beta_med), log_eta = log(eta_med)), cov = cov,
                        beta_ci = beta_ci, eta_ci = eta_ci, beta_mean = exp(mlb), eta_mean = exp(mle), map = c(beta = exp(lb[map_i[1]]), eta = exp(le[map_i[2]])),
                        se_log_beta = sqrt(vb), se_log_eta = sqrt(ve), grid = list(log_beta = lb, log_eta = le, weight = w),
                        prior = list(beta = beta_prior, eta = eta_prior), loglik = max(LL, na.rm = TRUE), n_fail = n_fail, n_susp = n_susp, n = n_fail + n_susp,
                        n_rows = nrow(ld), converged = TRUE, beta_fixed = NULL, zero_failure_bound = FALSE, conf_level = conf_level, unit = unit,
                        max_time = max(lower[is.finite(lower)]), data = ld_obj, source = "bayes"), class = c("weibull_bayes", "weibull_fit"))
  fit$mttf <- eta_med * gamma(1 + 1 / beta_med)
  q <- quantile.weibull_bayes(fit, c(0.10, 0.50), conf_level = NULL)
  fit$b10 <- q$estimate[1]; fit$b50 <- q$estimate[2]
  fit
}

#' @export
print.weibull_bayes <- function(x, digits = 4, ...) {
  pr <- x$prior
  cat("Bayesian Weibull fit (grid posterior)\n")
  cat(sprintf("  prior: beta %s; eta %s\n",
              if (is.null(pr$beta)) "flat on log(beta)" else sprintf("lognormal, median %g, sd(log) %g", pr$beta[1], pr$beta[2]),
              if (is.null(pr$eta)) "flat on log(eta)" else sprintf("lognormal, median %s, sd(log) %g", fmt_n(pr$eta[1]), pr$eta[2])))
  cat(sprintf("  beta: posterior median %s (%.0f%% credible %s to %s), mean %s, mode %s   %s\n", format(x$beta, digits = digits), 100 * x$conf_level,
              format(x$beta_ci[1], digits = digits), format(x$beta_ci[2], digits = digits), format(x$beta_mean, digits = digits), format(x$map[["beta"]], digits = digits), beta_class(x$beta)))
  cat(sprintf("  eta:  posterior median %s %s (%.0f%% credible %s to %s)\n", fmt_n(x$eta), x$unit, 100 * x$conf_level, fmt_n(x$eta_ci[1]), fmt_n(x$eta_ci[2])))
  q <- quantile.weibull_bayes(x, c(0.01, 0.10), conf_level = x$conf_level)
  cat(sprintf("  B1 = %s (%s to %s), B10 = %s (%s to %s) %s; %s failures, %s suspensions\n", fmt_n(q$estimate[1]), fmt_n(q$lower[1]), fmt_n(q$upper[1]),
              fmt_n(q$estimate[2]), fmt_n(q$lower[2]), fmt_n(q$upper[2]), x$unit, fmt_n(x$n_fail), fmt_n(x$n_susp)))
  invisible(x)
}

# posterior of a function g(arg, beta, eta) over the grid: weighted mean and quantiles
bayes_posterior <- function(fit, g, arg, conf_level) {
  lb <- fit$grid$log_beta; le <- fit$grid$log_eta; w <- fit$grid$weight
  keep <- which(w > 1e-7, arr.ind = TRUE)
  b <- exp(lb[keep[, 1]]); e <- exp(le[keep[, 2]]); ww <- w[keep]; ww <- ww / sum(ww)
  est <- lo <- hi <- numeric(length(arg)); a <- if (is.null(conf_level)) NULL else (1 - conf_level) / 2
  for (k in seq_along(arg)) {
    v <- g(arg[k], b, e); est[k] <- sum(ww * v)
    if (!is.null(a)) { q <- wquant(v, ww, c(a, 1 - a)); lo[k] <- q[1]; hi[k] <- q[2] } else { lo[k] <- NA; hi[k] <- NA }
  }
  list(estimate = est, lower = lo, upper = hi)
}

#' @export
predict.weibull_bayes <- function(object, t, type = c("F", "S", "R", "h", "H", "f"), conf_level = object$conf_level, ...) {
  type <- match.arg(type); t <- as.numeric(t)
  g <- switch(type, F = function(tt, b, e) -expm1(-(tt / e)^b), S = , R = function(tt, b, e) exp(-(tt / e)^b), H = function(tt, b, e) (tt / e)^b,
              h = function(tt, b, e) (b / e) * (tt / e)^(b - 1), f = function(tt, b, e) (b / e) * (tt / e)^(b - 1) * exp(-(tt / e)^b))
  ps <- bayes_posterior(object, g, t, conf_level)
  out <- data.frame(t = t, estimate = ps$estimate)
  if (!is.null(conf_level)) { out$lower <- ps$lower; out$upper <- ps$upper }
  out
}

#' @export
quantile.weibull_bayes <- function(x, probs = c(0.01, 0.05, 0.10, 0.50), conf_level = x$conf_level, ...) {
  g <- function(p, b, e) e * (-log(1 - p))^(1 / b)
  ps <- bayes_posterior(x, g, probs, conf_level)
  lb <- x$grid$log_beta; le <- x$grid$log_eta; w <- x$grid$weight
  keep <- which(w > 1e-7, arr.ind = TRUE); b <- exp(lb[keep[, 1]]); e <- exp(le[keep[, 2]]); ww <- w[keep]
  med <- vapply(probs, function(p) wquant(g(p, b, e), ww, 0.5), numeric(1))     # posterior median of the quantile (skewed)
  out <- data.frame(p = probs, estimate = med)
  if (!is.null(conf_level)) { out$lower <- ps$lower; out$upper <- ps$upper }
  out
}
