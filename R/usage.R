# Usage clocks: miles, hours or cycles on every interval, from odometer-style
# readings or a daily telemetry table.

#' Put a usage clock on every interval
#'
#' Days are the default clock, but many parts age by use. Given either
#' cumulative **readings** (odometer at delivery, at each visit, at the pull
#' date: `vin`, `date`, value) or a **daily** table of usage per vehicle-day
#' (`vin`, `date`, value), this adds three columns per usage variable to the
#' intervals: the usage accumulated during the interval (`miles`: the usage
#' clock for `fit_weibull(x, time = "miles")`), the vehicle's cumulative usage
#' at the end of the interval (`miles_cum`, for [cohort_chart()] on the usage
#' axis and the two-dimensional warranty) and the interval's usage per day
#' (`miles_per_day`, the rate [at_risk()] converts with).
#'
#' Readings are interpolated linearly between dates; after the last reading
#' the value is extended at the vehicle's average rate (`extrapolate = "rate"`)
#' or held flat. A reading of 0 at the in-service date is assumed when the
#' first reading is later.
#'
#' @param x An `fr_intervals` table.
#' @param usage A data frame of readings or daily values.
#' @param cols Usage column(s) in `usage`, e.g. `"miles"`.
#' @param source `"readings"` (cumulative values at dates) or `"daily"` (usage per day).
#' @param vin,date Column names in `usage`.
#' @param extrapolate For readings: `"rate"` or `"flat"` beyond the last reading.
#' @return `x` with `<col>`, `<col>_cum` and `<col>_per_day` added; vehicles
#'   without usage data get `NA`. Attribute `usage_cols` lists the variables.
#' @export
#' @examples
#' sim <- simulate_fleet(600, beta = 2, eta = 60000, asof = "2026-06-30",
#'                       usage_rate = list(mean = 50, sd_log = 0.5), usage_driven = TRUE, seed = 3)
#' iv <- build_intervals(sim$claims, sim$fleet, asof = "2026-06-30", verbose = FALSE)
#' iv <- add_usage(iv, sim$readings, cols = "miles")
#' head(iv[, c("vin", "runtime_days", "failed", "miles", "miles_cum", "miles_per_day")])
#' fit_weibull(iv, time = "miles", unit = "miles")
add_usage <- function(x, usage, cols, source = c("readings", "daily"), vin = "vin", date = "date", extrapolate = c("rate", "flat")) {
  source <- match.arg(source); extrapolate <- match.arg(extrapolate)
  check_cols(x, c("vin", "interval_start", "interval_end", "in_service", "runtime_days"), "intervals")
  usage <- as.data.frame(usage)
  check_cols(usage, c(vin, date, cols), "`usage`")
  u_vin <- as.character(usage[[vin]]); u_date <- as.numeric(as_date_safe(usage[[date]]))
  ok <- !is.na(u_vin) & !is.na(u_date)
  usage <- usage[ok, , drop = FALSE]; u_vin <- u_vin[ok]; u_date <- u_date[ok]
  x_vin <- as.character(x$vin)
  st <- as.numeric(as_date_safe(x$interval_start)); en <- as.numeric(as_date_safe(x$interval_end)); ins <- as.numeric(as_date_safe(x$in_service))
  has_usage <- x_vin %in% unique(u_vin)
  for (cn in cols) {
    val <- as.numeric(usage[[cn]])
    r <- if (source == "daily") usage_daily(u_vin, u_date, val, x_vin, st, en) else usage_readings(u_vin, u_date, val, x_vin, st, en, ins, extrapolate)
    u <- r$end - r$start
    u[!has_usage] <- NA_real_
    x[[cn]] <- u
    x[[paste0(cn, "_cum")]] <- ifelse(has_usage, r$end, NA_real_)
    x[[paste0(cn, "_per_day")]] <- ifelse(x$runtime_days > 0, u / x$runtime_days, NA_real_)
  }
  attr(x, "usage_cols") <- unique(c(attr(x, "usage_cols"), cols))
  n_missing <- sum(!has_usage[!duplicated(x_vin)])
  if (n_missing > 0) message(sprintf("add_usage: %s vehicles have no usage data (NA)", fmt_n(n_missing)))
  x
}

# daily table: cumulative sum per vehicle, looked up at the interval start and end
usage_daily <- function(u_vin, u_date, val, x_vin, st, en) {
  val[is.na(val)] <- 0
  o <- order(u_vin, u_date)
  u_vin <- u_vin[o]; u_date <- u_date[o]; val <- val[o]
  vins <- unique(u_vin); vid <- match(u_vin, vins)
  cum <- stats::ave(val, vid, FUN = cumsum)
  K <- 1e6
  key <- vid * K + u_date
  lookup <- function(q_vin, q_date) {
    q_id <- match(q_vin, vins)
    q_key <- q_id * K + q_date
    idx <- findInterval(q_key, key)
    out <- numeric(length(q_key))
    hit <- idx > 0 & !is.na(q_id)
    same <- hit & vid[pmax(idx, 1L)] == q_id
    out[same] <- cum[idx[same]]
    out[is.na(q_id)] <- NA_real_
    out
  }
  list(start = lookup(x_vin, st), end = lookup(x_vin, en))
}

# readings: linear interpolation per vehicle, extended at the average rate (or flat)
usage_readings <- function(u_vin, u_date, val, x_vin, st, en, ins, extrapolate) {
  ok <- !is.na(val)
  u_vin <- u_vin[ok]; u_date <- u_date[ok]; val <- val[ok]
  start <- rep(NA_real_, length(x_vin)); end <- start
  u_split <- split(seq_along(u_vin), u_vin); x_split <- split(seq_along(x_vin), x_vin)
  for (v in intersect(names(x_split), names(u_split))) {
    ui <- u_split[[v]]; xi <- x_split[[v]]
    d <- u_date[ui]; r <- val[ui]
    o <- order(d); d <- d[o]; r <- r[o]
    keep <- !duplicated(d, fromLast = TRUE)
    d <- d[keep]; r <- r[keep]
    ins_v <- ins[xi][1]
    if (!is.na(ins_v) && min(d) > ins_v) { d <- c(ins_v, d); r <- c(0, r) }
    q <- c(st[xi], en[xi])
    if (length(d) == 1) {
      val_q <- rep(r, length(q))
    } else {
      val_q <- stats::approx(d, r, xout = q, rule = 2, ties = max)$y
      if (extrapolate == "rate") {
        rate <- (r[length(r)] - r[1]) / max(1, d[length(d)] - d[1])
        late <- q > d[length(d)]
        val_q[late] <- r[length(r)] + rate * (q[late] - d[length(d)])
      }
    }
    n <- length(xi)
    start[xi] <- val_q[seq_len(n)]; end[xi] <- val_q[n + seq_len(n)]
  }
  list(start = start, end = end)
}
