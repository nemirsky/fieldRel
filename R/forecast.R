# The returns forecast: who is at risk, the month-by-month conditional
# forecast with seasonality, deliveries, renewals, clean points and a
# two-dimensional warranty, the per-population version, seasonality
# estimation, the backtest and the warranty reserve.

# ---- the population at risk ----------------------------------------------------------

#' The population at risk: surviving parts by age
#'
#' Collapses the still-running intervals into groups of identical age (in days
#' or in a usage unit), optionally per population (supplier, site, clean-point
#' population ...) and with each group's usage per day, which the forecast
#' needs for a usage clock or a two-dimensional warranty.
#'
#' @param x An `fr_intervals` table, or a `nevada_chart` (survivors per cohort).
#' @param asof As-of date (default: the table's).
#' @param population Optional column naming the population of each unit.
#' @param clock `"runtime_days"` or a usage column from [add_usage()] (e.g. `"miles"`).
#' @param rate On a usage clock: the usage-per-day column (`"miles_per_day"`) or a number.
#' @param usage_rate On the day clock: the usage-per-day column, for a usage limit in
#'   [forecast_returns()] (`warranty_usage`).
#' @param ... Ignored.
#' @return A data frame of class `at_risk` with `age`, `n`, `population`, `rate`,
#'   `usage_rate` and attributes `asof`, `clock`, `rate_default`, `usage_rate_default`.
#' @export
#' @examples
#' ar <- at_risk(camera_intervals)
#' ar
#' at_risk(camera_intervals, population = "supplier")
at_risk <- function(x, ...) UseMethod("at_risk")

#' @rdname at_risk
#' @export
at_risk.data.frame <- function(x, asof = attr(x, "asof"), population = NULL, clock = "runtime_days", rate = NULL, usage_rate = NULL, ...) {
  check_cols(x, c(clock, "censor"), "intervals")
  usage_clock <- !identical(clock, "runtime_days")
  if (usage_clock && is.null(rate)) stop("a usage clock needs `rate`: a usage-per-day column (e.g. \"miles_per_day\") or a number", call. = FALSE)
  age_all <- as.numeric(x[[clock]])
  run <- as.data.frame(x)[x$censor %in% 1 & !is.na(age_all) & age_all > 0, , drop = FALSE]
  age <- as.numeric(run[[clock]])
  pop <- if (is.null(population)) rep("all", nrow(run)) else { check_cols(x, population, "intervals"); as.character(run[[population]]) }
  pop[is.na(pop)] <- "all"
  rt <- if (is.null(rate)) rep(1, nrow(run)) else if (is.character(rate)) { check_cols(x, rate, "intervals"); as.numeric(run[[rate]]) } else rep(as.numeric(rate), nrow(run))
  bad <- is.na(rt) | rt <= 0
  if (any(bad)) rt[bad] <- if (any(!bad)) stats::median(rt[!bad]) else 1
  if (usage_clock) rt <- signif(rt, 2)
  ur <- if (usage_clock) rt else if (is.null(usage_rate)) rep(NA_real_, nrow(run)) else if (is.character(usage_rate)) {
    check_cols(x, usage_rate, "intervals"); signif(as.numeric(run[[usage_rate]]), 2) } else rep(as.numeric(usage_rate), nrow(run))
  if (!usage_clock && !is.null(usage_rate)) { bad <- is.na(ur) | ur <= 0; if (any(bad)) ur[bad] <- if (any(!bad)) stats::median(ur[!bad]) else NA_real_ }
  key <- paste(age, pop, rt, ur, sep = "\r")
  u <- !duplicated(key)
  out <- data.frame(age = age[u], n = as.numeric(table(factor(key, levels = key[u]))), population = pop[u], rate = rt[u], usage_rate = ur[u], stringsAsFactors = FALSE)
  out <- out[order(out$population, out$age), , drop = FALSE]
  rownames(out) <- NULL
  if (is.null(asof)) asof <- max(as_date_safe(x$interval_end), na.rm = TRUE)
  new_at_risk(out, asof, clock)
}

#' @rdname at_risk
#' @export
at_risk.cohort_chart <- function(x, asof = x$asof, ...) {
  ld <- as.data.frame(as_lifedata.cohort_chart(x))
  s <- ld[ld$type == "right", , drop = FALSE]
  out <- data.frame(age = s$lower, n = s$weight, population = "all", rate = 1, usage_rate = NA_real_, stringsAsFactors = FALSE)
  new_at_risk(out, asof, "runtime_days")
}

new_at_risk <- function(out, asof, clock) {
  attr(out, "asof") <- as_date_safe(asof); attr(out, "clock") <- clock
  attr(out, "rate_default") <- if (sum(out$n) > 0) sum(out$n * out$rate) / sum(out$n) else 1
  okr <- !is.na(out$usage_rate)
  attr(out, "usage_rate_default") <- if (any(okr)) sum(out$n[okr] * out$usage_rate[okr]) / sum(out$n[okr]) else NA_real_
  class(out) <- c("at_risk", "data.frame")
  out
}

#' @export
print.at_risk <- function(x, ...) {
  pops <- unique(x$population)
  cat(sprintf("<at risk> %s units in %d age groups%s, as of %s, clock %s%s\n", fmt_n(sum(x$n)), nrow(x),
              if (length(pops) > 1) sprintf(" and %d populations", length(pops)) else "", format(attr(x, "asof")), attr(x, "clock"),
              if (!is.na(attr(x, "usage_rate_default"))) sprintf("; usage %s per day on average", fmt_n(attr(x, "usage_rate_default"), 1)) else ""))
  for (p in pops) {
    s <- x[x$population == p, ]
    cat(sprintf("  %s: %s units, age %s to %s (median %s)\n", p, fmt_n(sum(s$n)), fmt_n(min(s$age)), fmt_n(max(s$age)),
                fmt_n(stats::median(rep(s$age, pmax(1, round(s$n)))))))
  }
  invisible(x)
}

# ---- the engine ------------------------------------------------------------------------

