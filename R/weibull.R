# Two-parameter Weibull: maximum likelihood for exact, right-censored,
# left-censored and interval-censored weighted data with left truncation,
# Fisher-matrix and likelihood-ratio bounds, Weibayes, fits by group.

# ---- the likelihood on theta = (log beta, log eta) ---------------------------------------

weibull_nll <- function(theta, lower, upper, weight, trunc, code) {
  beta <- exp(theta[1]); eta <- exp(theta[2])
  Hl <- (lower / eta)^beta
  ll <- numeric(length(lower))
  ex <- code == 1L
  if (any(ex)) ll[ex] <- log(beta) - log(eta) + (beta - 1) * (log(lower[ex]) - log(eta)) - Hl[ex]
  rc <- code == 2L
  if (any(rc)) ll[rc] <- -Hl[rc]
  iv <- code == 3L
  if (any(iv)) { Hu <- (upper[iv] / eta)^beta; d <- pmax(Hu - Hl[iv], 1e-300); ll[iv] <- -Hl[iv] + log(-expm1(-d)) }
  lc <- code == 4L
  if (any(lc)) { Hu <- pmax((upper[lc] / eta)^beta, 1e-300); ll[lc] <- log(-expm1(-Hu)) }
  tr <- trunc > 0
  if (any(tr)) ll[tr] <- ll[tr] + (trunc[tr] / eta)^beta
  -sum(weight * ll)
}

weibull_nll_grad <- function(theta, lower, upper, weight, trunc, code) {
  beta <- exp(theta[1]); eta <- exp(theta[2])
  zl <- log(pmax(lower, 1e-300)) - log(eta)
  Hl <- exp(beta * zl); Hl[lower <= 0] <- 0
  dHl_db <- Hl * zl * beta; dHl_db[lower <= 0] <- 0
  dHl_de <- -beta * Hl
  g1 <- numeric(length(lower)); g2 <- numeric(length(lower))
  ex <- code == 1L
  if (any(ex)) { g1[ex] <- 1 + beta * zl[ex] - dHl_db[ex]; g2[ex] <- -beta - dHl_de[ex] }
  rc <- code == 2L
  if (any(rc)) { g1[rc] <- -dHl_db[rc]; g2[rc] <- -dHl_de[rc] }
  iv <- code == 3L
  if (any(iv)) {
    zu <- log(upper[iv]) - log(eta); Hu <- exp(beta * zu)
    dHu_db <- Hu * zu * beta; dHu_de <- -beta * Hu
    d <- pmax(Hu - Hl[iv], 1e-300); w <- exp(-d) / (-expm1(-d))
    g1[iv] <- -dHl_db[iv] + w * (dHu_db - dHl_db[iv]); g2[iv] <- -dHl_de[iv] + w * (dHu_de - dHl_de[iv])
  }
  lc <- code == 4L
  if (any(lc)) {
    zu <- log(upper[lc]) - log(eta); Hu <- pmax(exp(beta * zu), 1e-300)
    w <- exp(-Hu) / (-expm1(-Hu))
    g1[lc] <- w * Hu * zu * beta; g2[lc] <- w * (-beta * Hu)
  }
  tr <- trunc > 0
  if (any(tr)) { zt <- log(trunc[tr]) - log(eta); Ht <- exp(beta * zt); g1[tr] <- g1[tr] + Ht * zt * beta; g2[tr] <- g2[tr] - beta * Ht }
  -c(sum(weight * g1), sum(weight * g2))
}

# the classic fixed-point iteration for exact + right-censored data, used as a start value
weibull_start <- function(lower, upper, weight, code) {
  t <- lower; f <- code == 1L
  if (any(code %in% c(3L, 4L))) { t <- ifelse(code == 3L, (lower + upper) / 2, ifelse(code == 4L, upper / 2, lower)); f <- code != 2L }
  t <- pmax(t, 1e-8); r <- sum(weight[f])
  if (r <= 0) return(c(0, log(max(t))))
  mlf <- sum(weight[f] * log(t[f])) / r
  beta <- 1
  for (i in 1:200) {
    tb <- t^beta
    denom <- sum(weight * tb * log(t)) / sum(weight * tb) - mlf
    nb <- if (is.finite(denom) && denom > 0) 1 / denom else beta * 1.5
    if (!is.finite(nb) || nb <= 0) nb <- beta
    if (abs(nb - beta) < 1e-10) { beta <- nb; break }
    beta <- nb
  }
  c(log(beta), log((sum(weight * t^beta) / r)^(1 / beta)))
}

# ---- fitting ------------------------------------------------------------------------------

#' Fit a two-parameter Weibull by maximum likelihood
#'
#' Shape `beta` and characteristic life `eta` for life data that can mix exact
#' failure times, right-censored suspensions, interval-censored failures (a
#' Nevada chart) and left truncation, each row with a count weight. The
#' parameters are estimated on the log scale (BFGS with analytic gradients),
#' the covariance comes from the observed information, and bounds on `F(t)`,
#' quantiles and B-lives use the Fisher-matrix (delta) method on the Weibull
#' transform, as the commercial tools do. `beta_fixed` gives the Weibayes fit
#' (with zero failures, the one-sided lower bound on `eta`). `by` fits one
#' Weibull per level of one or more factors and returns a `weibull_fits` list.
#'
#' @param x An `fr_intervals` table or data frame, an `fr_lifedata` object, or a
#'   `nevada_chart`.
#' @param ... Passed to methods.
#' @return A `weibull_fit`: `beta`, `eta`, `theta` (log parameters), `cov`,
#'   `se_log_beta`, `se_log_eta`, `loglik`, `n_fail`, `n_susp`, `n`, `mttf`,
#'   `b10`, `b50`, `conf_level`, `unit`, `data` (the life data), `converged`.
#'   Methods: `print`, `summary`, `coef`, `vcov`, `confint`, `logLik`,
#'   `predict`, `quantile`, [b_life()], `plot` ([weibull_plot()]). With `by`, a
#'   `weibull_fits` list with `print`, `as.data.frame`, `predict`, `b_life` and `plot`.
#' @seealso [lr_confint()], [compare_fits()], [fit_weibull_bayes()], [weibull_plot()]
#' @export
#' @examples
#' fit <- fit_weibull(camera_intervals)
#' fit
#' summary(fit)
#' predict(fit, c(365, 730))
#' quantile(fit, c(0.01, 0.10))
#' fit_weibull(camera_intervals, by = "supplier")
#' fit_weibull(camera_nevada)                                # from the chart alone
#' fit_weibull(camera_intervals, beta_fixed = 1.5)            # Weibayes
fit_weibull <- function(x, ...) UseMethod("fit_weibull")

#' @rdname fit_weibull
#' @param time,event,event_value Columns for the time and the failure flag.
#' @param by Grouping column(s): one fit per level.
#' @param beta_fixed Fix the shape (Weibayes).
#' @param conf_level Confidence level for the bounds.
#' @param unit Label of the time unit.
#' @param min_failures Fewer failures than this is an error (use `beta_fixed`).
#' @export
fit_weibull.data.frame <- function(x, time = "runtime_days", event = "failed", event_value = 1, by = NULL, beta_fixed = NULL,
                                   conf_level = 0.90, unit = if (time == "runtime_days") "days" else time, min_failures = 2, ...) {
  if (!is.null(by)) {
    g <- group_key(x, by)
    lv <- sort(unique(g[!is.na(g)]))
    fits <- list()
    for (l in lv) {
      f <- tryCatch(fit_weibull.data.frame(x[g %in% l, , drop = FALSE], time = time, event = event, event_value = event_value,
                                           beta_fixed = beta_fixed, conf_level = conf_level, unit = unit, min_failures = min_failures),
                    error = function(e) { message(sprintf("fit_weibull: group %s skipped (%s)", l, conditionMessage(e))); NULL })
      if (!is.null(f)) { f$group <- l; f$group_vars <- stats::setNames(as.list(strsplit(l, " / ", fixed = TRUE)[[1]]), by); fits[[l]] <- f }
    }
    if (!length(fits)) stop("no group could be fitted", call. = FALSE)
    return(structure(fits, class = "weibull_fits", by = by))
  }
  ld <- as_lifedata.data.frame(x, time = time, event = event, event_value = event_value, unit = unit)
  fit_weibull.fr_lifedata(ld, beta_fixed = beta_fixed, conf_level = conf_level, unit = unit, min_failures = min_failures)
}