# params: list by population of c(beta, eta); groups: age, n, population, hazard_mult, rate (+ W per group);
# months: start, end, days, moy; fp: future production (m, units, population, hazard_mult, rate, W)
forecast_engine <- function(params, groups, months, fp, seasonality, renewals, renewal_hazard_mult, warranty) {
  H <- nrow(months)
  comp <- matrix(0, H, 4, dimnames = list(NULL, c("existing", "future", "renewal", "at_risk_start")))
  age <- groups$age; n <- groups$n; pop <- groups$population; hm <- groups$hazard_mult; org <- rep("existing", nrow(groups)); rate <- groups$rate
  W <- if (!is.null(groups$W)) groups$W else if (is.null(warranty)) Inf else warranty
  W <- rep_len(W, nrow(groups)); W[is.na(W)] <- Inf
  W_default <- if (is.null(warranty)) Inf else warranty
  pb <- vapply(pop, function(p) params[[p]][1], numeric(1)); pe <- vapply(pop, function(p) params[[p]][2], numeric(1))
  for (m in seq_len(H)) {
    L <- months$days[m]; mult <- if (is.null(seasonality)) 1 else seasonality[months$moy[m]]
    comp[m, "at_risk_start"] <- sum(n)
    Li <- L * rate
    a1 <- pmin(age, W); a2 <- pmin(age + Li, W)
    dH <- pmax(0, H_w(a2, pb, pe) - H_w(a1, pb, pe))
    e <- n * (-expm1(-mult * hm * dH))                          # conditional failure probability of a survivor of age a1
    for (o in c("existing", "future", "renewal")) comp[m, o] <- comp[m, o] + sum(e[org == o])
    n <- n - e; age <- age + Li
    if (renewals && sum(e) > 0) {                               # replacements enter at mid-month at the population's rate
      for (pp in unique(pop)) {
        sel <- pop == pp; ee <- sum(e[sel])
        if (ee > 0) {
          rr <- sum(e[sel] * rate[sel]) / ee
          ww <- if (any(is.infinite(W[sel]) & e[sel] > 0)) Inf else sum(e[sel] * W[sel]) / ee
          age <- c(age, L * rr / 2); n <- c(n, ee); pop <- c(pop, pp); hm <- c(hm, renewal_hazard_mult); org <- c(org, "renewal"); rate <- c(rate, rr); W <- c(W, ww)
          pb <- c(pb, params[[pp]][1]); pe <- c(pe, params[[pp]][2])
        }
      }
    }
    f <- fp[fp$m == m, , drop = FALSE]
    if (nrow(f)) for (k in seq_len(nrow(f))) {                  # deliveries enter mid-month; first-half-month failures count
      pp <- f$population[k]; b <- params[[pp]][1]; et <- params[[pp]][2]; rk <- f$rate[k]
      Wk <- if (!is.null(f$W)) f$W[k] else W_default; if (is.na(Wk)) Wk <- Inf
      ef <- f$units[k] * (-expm1(-mult * f$hazard_mult[k] * H_w(min(L * rk / 2, Wk), b, et)))
      comp[m, "future"] <- comp[m, "future"] + ef
      age <- c(age, L * rk / 2); n <- c(n, f$units[k] - ef); pop <- c(pop, pp); hm <- c(hm, f$hazard_mult[k]); org <- c(org, "future"); rate <- c(rate, rk); W <- c(W, Wk)
      pb <- c(pb, b); pe <- c(pe, et)
      if (renewals && ef > 0) {
        age <- c(age, L * rk / 4); n <- c(n, ef); pop <- c(pop, pp); hm <- c(hm, renewal_hazard_mult); org <- c(org, "renewal"); rate <- c(rate, rk); W <- c(W, Wk)
        pb <- c(pb, b); pe <- c(pe, et)
      }
    }
  }
  comp
}