#' @rdname fit_weibull
#' @export
fit_weibull.cohort_chart <- function(x, beta_fixed = NULL, conf_level = 0.90, min_failures = 2, ...) {
  fit <- fit_weibull.fr_lifedata(as_lifedata.cohort_chart(x, ...), beta_fixed = beta_fixed, conf_level = conf_level, unit = "days", min_failures = min_failures)
  fit$source <- "nevada_chart"
  fit
}

#' @rdname fit_weibull
#' @export
fit_weibull.fr_lifedata <- function(x, beta_fixed = NULL, conf_level = 0.90, unit = attr(x, "unit") %||% "days", min_failures = 2, ...) {
  ld <- as.data.frame(x)
  check_cols(ld, c("lower", "upper", "weight"), "life data")
  if (!"trunc" %in% names(ld)) ld$trunc <- 0
  if (!"type" %in% names(ld)) ld$type <- ifelse(is.infinite(ld$upper), "right", ifelse(ld$upper > ld$lower, ifelse(ld$lower <= 0, "left", "interval"), "exact"))
  ld <- ld[ld$weight > 0, , drop = FALSE]
  code <- type_to_code(ld$type)
  lower <- as.numeric(ld$lower); upper <- as.numeric(ld$upper); weight <- as.numeric(ld$weight); trunc <- as.numeric(ld$trunc)
  if (any(code == 1L & lower <= 0)) stop("exact failure times must be > 0", call. = FALSE)
  n_fail <- sum(weight[code != 2L]); n_susp <- sum(weight[code == 2L])
  if (is.null(beta_fixed) && n_fail < min_failures)
    stop(sprintf("only %g failure(s): at least %g are needed for two parameters (or fix the shape with `beta_fixed`)", n_fail, min_failures), call. = FALSE)
  start <- weibull_start(lower, upper, weight, code)
  zero_failure_bound <- FALSE
  if (!is.null(beta_fixed)) {
    fn1 <- function(le) weibull_nll(c(log(beta_fixed), le), lower, upper, weight, trunc, code)
    gr1 <- function(le) weibull_nll_grad(c(log(beta_fixed), le), lower, upper, weight, trunc, code)[2]
    if (all(code %in% c(1L, 2L)) && n_fail > 0 && all(trunc == 0)) {
      theta <- c(log(beta_fixed), log((sum(weight * lower^beta_fixed) / n_fail)^(1 / beta_fixed))); converged <- TRUE
    } else if (n_fail == 0) {
      # no failures: eta is unbounded, so report the one-sided lower bound at conf_level
      theta <- c(log(beta_fixed), log((sum(weight * lower^beta_fixed) / (-log(1 - conf_level)))^(1 / beta_fixed)))
      converged <- TRUE; zero_failure_bound <- TRUE
    } else {
      o <- stats::optim(start[2], fn1, gr1, method = "BFGS", control = list(maxit = 500, reltol = 1e-12))
      theta <- c(log(beta_fixed), o$par); converged <- o$convergence == 0
    }
    nll <- weibull_nll(theta, lower, upper, weight, trunc, code)
    h <- tryCatch(stats::optimHess(theta[2], fn1, gr1), error = function(e) matrix(NA_real_))
    cov <- matrix(c(0, 0, 0, if (is.finite(h[1, 1]) && h[1, 1] > 0) 1 / h[1, 1] else NA_real_), 2, 2)
  } else {
    fn <- function(th) weibull_nll(th, lower, upper, weight, trunc, code)
    gr <- function(th) weibull_nll_grad(th, lower, upper, weight, trunc, code)
    o <- stats::optim(start, fn, gr, method = "BFGS", control = list(maxit = 1000, reltol = 1e-12))
    if (o$convergence != 0) o <- stats::optim(o$par, fn, gr, method = "BFGS", control = list(maxit = 2000, reltol = 1e-12))
    theta <- o$par; converged <- o$convergence == 0; nll <- o$value
    h <- tryCatch(stats::optimHess(theta, fn, gr), error = function(e) matrix(NA_real_, 2, 2))
    cov <- tryCatch(solve(h), error = function(e) matrix(NA_real_, 2, 2))
    if (!all(is.finite(cov)) || any(diag(cov) < 0)) cov <- matrix(NA_real_, 2, 2)
  }
  dimnames(cov) <- list(c("log_beta", "log_eta"), c("log_beta", "log_eta"))
  beta <- exp(theta[1]); eta <- exp(theta[2])
  fit <- structure(list(beta = beta, eta = eta, theta = stats::setNames(theta, c("log_beta", "log_eta")), cov = cov,
                        se_log_beta = sqrt(cov[1, 1]), se_log_eta = sqrt(cov[2, 2]), loglik = -nll,
                        n_fail = n_fail, n_susp = n_susp, n = n_fail + n_susp, n_rows = nrow(ld), converged = converged,
                        beta_fixed = beta_fixed, zero_failure_bound = zero_failure_bound, conf_level = conf_level, unit = unit,
                        max_time = max(lower[is.finite(lower)]), data = x, source = "lifedata"), class = "weibull_fit")
  fit$mttf <- eta * gamma(1 + 1 / beta)
  fit$b10 <- unname(weibull_quantile(fit, 0.10)); fit$b50 <- unname(weibull_quantile(fit, 0.50))
  fit
}