#' Forecast warranty returns month by month
#'
#' The conditional reliability forecast. For every group of surviving units of
#' age *a*, the expected returns in a month of length *L* are
#' `n * (1 - exp(-k * (H(a + L) - H(a))))`, where `H` is the fitted Weibull
#' cumulative hazard and `k` multiplies the hazard for calendar seasonality and
#' countermeasure effectiveness. Survivors age and shrink; with `renewals` every
#' expected return puts a new part at age zero back into the population;
#' planned deliveries enter mid-month and start their own clocks; a warranty
#' window stops claims at its edge, in days, in usage, or at whichever a unit
#' reaches first; parameter uncertainty is propagated by sampling the fit's
#' `(log beta, log eta)` from its covariance.
#'
#' @param fit A `weibull_fit` (or `weibull_bayes`), or a named list / `weibull_fits`
#'   keyed by the `population` values in `at_risk` (clean-point populations,
#'   suppliers ...).
#' @param at_risk From [at_risk()].
#' @param horizon Periods to forecast. Periods are calendar months; when `asof`
#'   is not a month end the first period is the rest of that month.
#' @param asof As-of date (default: from `at_risk`).
#' @param seasonality `NULL`, a `seasonality` object from [estimate_seasonality()],
#'   or 12 hazard multipliers (January first).
#' @param future_production Optional deliveries still to come: a data frame with
#'   `month` (`"2026-07"` or a date), `units` and optionally `population`,
#'   `hazard_mult`, `rate`, `usage_rate`.
#' @param renewals Replaced parts re-enter at age zero and can fail again.
#' @param hazard_mult Multiplier on the hazard of the existing units: one number,
#'   or a named vector by population (a clean point: `c(pre = 1, post = 0.2)`).
#' @param renewal_hazard_mult Multiplier for the replacement parts (a redesigned
#'   service part believed 90 % effective: `0.1`).
#' @param warranty_days,warranty_usage Warranty limits. Both together mean
#'   "whichever comes first" per unit, which needs the units' usage per day
#'   (`at_risk(x, usage_rate = )`, or the rate on a usage clock).
#' @param cost_per_repair Optional cost per return: adds `expected_cost`.
#' @param n_sims Parameter draws for the band (0 for none).
#' @param conf_level Band level.
#' @param poisson Add Poisson count noise to the simulated paths.
#' @param seed Random seed for the draws.
#' @return A data frame of class `returns_forecast`: `month` (first of the month),
#'   `from` (first day forecast), `label`, `days`,
#'   `at_risk_start`, `expected`, `from_existing`, `from_future`, `from_renewals`,
#'   `cumulative`, and with `n_sims > 0` `lower`, `upper`, `cum_lower`, `cum_upper`.
#'   Methods: `print`, `plot`, [explain()].
#' @seealso [forecast_by()], [backtest_forecast()], [warranty_reserve()]
#' @export
#' @examples
#' fit <- fit_weibull(camera_intervals)
#' ar <- at_risk(camera_intervals)
#' seas <- estimate_seasonality(fit, camera_intervals)
#' plan <- data.frame(month = c("2026-07", "2026-08", "2026-09"), units = c(400, 400, 300))
#' fc <- forecast_returns(fit, ar, horizon = 12, seasonality = seas, future_production = plan,
#'                        n_sims = 100, seed = 1)
#' fc
#' plot(fc, history = claims_by_month(camera_intervals))
#' # a redesigned service part believed 90 % effective
#' forecast_returns(fit, ar, horizon = 12, seasonality = seas, renewal_hazard_mult = 0.1,
#'                  n_sims = 0)
forecast_returns <- function(fit, at_risk, horizon = 12, asof = attr(at_risk, "asof"), seasonality = NULL, future_production = NULL,
                             renewals = TRUE, hazard_mult = 1, renewal_hazard_mult = 1, warranty_days = NULL, warranty_usage = NULL,
                             cost_per_repair = NULL, n_sims = 200, conf_level = 0.90, poisson = FALSE, seed = NULL) {
  asof <- as_date_safe(asof)
  if (is.null(asof) || is.na(asof)) stop("`asof` is needed (not found on `at_risk`)", call. = FALSE)
  single <- inherits(fit, "weibull_fit")
  fits <- if (single) list(all = fit) else fit
  if (!is.list(fits) || !all(vapply(fits, inherits, logical(1), "weibull_fit"))) stop("`fit` must be a weibull_fit or a named list of them", call. = FALSE)
  if (is.null(names(fits))) stop("a list of fits must be named by population", call. = FALSE)
  groups <- as.data.frame(at_risk)
  check_cols(groups, c("age", "n"), "at_risk")
  if (!"population" %in% names(groups)) groups$population <- "all"
  if (!"rate" %in% names(groups)) groups$rate <- 1
  hm <- if (is.null(names(hazard_mult))) rep(as.numeric(hazard_mult)[1], nrow(groups)) else {
    v <- as.numeric(hazard_mult)[match(groups$population, names(hazard_mult))]; v[is.na(v)] <- 1; v }
  groups$hazard_mult <- hm
  clock <- attr(at_risk, "clock") %||% "runtime_days"
  usage_clock <- !identical(clock, "runtime_days")
  rate_default <- attr(at_risk, "rate_default") %||% 1
  ur_default <- attr(at_risk, "usage_rate_default") %||% NA_real_
  warranty <- if (usage_clock) warranty_usage else warranty_days
  if (!usage_clock && !is.null(warranty_usage)) {
    ur <- groups$usage_rate %||% rep(NA_real_, nrow(groups))
    if (all(is.na(ur)) && is.na(ur_default)) stop("`warranty_usage` on the day clock needs the units' usage per day: at_risk(x, usage_rate = \"miles_per_day\")", call. = FALSE)
    ur[is.na(ur)] <- ur_default
    groups$W <- pmin(warranty_days %||% Inf, warranty_usage / ur)
  }
  if (usage_clock && !is.null(warranty_days)) groups$W <- pmin(warranty_usage %||% Inf, warranty_days * groups$rate)
  pops <- unique(groups$population)
  if (single) {
    all_pops <- unique(c(pops, if (!is.null(future_production) && "population" %in% names(future_production)) as.character(future_production$population)))
    fits <- stats::setNames(rep(list(fit), length(all_pops)), all_pops)
  }
  # the first period is the rest of the as-of month when asof is not a month end, so no day is skipped
  m0 <- month_start(asof)
  starts <- if (asof < month_end(asof)) c(asof + 1, add_months(m0, seq_len(horizon - 1))) else add_months(m0, seq_len(horizon))
  ends <- month_end(starts); month_of <- month_start(starts)
  months <- data.frame(start = starts, end = ends, days = as.numeric(ends - starts) + 1, moy = as.integer(format(starts, "%m")))
  seas <- NULL
  if (!is.null(seasonality)) {
    seas <- if (inherits(seasonality, "seasonality")) seasonality$multiplier else as.numeric(seasonality)
    if (length(seas) != 12 || any(!is.finite(seas)) || any(seas < 0)) stop("`seasonality` must give 12 non-negative multipliers (January first)", call. = FALSE)
  }
  fp <- data.frame(m = integer(0), units = numeric(0), population = character(0), hazard_mult = numeric(0), rate = numeric(0), usage_rate = numeric(0))
  if (!is.null(future_production)) {
    f <- as.data.frame(future_production, stringsAsFactors = FALSE)
    check_cols(f, c("month", "units"), "future_production")
    fm <- if (inherits(f$month, "Date")) month_start(f$month) else parse_month(as.character(f$month))
    idx <- match(as.character(fm), as.character(month_of))
    if (any(is.na(idx))) warning("future_production months outside the horizon are ignored: ", paste(f$month[is.na(idx)], collapse = ", "), call. = FALSE)
    fp <- data.frame(m = idx, units = as.numeric(f$units), population = if ("population" %in% names(f)) as.character(f$population) else names(fits)[1],
                     hazard_mult = if ("hazard_mult" %in% names(f)) as.numeric(f$hazard_mult) else 1,
                     rate = if ("rate" %in% names(f)) as.numeric(f$rate) else rate_default,
                     usage_rate = if ("usage_rate" %in% names(f)) as.numeric(f$usage_rate) else NA_real_, stringsAsFactors = FALSE)
    fp <- fp[!is.na(fp$m) & fp$units > 0, , drop = FALSE]
    if (!is.null(groups$W)) {
      ur_f <- fp$usage_rate; ur_f[is.na(ur_f)] <- ur_default
      fp$W <- if (usage_clock) pmin(warranty_usage %||% Inf, warranty_days * fp$rate) else pmin(warranty_days %||% Inf, warranty_usage / ur_f)
    }
    pops <- unique(c(pops, fp$population))
  }
  missing_fit <- setdiff(pops, names(fits))
  if (length(missing_fit)) stop("no fit for population(s): ", paste(missing_fit, collapse = ", "), call. = FALSE)
  params <- lapply(fits, function(f) c(f$beta, f$eta))
  point <- forecast_engine(params, groups, months, fp, seas, renewals, renewal_hazard_mult, warranty)
  expected <- rowSums(point[, c("existing", "future", "renewal"), drop = FALSE])
  out <- data.frame(month = month_of, from = starts, label = month_label(starts), days = months$days, at_risk_start = point[, "at_risk_start"], expected = expected,
                    from_existing = point[, "existing"], from_future = point[, "future"], from_renewals = point[, "renewal"], cumulative = cumsum(expected),
                    stringsAsFactors = FALSE)
  if (n_sims > 0) {
    if (!is.null(seed)) set.seed(seed)
    sims <- matrix(NA_real_, horizon, n_sims)
    draws <- lapply(fits, function(f) {
      if (!all(is.finite(f$cov)) || !is.null(f$beta_fixed)) return(matrix(rep(f$theta, each = n_sims), n_sims, 2))
      L <- tryCatch(chol(f$cov), error = function(e) NULL)
      if (is.null(L)) return(matrix(rep(f$theta, each = n_sims), n_sims, 2))
      sweep(matrix(stats::rnorm(2 * n_sims), n_sims, 2) %*% L, 2, f$theta, "+")
    })
    for (s in seq_len(n_sims)) {
      ps <- lapply(draws, function(d) exp(d[s, ]))
      r <- forecast_engine(ps, groups, months, fp, seas, renewals, renewal_hazard_mult, warranty)
      tot <- rowSums(r[, c("existing", "future", "renewal"), drop = FALSE])
      if (poisson) tot <- stats::rpois(horizon, tot)
      sims[, s] <- tot
    }
    a <- (1 - conf_level) / 2
    out$lower <- apply(sims, 1, stats::quantile, probs = a, names = FALSE); out$upper <- apply(sims, 1, stats::quantile, probs = 1 - a, names = FALSE)
    cs <- apply(sims, 2, cumsum); if (horizon == 1) cs <- matrix(cs, 1)
    out$cum_lower <- apply(cs, 1, stats::quantile, probs = a, names = FALSE); out$cum_upper <- apply(cs, 1, stats::quantile, probs = 1 - a, names = FALSE)
    attr(out, "sims") <- sims
  }
  if (!is.null(cost_per_repair)) {
    out$expected_cost <- out$expected * cost_per_repair; out$cumulative_cost <- out$cumulative * cost_per_repair
    if (n_sims > 0) { out$cost_lower <- out$lower * cost_per_repair; out$cost_upper <- out$upper * cost_per_repair }
  }
  rownames(out) <- NULL
  attr(out, "asof") <- asof; attr(out, "fit") <- fits; attr(out, "seasonality") <- seas; attr(out, "renewals") <- renewals
  attr(out, "warranty_days") <- warranty_days; attr(out, "warranty_usage") <- warranty_usage; attr(out, "clock") <- clock
  attr(out, "cost_per_repair") <- cost_per_repair; attr(out, "future_production") <- if (nrow(fp)) fp else NULL
  attr(out, "conf_level") <- conf_level; attr(out, "n_at_risk") <- sum(groups$n)
  class(out) <- c("returns_forecast", "data.frame")
  out
}

#' @export
print.returns_forecast <- function(x, digits = 1, ...) {
  cat(sprintf("<returns forecast> %d months from %s, %s units at risk%s%s%s\n", nrow(x), x$label[1], fmt_n(attr(x, "n_at_risk")),
              if (!is.null(attr(x, "seasonality"))) ", seasonal" else "", if (isTRUE(attr(x, "renewals"))) ", renewals" else "",
              if (!is.null(attr(x, "future_production"))) sprintf(", %s future units", fmt_n(sum(attr(x, "future_production")$units))) else ""))
  show <- c("label", "at_risk_start", "expected", if ("lower" %in% names(x)) c("lower", "upper"), "cumulative", if ("expected_cost" %in% names(x)) "expected_cost")
  d <- as.data.frame(x)[, show]; d[-1] <- lapply(d[-1], round, digits = digits)
  print(d, row.names = FALSE, ...)
  cat(sprintf("total expected over the horizon: %s%s\n", fmt_n(sum(x$expected), digits),
              if ("cum_lower" %in% names(x)) sprintf("  (%.0f%% band %s to %s)", 100 * attr(x, "conf_level"), fmt_n(x$cum_lower[nrow(x)]), fmt_n(x$cum_upper[nrow(x)])) else ""))
  invisible(x)
}

#' Plot a returns forecast or backtest
#'
#' Bars for the claim history (when supplied), a line with a band for the
#' forecast, and red points for the actuals of a backtest.
#'
#' @param x A `returns_forecast` or `returns_backtest`.
#' @param history Optional data frame with `month` and `claims` ([claims_by_month()]).
#' @param per_1000 Backtests: draw claims per 1,000 vehicles in service, so a
#'   growing fleet does not look like a rising rate.
#' @param min_units For `per_1000`: months with fewer vehicles in service are not drawn.
#' @param ... Ignored.
#' @return A ggplot object.
#' @export
plot.returns_forecast <- function(x, history = NULL, per_1000 = FALSE, min_units = 1000, ...) {
  d <- as.data.frame(x)
  if (per_1000) {
    if (!"units_in_service" %in% names(d)) stop("`per_1000` needs a backtest (backtest_forecast()) with units in service", call. = FALSE)
    d <- d[d$units_in_service >= min_units, , drop = FALSE]
    if (!nrow(d)) stop("no month with at least `min_units` vehicles in service", call. = FALSE)
    d$expected <- d$expected_per_1000; d$actual <- d$actual_per_1000; d$lower <- d$lower_per_1000; d$upper <- d$upper_per_1000
    history <- NULL
  }
  p <- ggplot2::ggplot()
  if (!is.null(history)) {
    h <- as.data.frame(history); check_cols(h, c("month", "claims"), "history")
    h$month <- if (inherits(h$month, "Date")) month_start(h$month) else parse_month(as.character(h$month))
    p <- p + ggplot2::geom_col(data = h, ggplot2::aes(x = .data$month, y = .data$claims), fill = "grey70", width = 25)
  }
  if ("lower" %in% names(d)) p <- p + ggplot2::geom_ribbon(data = d, ggplot2::aes(x = .data$month, ymin = .data$lower, ymax = .data$upper), fill = "steelblue", alpha = 0.2)
  p <- p + ggplot2::geom_line(data = d, ggplot2::aes(x = .data$month, y = .data$expected), colour = "steelblue4", linewidth = 0.9) +
    ggplot2::geom_point(data = d, ggplot2::aes(x = .data$month, y = .data$expected), colour = "steelblue4", size = 1.6)
  if ("actual" %in% names(d)) {
    a <- d[!is.na(d$actual), , drop = FALSE]
    p <- p + ggplot2::geom_point(data = a, ggplot2::aes(x = .data$month, y = .data$actual), colour = "firebrick", size = 2.2) +
      ggplot2::geom_line(data = a, ggplot2::aes(x = .data$month, y = .data$actual), colour = "firebrick", linewidth = 0.5, linetype = 2)
  }
  ok <- if ("actual" %in% names(d)) !is.na(d$actual) else rep(FALSE, nrow(d))
  gap <- if (any(ok) && sum(d$expected[ok]) > 0) sprintf("; actual %+.0f%% vs forecast over the months with data", 100 * (sum(d$actual[ok]) / sum(d$expected[ok]) - 1)) else ""
  p + ggplot2::labs(x = NULL, y = if (per_1000) "claims per 1,000 vehicles in service" else "claims per month",
                    title = if ("actual" %in% names(d)) "Returns backtest: forecast (blue) vs actual (red)" else "Returns forecast",
                    subtitle = sprintf("%s as of %s%s%s", if (per_1000) "model frozen" else "forecast", format(attr(x, "asof")),
                                       if (per_1000) sprintf("; band: %s", attr(x, "band") %||% "") else sprintf("; %s expected over %d months", fmt_n(sum(d$expected)), nrow(d)),
                                       if (per_1000) gap else if (!is.null(attr(x, "seasonality"))) "; seasonal hazard" else "")) +
    ggplot2::theme_minimal(base_size = 11)
}