weibull_quantile <- function(fit, p) fit$eta * (-log(1 - p))^(1 / fit$beta)

#' Name a Weibull shape
#'
#' @param beta Shape value(s).
#' @return Labels: infant mortality (< 0.9), random (0.9-1.1), early wear-out
#'   (1.1-2), wear-out (2-4), strong wear-out (> 4).
#' @export
#' @examples
#' beta_class(c(0.6, 1, 1.5, 3, 6))
beta_class <- function(beta) {
  as.character(cut(beta, c(-Inf, 0.9, 1.1, 2, 4, Inf), right = FALSE,
                   labels = c("infant mortality (beta < 0.9)", "random (beta ~ 1)", "early wear-out (1.1 < beta < 2)", "wear-out (2 < beta < 4)", "strong wear-out (beta > 4)")))
}

# ---- methods ------------------------------------------------------------------------------

#' @export
print.weibull_fit <- function(x, digits = 4, ...) {
  cat(sprintf("Weibull fit (MLE%s)%s%s\n", if (!is.null(x$beta_fixed)) ", Weibayes: beta fixed" else "",
              if (!is.null(x$group)) sprintf(" for %s", x$group) else "", if (identical(x$source, "nevada_chart")) " from a Nevada chart" else ""))
  ci <- tryCatch(confint(x), error = function(e) NULL)
  fb <- function(r) if (is.null(ci) || any(!is.finite(ci[r, ]))) "" else sprintf("  (%.0f%%: %s to %s)", 100 * x$conf_level, format(ci[r, 1], digits = digits), format(ci[r, 2], digits = digits))
  cat(sprintf("  beta = %s%s   %s\n", format(x$beta, digits = digits), fb("beta"), beta_class(x$beta)))
  cat(sprintf("  eta  = %s %s%s\n", format(x$eta, digits = digits, big.mark = ","), x$unit, fb("eta")))
  if (x$zero_failure_bound) cat(sprintf("  (no failures: eta is the one-sided %.0f%% lower bound)\n", 100 * x$conf_level))
  cat(sprintf("  MTTF = %s, B10 = %s, B50 = %s %s\n", fmt_n(x$mttf), fmt_n(x$b10), fmt_n(x$b50), x$unit))
  cat(sprintf("  %s failures, %s suspensions; log-likelihood %s%s\n", fmt_n(x$n_fail), fmt_n(x$n_susp), format(x$loglik, digits = 8),
              if (!x$converged) "  [optimiser did not converge]" else ""))
  invisible(x)
}