# ---- per population ----------------------------------------------------------------------

#' Forecast returns by population: supplier, site, software ...
#'
#' Runs [forecast_returns()] once per population of the at-risk table with that
#' population's own fit and stacks the results: expected returns per month and
#' population with bands, plus a total whose band comes from adding the
#' simulated paths. The view a one-fleet forecast hides: a supplier that is a
#' small share of the fleet but most of next summer's claims.
#'
#' @param fit A `weibull_fits` / named list keyed by population (one fit for
#'   everybody also works).
#' @param at_risk From `at_risk(x, population = "supplier")`.
#' @param ... Passed to [forecast_returns()] (`horizon`, `seasonality`, `future_production`
#'   with a `population` column, `warranty_days`, `n_sims`, `seed` ...).
#' @return A data frame of class `returns_by` with `population`, `month`, `label`,
#'   `at_risk_start`, `expected`, `lower`, `upper`, `cumulative`, and the total as
#'   population `"total"`; attribute `forecasts` holds the individual forecasts.
#' @export
#' @examples
#' fits <- fit_weibull(camera_intervals, by = "supplier")
#' ar <- at_risk(camera_intervals, population = "supplier")
#' fb <- forecast_by(fits, ar, horizon = 12, n_sims = 50, seed = 1)
#' fb
#' plot(fb)
forecast_by <- function(fit, at_risk, ...) {
  groups <- as.data.frame(at_risk)
  if (!"population" %in% names(groups) || length(unique(groups$population)) < 2)
    stop("`at_risk` needs populations: at_risk(x, population = \"supplier\")", call. = FALSE)
  pops <- unique(groups$population)
  single <- inherits(fit, "weibull_fit")
  if (!single) {
    if (is.null(names(fit))) stop("`fit` must be a weibull_fit or a list of fits named by population", call. = FALSE)
    miss <- setdiff(pops, names(fit)); if (length(miss)) stop("no fit for population(s): ", paste(miss, collapse = ", "), call. = FALSE)
  }
  dots <- list(...); fp_all <- dots$future_production
  fcs <- list(); rows <- list()
  for (p in pops) {
    ar_p <- groups[groups$population == p, , drop = FALSE]
    for (a in c("asof", "clock", "rate_default", "usage_rate_default")) attr(ar_p, a) <- attr(at_risk, a)
    class(ar_p) <- c("at_risk", "data.frame")
    args <- dots
    if (!is.null(fp_all)) {
      fp <- as.data.frame(fp_all)
      if ("population" %in% names(fp)) fp <- fp[as.character(fp$population) == p, , drop = FALSE]
      else stop("`future_production` needs a `population` column when there are several populations", call. = FALSE)
      args$future_production <- if (nrow(fp)) fp else NULL
    }
    fc <- do.call(forecast_returns, c(list(fit = if (single) fit else fit[[p]], at_risk = ar_p), args))
    fcs[[p]] <- fc
    d <- as.data.frame(fc)
    rows[[p]] <- data.frame(population = p, month = d$month, label = d$label, at_risk_start = d$at_risk_start, expected = d$expected,
                            lower = if ("lower" %in% names(d)) d$lower else NA_real_, upper = if ("upper" %in% names(d)) d$upper else NA_real_,
                            cumulative = d$cumulative, stringsAsFactors = FALSE)
  }
  out <- do.call(rbind, rows)
  tot <- stats::aggregate(cbind(at_risk_start, expected) ~ month + label, data = out, FUN = sum)
  tot <- tot[order(tot$month), , drop = FALSE]
  sims <- lapply(fcs, function(f) attr(f, "sims"))
  if (all(!vapply(sims, is.null, logical(1)))) {
    S <- Reduce(`+`, sims); a <- (1 - (attr(fcs[[1]], "conf_level") %||% 0.9)) / 2
    tot$lower <- apply(S, 1, stats::quantile, probs = a, names = FALSE); tot$upper <- apply(S, 1, stats::quantile, probs = 1 - a, names = FALSE)
  } else { tot$lower <- NA_real_; tot$upper <- NA_real_ }
  tot$cumulative <- cumsum(tot$expected)
  out <- rbind(out, data.frame(population = "total", tot[, c("month", "label", "at_risk_start", "expected", "lower", "upper", "cumulative")], stringsAsFactors = FALSE))
  rownames(out) <- NULL
  attr(out, "forecasts") <- fcs; attr(out, "asof") <- attr(at_risk, "asof"); attr(out, "populations") <- pops
  class(out) <- c("returns_by", "data.frame")
  out
}

#' @export
print.returns_by <- function(x, digits = 1, ...) {
  pops <- attr(x, "populations")
  cat(sprintf("<returns by population> %d populations, %d months from %s, as of %s\n", length(pops), length(unique(x$month)), x$label[1], format(attr(x, "asof"))))
  d <- as.data.frame(x); tot <- d[d$population != "total", , drop = FALSE]
  sm <- stats::aggregate(expected ~ population, data = tot, FUN = sum)
  sm$share <- sprintf("%.0f%%", 100 * sm$expected / sum(sm$expected)); sm <- sm[order(-sm$expected), , drop = FALSE]; sm$expected <- round(sm$expected, digits)
  cat("expected over the horizon:\n"); print(sm, row.names = FALSE, ...)
  tt <- d[d$population == "total", c("label", "at_risk_start", "expected", if (any(!is.na(d$lower))) c("lower", "upper"), "cumulative")]
  tt[-1] <- lapply(tt[-1], round, digits = digits)
  cat("fleet total by month:\n"); print(tt, row.names = FALSE, ...)
  invisible(x)
}

#' @export
plot.returns_by <- function(x, total = FALSE, ...) {
  d <- as.data.frame(x)
  if (!total) d <- d[d$population != "total", , drop = FALSE]
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$month, y = .data$expected, group = .data$population))
  if (any(!is.na(d$lower))) p <- p + ggplot2::geom_ribbon(ggplot2::aes(ymin = .data$lower, ymax = .data$upper, fill = .data$population), alpha = 0.15, colour = NA)
  p + ggplot2::geom_line(ggplot2::aes(colour = .data$population), linewidth = 0.9) + ggplot2::geom_point(ggplot2::aes(colour = .data$population), size = 1.5) +
    ggplot2::facet_wrap(ggplot2::vars(.data$population), scales = "free_y") +
    ggplot2::labs(x = NULL, y = "expected claims per month", title = "Returns forecast by population",
                  subtitle = sprintf("as of %s; each population with its own fit", format(attr(x, "asof")))) +
    ggplot2::theme_minimal(base_size = 11) + ggplot2::theme(legend.position = "none")
}

# ---- seasonality -------------------------------------------------------------------------

#' Observed and expected claims by calendar month
#'
#' For each complete calendar month in the history: the claims observed and
#' the claims the (non-seasonal) Weibull fit expected given who was at risk
#' and how old they were. The ratio is the raw material of
#' [estimate_seasonality()] and a diagnostic on its own (a rising O/E in the
#' latest months means the fit is out of date).
#'
#' @param x An `fr_intervals` table.
#' @param fit A `weibull_fit`.
#' @param asof As-of date; partial final months are dropped.
#' @return A data frame: `month`, `label`, `observed`, `expected`, `units_at_risk`, `o_over_e`.
#' @export
#' @examples
#' tail(exposure_table(camera_intervals, fit_weibull(camera_intervals)))
exposure_table <- function(x, fit, asof = attr(x, "asof")) {
  check_cols(x, c("interval_start", "interval_end", "failed"), "intervals")
  if (is.null(asof)) asof <- max(as_date_safe(x$interval_end), na.rm = TRUE)
  asof <- as_date_safe(asof)
  st <- as.numeric(as_date_safe(x$interval_start)); en <- as.numeric(as_date_safe(x$interval_end)); f <- x$failed %in% 1
  last_full <- if (asof == month_end(asof)) month_start(asof) else add_months(month_start(asof), -1)
  ms <- month_seq(as.Date(min(st), origin = "1970-01-01"), last_full)
  if (!length(ms)) stop("no complete months before `asof`", call. = FALSE)
  me <- as.numeric(month_end(ms)) + 1; ms_n <- as.numeric(ms)
  b <- fit$beta; e <- fit$eta
  obs <- expct <- units <- numeric(length(ms))
  for (i in seq_along(ms)) {
    a_start <- pmax(ms_n[i], st) - st; a_end <- pmin(me[i], en) - st
    on <- a_end > a_start
    expct[i] <- sum(-expm1(-(H_w(a_end[on], b, e) - H_w(a_start[on], b, e))))
    units[i] <- sum(on); obs[i] <- sum(f & en >= ms_n[i] & en < me[i])
  }
  data.frame(month = ms, label = month_label(ms), observed = obs, expected = expct, units_at_risk = units, o_over_e = ifelse(expct > 0, obs / expct, NA_real_),
             stringsAsFactors = FALSE)
}

#' Calendar-month hazard multipliers
#'
#' Pools the observed and expected claims of [exposure_table()] by calendar
#' month across years and returns twelve multipliers, shrunk towards 1 for
#' months with little exposure and normalised so the exposure-weighted mean is
#' 1 (the Weibull keeps the level; the multipliers carry only the shape of the
#' year). A camera whose water-ingress failures peak in the humid months is
#' the classic case.
#'
#' @param fit A `weibull_fit`.
#' @param x An `fr_intervals` table.
#' @param asof As-of date.
#' @param shrink Pseudo-count added to observed and expected before the ratio.
#' @return An object of class `seasonality`: `multiplier` (12, January first),
#'   `table` and `exposure`; `print` and `plot` methods.
#' @export
#' @examples
#' s <- estimate_seasonality(fit_weibull(camera_intervals), camera_intervals)
#' s
#' plot(s)
estimate_seasonality <- function(fit, x, asof = attr(x, "asof"), shrink = 2) {
  ex <- exposure_table(x, fit, asof = asof)
  moy <- as.integer(format(ex$month, "%m"))
  obs <- as.numeric(tapply(ex$observed, factor(moy, levels = 1:12), sum)); obs[is.na(obs)] <- 0
  expct <- as.numeric(tapply(ex$expected, factor(moy, levels = 1:12), sum)); expct[is.na(expct)] <- 0
  mult <- (obs + shrink) / (expct + shrink)
  if (sum(expct) > 0) mult <- mult * sum(expct) / sum(expct * mult)
  structure(list(multiplier = mult, table = data.frame(month = 1:12, name = month.abb, observed = obs, expected = expct, multiplier = mult), exposure = ex, shrink = shrink),
            class = "seasonality")
}

#' @export
print.seasonality <- function(x, ...) {
  cat("<seasonality> calendar-month hazard multipliers (exposure-weighted mean 1)\n")
  d <- x$table; d$observed <- round(d$observed); d$expected <- round(d$expected, 1); d$multiplier <- round(d$multiplier, 2)
  print(d, row.names = FALSE, ...)
  invisible(x)
}

#' @export
plot.seasonality <- function(x, ...) {
  d <- x$table; d$name <- factor(d$name, levels = month.abb)
  ggplot2::ggplot(d, ggplot2::aes(x = .data$name, y = .data$multiplier)) +
    ggplot2::geom_col(fill = "steelblue") + ggplot2::geom_hline(yintercept = 1, linetype = 2) +
    ggplot2::labs(x = NULL, y = "hazard multiplier", title = "Calendar seasonality", subtitle = "observed / expected claims by calendar month, pooled across years") +
    ggplot2::theme_minimal(base_size = 11)
}