#' @export
summary.weibull_fit <- function(object, ...) {
  x <- object; ci <- confint(x)
  q <- quantile(x, c(0.01, 0.10, 0.50))
  out <- data.frame(parameter = c("beta", "eta", "mttf", "B1", "B10", "B50"),
                    estimate = c(x$beta, x$eta, x$mttf, q$estimate),
                    lower = c(ci["beta", 1], ci["eta", 1], NA, q$lower), upper = c(ci["beta", 2], ci["eta", 2], NA, q$upper), stringsAsFactors = FALSE)
  attr(out, "conf_level") <- x$conf_level; attr(out, "unit") <- x$unit
  out
}

#' @export
coef.weibull_fit <- function(object, ...) c(beta = object$beta, eta = object$eta)

#' @export
vcov.weibull_fit <- function(object, ...) object$cov

#' @export
logLik.weibull_fit <- function(object, ...) structure(object$loglik, df = if (is.null(object$beta_fixed)) 2L else 1L, nobs = object$n, class = "logLik")

#' @export
confint.weibull_fit <- function(object, parm, level = object$conf_level, ...) {
  z <- z_two_sided(level)
  out <- rbind(beta = object$beta * exp(c(-1, 1) * z * object$se_log_beta), eta = object$eta * exp(c(-1, 1) * z * object$se_log_eta))
  colnames(out) <- c("lower", "upper")
  out
}

#' Predict from a Weibull fit
#'
#' `F` (fraction failed by `t`), `S`/`R` (survival), `h` (hazard), `H`
#' (cumulative hazard) or `f` (density) with Fisher-matrix bounds.
#'
#' @param object A `weibull_fit`.
#' @param t Ages.
#' @param type One of `"F"`, `"S"`, `"R"`, `"h"`, `"H"`, `"f"`.
#' @param conf_level Confidence level; `NULL` for no bounds.
#' @param ... Ignored.
#' @return A data frame with `t`, `estimate`, `lower`, `upper`.
#' @export
predict.weibull_fit <- function(object, t, type = c("F", "S", "R", "h", "H", "f"), conf_level = object$conf_level, ...) {
  type <- match.arg(type); t <- as.numeric(t)
  b <- object$beta; e <- object$eta
  u <- log(pmax(t, 1e-300)) - log(e)
  H <- exp(b * u); S <- exp(-H); Fv <- -expm1(-H)
  est <- switch(type, F = Fv, S = S, R = S, H = H, h = (b / e) * exp((b - 1) * u), f = (b / e) * exp((b - 1) * u) * S)
  out <- data.frame(t = t, estimate = est)
  if (!is.null(conf_level) && all(is.finite(object$cov))) {
    z <- z_two_sided(conf_level); V <- object$cov
    # gradients of the log-scale quantity w.r.t. (log beta, log eta)
    g <- switch(type,
                F = , S = , R = , H = cbind(b * u, -b),                                  # y = log H = beta * u
                h = cbind(1 + b * u, -b),                                                 # log h
                f = cbind(1 + b * u - H * b * u, -b + H * b))                              # log f = log h - H
    se <- sqrt(pmax(0, rowSums((g %*% V) * g)))
    lo_y <- log(switch(type, F = , S = , R = , H = H, h = est, f = est)) - z * se
    hi_y <- lo_y + 2 * z * se
    back <- function(y) switch(type, F = -expm1(-exp(y)), S = , R = exp(-exp(y)), H = , h = , f = exp(y))
    lo <- back(lo_y); hi <- back(hi_y)
    out$lower <- pmin(lo, hi); out$upper <- pmax(lo, hi)
  }
  out
}