# ---- history and backtest ----------------------------------------------------------------

#' Claims and vehicles in service by calendar month
#'
#' @param x An `fr_intervals` table.
#' @param asof As-of date.
#' @return A data frame: `month`, `label`, `claims`, `units_in_service`, `claims_per_1000`.
#' @export
#' @examples
#' tail(claims_by_month(camera_intervals))
claims_by_month <- function(x, asof = attr(x, "asof")) {
  check_cols(x, c("vin", "in_service", "interval_end", "failed"), "intervals")
  asof <- as_date_safe(asof %||% max(as_date_safe(x$interval_end), na.rm = TRUE))
  ins <- as_date_safe(x$in_service[!duplicated(x$vin)]); ins <- ins[!is.na(ins) & ins <= asof]
  ev <- as_date_safe(x$interval_end)[x$failed %in% 1]
  ms <- month_seq(min(c(ins, ev), na.rm = TRUE), asof)
  me <- as.numeric(month_end(ms)); ins_n <- as.numeric(ins)
  units <- vapply(me, function(d) sum(ins_n <= d), numeric(1))
  claims <- as.numeric(table(factor(as.character(month_start(ev)), levels = as.character(ms))))
  data.frame(month = ms, label = month_label(ms), claims = claims, units_in_service = units, claims_per_1000 = ifelse(units > 0, 1000 * claims / units, NA_real_),
             stringsAsFactors = FALSE)
}

#' Backtest the forecast from an earlier as-of date
#'
#' Rewinds the table to `asof` with [censor_at()], refits, estimates
#' seasonality from the rewound data only, feeds in the vehicles that really
#' entered service afterwards as the delivery plan, forecasts `horizon` months
#' and compares with what happened. Without parameter draws (`n_sims = 0`) the
#' band is a Poisson count band around the expectation.
#'
#' @param x An `fr_intervals` table (as of today).
#' @param asof The earlier date to forecast from.
#' @param horizon Months to forecast.
#' @param seasonality `TRUE` to estimate from the rewound data, `FALSE` for none,
#'   or a `seasonality` object / 12-vector to impose.
#' @param future_production `"actual"` (the vehicles that really arrived) or `"none"`.
#' @param ... Passed to [forecast_returns()] (`renewals`, `warranty_days`, `n_sims` ...).
#' @return A `returns_backtest` (also a `returns_forecast`) with `actual`,
#'   `units_in_service`, `expected_per_1000`, `actual_per_1000`, the band, and
#'   attributes `mape`, `cumulative_error`, `backtest_fit`.
#' @export
#' @examples
#' bt <- backtest_forecast(camera_intervals, asof = "2025-06-30", horizon = 12, n_sims = 0)
#' bt
#' plot(bt, per_1000 = TRUE)
backtest_forecast <- function(x, asof, horizon = 12, seasonality = TRUE, future_production = c("actual", "none"), ...) {
  asof <- as_date_safe(asof); future_production <- match.arg(future_production)
  y <- censor_at(x, asof)
  fit <- fit_weibull(y)
  seas <- if (isTRUE(seasonality)) estimate_seasonality(fit, y) else if (isFALSE(seasonality)) NULL else seasonality
  plan <- NULL
  if (future_production == "actual") {
    ins <- as_date_safe(x$in_service[!duplicated(x$vin)]); ins <- ins[!is.na(ins) & ins > asof]
    if (length(ins)) {
      m <- month_start(ins); lv <- sort(unique(m))
      plan <- data.frame(month = lv, units = as.numeric(table(factor(as.character(m), levels = as.character(lv)))))
      last_month <- if (asof < month_end(asof)) add_months(month_start(asof), horizon - 1) else add_months(month_start(asof), horizon)
      plan <- plan[plan$month <= last_month, , drop = FALSE]
      if (!nrow(plan)) plan <- NULL
    }
  }
  fc <- forecast_returns(fit, at_risk(y), horizon = horizon, asof = asof, seasonality = seas, future_production = plan, ...)
  full_asof <- attr(x, "asof") %||% max(as_date_safe(x$interval_end), na.rm = TRUE)
  ev_date <- as_date_safe(x$interval_end)[x$failed %in% 1]; ev_date <- ev_date[ev_date > asof]
  act <- as.numeric(table(factor(as.character(month_start(ev_date)), levels = as.character(fc$month))))
  act[month_end(fc$month) > full_asof] <- NA
  fc$actual <- act
  ins_all <- as.numeric(as_date_safe(x$in_service[!duplicated(x$vin)])); ins_all <- ins_all[!is.na(ins_all)]
  fc$units_in_service <- vapply(as.numeric(month_end(fc$month)), function(e) sum(ins_all <= e), numeric(1))
  if (!"lower" %in% names(fc)) {
    z <- stats::qnorm(0.95)
    fc$lower <- pmax(0, fc$expected - z * sqrt(fc$expected)); fc$upper <- fc$expected + z * sqrt(fc$expected)
    attr(fc, "band") <- "Poisson count band, expected +/- 1.645 sqrt(expected)"
  } else attr(fc, "band") <- sprintf("%.0f%% band from parameter draws", 100 * attr(fc, "conf_level"))
  u <- pmax(fc$units_in_service, 1)
  fc$expected_per_1000 <- 1000 * fc$expected / u; fc$actual_per_1000 <- 1000 * fc$actual / u
  fc$lower_per_1000 <- 1000 * fc$lower / u; fc$upper_per_1000 <- 1000 * fc$upper / u
  ok <- !is.na(act)
  attr(fc, "mape") <- if (any(ok & act > 0)) mean(abs(fc$expected[ok & act > 0] - act[ok & act > 0]) / act[ok & act > 0]) else NA_real_
  attr(fc, "cumulative_error") <- if (any(ok) && sum(act[ok]) > 0) (sum(fc$expected[ok]) - sum(act[ok])) / sum(act[ok]) else NA_real_
  attr(fc, "backtest_fit") <- fit
  class(fc) <- c("returns_backtest", class(fc))
  fc
}