#' @export
quantile.weibull_fit <- function(x, probs = c(0.01, 0.05, 0.10, 0.50), conf_level = x$conf_level, ...) {
  b <- x$beta; e <- x$eta; w <- log(-log(1 - probs))
  est <- e * exp(w / b)
  out <- data.frame(p = probs, estimate = est)
  if (!is.null(conf_level) && all(is.finite(x$cov))) {
    z <- z_two_sided(conf_level)
    g1 <- -w / b; g2 <- 1                                     # d log t_p / d(log beta, log eta)
    se <- sqrt(pmax(0, g1^2 * x$cov[1, 1] + 2 * g1 * g2 * x$cov[1, 2] + g2^2 * x$cov[2, 2]))
    out$lower <- est * exp(-z * se); out$upper <- est * exp(z * se)
  }
  out
}

#' B-lives with bounds
#'
#' The age by which `p` percent of the population has failed (B1, B10, ...),
#' with Fisher-matrix bounds, for one fit or a list of fits by group.
#'
#' @param fit A `weibull_fit` or `weibull_fits`.
#' @param p Percentages.
#' @param conf_level Confidence level (default: the fit's).
#' @param ... Ignored.
#' @return A data frame: `b_life`, `estimate`, `lower`, `upper` (and `group` for lists).
#' @export
#' @examples
#' b_life(fit_weibull(camera_intervals))
#' b_life(fit_weibull(camera_intervals, by = "climate"), p = 10)
b_life <- function(fit, p = c(1, 5, 10, 50), conf_level = NULL, ...) UseMethod("b_life")

#' @export
b_life.weibull_fit <- function(fit, p = c(1, 5, 10, 50), conf_level = NULL, ...) {
  q <- quantile(fit, probs = p / 100, conf_level = conf_level %||% fit$conf_level)
  data.frame(b_life = paste0("B", p), q[, -1, drop = FALSE])
}

#' @export
b_life.weibull_fits <- function(fit, p = c(1, 5, 10, 50), conf_level = NULL, ...) {
  rows <- lapply(fit, function(f) { b <- b_life.weibull_fit(f, p = p, conf_level = conf_level); cbind(group = f$group, b) })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  add_group_columns(out, attr(fit, "by"))
}

#' @export
print.weibull_fits <- function(x, ...) {
  cat(sprintf("<%d Weibull fits by %s>\n", length(x), paste(attr(x, "by"), collapse = " x ")))
  print(as.data.frame(x), row.names = FALSE, ...)
  invisible(x)
}

#' @export
as.data.frame.weibull_fits <- function(x, ...) {
  d <- do.call(rbind, lapply(x, function(f) {
    ci <- confint(f)
    data.frame(group = f$group, beta = f$beta, beta_lower = ci["beta", 1], beta_upper = ci["beta", 2], eta = f$eta,
               eta_lower = ci["eta", 1], eta_upper = ci["eta", 2], b10 = f$b10, n_fail = f$n_fail, n_susp = f$n_susp, stringsAsFactors = FALSE)
  }))
  rownames(d) <- NULL
  add_group_columns(d, attr(x, "by"))
}