#' @export
print.returns_backtest <- function(x, digits = 1, ...) {
  cat(sprintf("<returns backtest> forecast from %s, %d months; fit as of then: beta %.3f, eta %s\n", format(attr(x, "asof")), nrow(x),
              attr(x, "backtest_fit")$beta, fmt_n(attr(x, "backtest_fit")$eta)))
  d <- as.data.frame(x)[, c("label", "at_risk_start", "expected", "lower", "upper", "actual", "units_in_service", "expected_per_1000", "actual_per_1000")]
  d[-1] <- lapply(d[-1], round, digits = digits)
  print(d, row.names = FALSE, ...)
  ok <- !is.na(x$actual)
  cat(sprintf("months with actuals: %d; expected %s vs actual %s (%+.0f%%); mean abs. monthly error %.0f%%; band: %s\n", sum(ok),
              fmt_n(sum(x$expected[ok])), fmt_n(sum(x$actual[ok])), 100 * attr(x, "cumulative_error"), 100 * attr(x, "mape"), attr(x, "band")))
  invisible(x)
}

# ---- the reserve ---------------------------------------------------------------------------

#' Warranty reserve: expected claims to the end of each vehicle's warranty
#'
#' For every surviving part, the expected number of claims between now and the
#' vehicle's warranty expiry (days, or days and usage, whichever comes first),
#' summed by in-service cohort and priced.
#'
#' @param fit A `weibull_fit`.
#' @param x An `fr_intervals` table.
#' @param warranty_days Warranty length in days.
#' @param warranty_usage Optional usage limit; needs `usage_cum` and `usage_rate`
#'   columns (from [add_usage()]: `"miles_cum"`, `"miles_per_day"`).
#' @param usage_cum,usage_rate Column names for the cumulative usage at the as-of
#'   date and the usage per day.
#' @param cost_per_repair Cost of one return.
#' @param by Cohort rows: `"month"`, `"quarter"`, `"year"` or `"none"`.
#' @param renewals Count repeat claims (`TRUE`: expected claims = hazard increment)
#'   or first claims only.
#' @param asof As-of date.
#' @return A data frame of class `warranty_reserve`: `cohort`, `units`,
#'   `in_warranty`, `mean_remaining_months`, `expected_claims`, `expected_cost`;
#'   attribute `total`.
#' @export
#' @examples
#' fit <- fit_weibull(camera_intervals)
#' warranty_reserve(fit, camera_intervals, warranty_days = 1095, cost_per_repair = 850,
#'                  by = "quarter")
warranty_reserve <- function(fit, x, warranty_days, warranty_usage = NULL, usage_cum = NULL, usage_rate = NULL, cost_per_repair = 1,
                             by = c("month", "quarter", "year", "none"), renewals = TRUE, asof = attr(x, "asof")) {
  by <- match.arg(by)
  check_cols(x, c("vin", "in_service", "runtime_days", "censor", usage_cum, usage_rate), "intervals")
  asof <- as_date_safe(asof %||% max(as_date_safe(x$interval_end), na.rm = TRUE))
  s <- as.data.frame(x)[x$censor %in% 1 & x$runtime_days > 0, , drop = FALSE]
  a <- as.numeric(s$runtime_days)
  w <- pmax(0, warranty_days - as.numeric(asof - as_date_safe(s$in_service)))
  if (!is.null(warranty_usage)) {
    if (is.null(usage_cum) || is.null(usage_rate)) stop("`warranty_usage` needs `usage_cum` and `usage_rate` columns (see add_usage())", call. = FALSE)
    rt <- as.numeric(s[[usage_rate]]); rt[is.na(rt) | rt <= 0] <- stats::median(rt[is.finite(rt) & rt > 0])
    w_u <- pmax(0, (warranty_usage - as.numeric(s[[usage_cum]])) / rt); w_u[is.na(w_u)] <- Inf
    w <- pmin(w, w_u)
  }
  dH <- H_w(a + w, fit$beta, fit$eta) - H_w(a, fit$beta, fit$eta)
  e <- if (renewals) dH else -expm1(-dH)
  coh <- if (by == "none") rep("all", nrow(s)) else period_label(period_floor(as_date_safe(s$in_service), by), by)
  lv <- if (by == "none") "all" else period_label(sort(unique(period_floor(as_date_safe(s$in_service), by))), by)
  f <- factor(coh, levels = lv)
  out <- data.frame(cohort = lv, units = as.integer(table(f)), in_warranty = as.integer(tapply(w > 0, f, sum)),
                    mean_remaining_months = as.numeric(tapply(w, f, mean)) / 30.4375, expected_claims = as.numeric(tapply(e, f, sum)), stringsAsFactors = FALSE)
  for (cn in c("in_warranty", "mean_remaining_months", "expected_claims")) out[[cn]][is.na(out[[cn]])] <- 0
  out$expected_cost <- out$expected_claims * cost_per_repair
  rownames(out) <- NULL
  attr(out, "total") <- c(units = sum(out$units), in_warranty = sum(out$in_warranty), expected_claims = sum(out$expected_claims), expected_cost = sum(out$expected_cost))
  attr(out, "asof") <- asof; attr(out, "warranty_days") <- warranty_days; attr(out, "warranty_usage") <- warranty_usage
  attr(out, "cost_per_repair") <- cost_per_repair; attr(out, "renewals") <- renewals
  class(out) <- c("warranty_reserve", "data.frame")
  out
}

#' @export
print.warranty_reserve <- function(x, ...) {
  tot <- attr(x, "total")
  cat(sprintf("<warranty reserve> as of %s, %s-day%s warranty: %s surviving parts, %s still in warranty\n", format(attr(x, "asof")), fmt_n(attr(x, "warranty_days")),
              if (!is.null(attr(x, "warranty_usage"))) sprintf(" / %s-usage", fmt_n(attr(x, "warranty_usage"))) else "", fmt_n(tot[["units"]]), fmt_n(tot[["in_warranty"]])))
  d <- as.data.frame(x); d$mean_remaining_months <- round(d$mean_remaining_months, 1); d$expected_claims <- round(d$expected_claims, 1); d$expected_cost <- round(d$expected_cost)
  print(d, row.names = FALSE, ...)
  cat(sprintf("expected claims to end of warranty: %s%s%s\n", fmt_n(tot[["expected_claims"]], 1),
              if (attr(x, "cost_per_repair") != 1) sprintf("; cost %s", fmt_n(tot[["expected_cost"]])) else "",
              if (isTRUE(attr(x, "renewals"))) " (repeat claims included)" else ""))
  invisible(x)
}