#' @export
predict.weibull_fits <- function(object, t, type = c("F", "S", "R", "h", "H", "f"), conf_level = NULL, ...) {
  type <- match.arg(type)
  rows <- lapply(object, function(f) cbind(group = f$group, predict.weibull_fit(f, t, type = type, conf_level = conf_level %||% f$conf_level)))
  out <- do.call(rbind, rows); rownames(out) <- NULL
  add_group_columns(out, attr(object, "by"))
}

# ---- likelihood-ratio bounds ----------------------------------------------------------------

#' Likelihood-ratio bounds on B-lives
#'
#' Fisher bounds lean on large-sample normality of the log parameters and are
#' too narrow with few failures; these profile the likelihood over the
#' quantile instead (the quantile is fixed, `beta` re-optimised) and keep the
#' asymmetry of the data. They need the fit's life data (stored in `fit$data`).
#'
#' @param fit A `weibull_fit`.
#' @param p Percentages (B-lives).
#' @param conf_level Confidence level.
#' @return A data frame: `b_life`, `estimate`, `lower`, `upper`.
#' @export
#' @examples
#' small <- camera_intervals[camera_intervals$site == "S05", ]
#' b_life(fit_weibull(small), p = c(1, 10))        # Fisher
#' lr_confint(fit_weibull(small), p = c(1, 10))    # likelihood ratio
lr_confint <- function(fit, p = c(1, 10), conf_level = fit$conf_level) {
  ld <- as.data.frame(fit$data)
  if (!"trunc" %in% names(ld)) ld$trunc <- 0
  if (!"type" %in% names(ld)) ld$type <- ifelse(is.infinite(ld$upper), "right", "exact")
  code <- type_to_code(ld$type)
  lower <- ld$lower; upper <- ld$upper; weight <- ld$weight; trunc <- ld$trunc
  nll <- function(th) weibull_nll(th, lower, upper, weight, trunc, code)
  ll_max <- fit$loglik; crit <- stats::qchisq(conf_level, 1) / 2
  out <- lapply(p, function(pp) {
    w <- log(-log(1 - pp / 100)); est <- fit$eta * exp(w / fit$beta)
    # profile log-likelihood at a given quantile t_p: eta = t_p / exp(w / beta), optimise over log beta
    prof <- function(lt) -stats::optimize(function(lb) nll(c(lb, lt - w / exp(lb))), interval = log(fit$beta) + c(-3, 3))$objective
    gap <- function(lt) ll_max - prof(lt) - crit
    step <- max(0.05, 3 * (fit$se_log_eta %||% 0.1))
    find <- function(dir) {
      a <- log(est); b <- a + dir * step; k <- 0
      while (gap(b) < 0 && k < 40) { b <- b + dir * step; k <- k + 1 }
      if (gap(b) < 0) return(NA_real_)
      exp(stats::uniroot(gap, sort(c(a, b)), tol = 1e-8)$root)
    }
    data.frame(b_life = paste0("B", pp), estimate = est, lower = find(-1), upper = find(1), stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, out); rownames(out) <- NULL
  attr(out, "conf_level") <- conf_level
  out
}

# ---- comparing populations -------------------------------------------------------------------

#' Compare Weibull fits: part A vs part B, supplier vs supplier
#'
#' For a list of fits by group: the ratio of each group's `eta` and B10 to a
#' reference group with bounds (independent fits, delta method on the log
#' ratio), the likelihood-ratio test of "all groups share beta and eta" and the
#' test of "the groups share beta" (parallel lines on Weibull paper: one
#' mechanism, different lives).
#'
#' @param fits A `weibull_fits` object from `fit_weibull(x, by = )`.
#' @param ref The reference group (default: the first).
#' @param conf_level Confidence level for the ratio bounds.
#' @return A list of class `fit_comparison` with `ratios` (data frame) and
#'   `tests` (data frame: `test`, `chisq`, `df`, `p`).
#' @export
#' @examples
#' compare_fits(fit_weibull(camera_intervals, by = "supplier"), ref = "S1")
compare_fits <- function(fits, ref = NULL, conf_level = 0.90) {
  if (!inherits(fits, "weibull_fits")) stop("`fits` must come from fit_weibull(x, by = ...)", call. = FALSE)
  nm <- names(fits); ref <- ref %||% nm[1]
  if (!ref %in% nm) stop("`ref` must be one of: ", paste(nm, collapse = ", "), call. = FALSE)
  r <- fits[[ref]]; z <- z_two_sided(conf_level)
  ratios <- do.call(rbind, lapply(nm, function(g) {
    f <- fits[[g]]
    lr_eta <- log(f$eta / r$eta); se_eta <- sqrt(f$se_log_eta^2 + r$se_log_eta^2)
    w <- log(-log(0.9)); vb <- function(x) (-w / x$beta)^2 * x$cov[1, 1] + 2 * (-w / x$beta) * x$cov[1, 2] + x$cov[2, 2]
    lr_b10 <- log(f$b10 / r$b10); se_b10 <- sqrt(pmax(0, vb(f) + vb(r)))
    data.frame(group = g, beta = f$beta, eta = f$eta, eta_ratio = exp(lr_eta), eta_lower = exp(lr_eta - z * se_eta), eta_upper = exp(lr_eta + z * se_eta),
               b10 = f$b10, b10_ratio = exp(lr_b10), b10_lower = exp(lr_b10 - z * se_b10), b10_upper = exp(lr_b10 + z * se_b10),
               n_fail = f$n_fail, stringsAsFactors = FALSE)
  }))
  # pooled fit and common-beta fit on the stacked life data
  lds <- lapply(fits, function(f) as.data.frame(f$data))
  all_ld <- new_lifedata(do.call(rbind, lds), unit = r$unit)
  pooled <- fit_weibull.fr_lifedata(all_ld, conf_level = conf_level)
  ll_sep <- sum(vapply(fits, function(f) f$loglik, numeric(1)))
  k <- length(fits)
  common <- function(lb) sum(vapply(lds, function(ld) {
    code <- type_to_code(ld$type); tr <- ld$trunc %||% rep(0, nrow(ld))
    -stats::optimize(function(le) weibull_nll(c(lb, le), ld$lower, ld$upper, ld$weight, tr, code), interval = log(pooled$eta) + c(-5, 5))$objective
  }, numeric(1)))
  ll_common <- stats::optimize(function(lb) -common(lb), interval = log(pooled$beta) + c(-2, 2))$objective * -1
  tests <- data.frame(test = c("same beta and eta (one population)", "same beta, different eta (parallel lines)"),
                      chisq = c(2 * (ll_sep - pooled$loglik), 2 * (ll_sep - ll_common)), df = c(2 * (k - 1), k - 1), stringsAsFactors = FALSE)
  tests$p <- stats::pchisq(tests$chisq, tests$df, lower.tail = FALSE)
  structure(list(ratios = ratios, tests = tests, ref = ref, by = attr(fits, "by"), conf_level = conf_level, pooled = pooled), class = "fit_comparison")
}

#' @export
print.fit_comparison <- function(x, digits = 3, ...) {
  cat(sprintf("<fit comparison> by %s, reference %s; %.0f%% bounds on the ratios\n", paste(x$by, collapse = " x "), x$ref, 100 * x$conf_level))
  d <- x$ratios
  for (cn in setdiff(names(d), c("group", "n_fail"))) d[[cn]] <- signif(d[[cn]], digits)
  print(d, row.names = FALSE, ...)
  t <- x$tests; t$chisq <- round(t$chisq, 2); t$p <- signif(t$p, 3)
  print(t, row.names = FALSE, ...)
  cat(sprintf("pooled fit: beta %s, eta %s\n", format(x$pooled$beta, digits = 4), fmt_n(x$pooled$eta)))
  invisible(x)
}
