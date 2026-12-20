# Cohort charts: claims by deployment cohort (rows) against calendar time, age
# in service or usage (columns), with exposure, margins, the conversion to life
# data and the signature read. nevada_chart() is the calendar special case.

# assign dates to cohort bins: a regular period, or custom breaks ([b_k, b_k+1))
bin_dates <- function(d, by, breaks = NULL) {
  d <- as_date_safe(d)
  if (is.null(breaks)) {
    s <- period_floor(d, by)
    return(list(start = s, end = period_end(s, by), label = period_label(s, by), by = by))
  }
  b <- sort(unique(as_date_safe(breaks)))
  if (length(b) < 2) stop("`breaks` needs at least two dates", call. = FALSE)
  k <- findInterval(as.numeric(d), as.numeric(b))
  ok <- !is.na(k) & k >= 1 & k < length(b)
  start <- as.Date(rep(NA_real_, length(d)), origin = "1970-01-01"); end <- start
  start[ok] <- b[k[ok]]; end[ok] <- b[k[ok] + 1L] - 1L
  list(start = start, end = end, label = ifelse(ok, format(start), NA_character_), by = "custom")
}

#' Claims by cohort against calendar time, age in service or usage
#'
#' The generalisation of the Nevada chart. Rows are deployment cohorts
#' (`cohort_col` binned by week, month, quarter, year or custom `breaks`);
#' columns are one of three axes:
#' \describe{
#'   \item{`"calendar"`}{Calendar periods of the claim date: the **Nevada
#'     chart**. A calendar effect (a season, a software release, a campaign)
#'     runs straight down a column; age runs along the diagonals.}
#'   \item{`"age"`}{Months in service at the claim: the warranty triangle with
#'     the age diagonal straightened into columns. Each cell's denominator is
#'     the cohort's **exposure**, the vehicles observed long enough to have
#'     reached that age, so young cohorts compare fairly with old ones;
#'     `cumulative` along a row is the cumulative claims per thousand.}
#'   \item{`"usage"`}{Bins of a cumulative usage variable at the claim (miles,
#'     hours; `usage_col`, a `*_cum` column from [add_usage()]), with exposure =
#'     vehicles whose usage has reached the bin.}
#' }
#' A production effect (a bad lot) runs along a row on any axis; use
#' `cohort_col = "build_date"` to make the rows build cohorts.
#'
#' @param x An `fr_intervals` table.
#' @param axis `"calendar"`, `"age"` or `"usage"`.
#' @param by Cohort granularity: `"month"`, `"quarter"`, `"year"` or `"week"`.
#' @param breaks Optional custom cohort boundaries (dates); overrides `by`.
#' @param period_by Calendar axis: width of the columns (default: same as `by`).
#' @param bin Age axis: bin width in months (default 1). Usage axis: bin width
#'   in the usage unit (default: a round tenth of the maximum).
#' @param bin_breaks Explicit, possibly unequal bin boundaries for the age or
#'   usage axis, e.g. `c(0, 1, 3, 6, 12, 24, 36)`; claims beyond the last
#'   boundary are dropped and counted.
#' @param usage_col Usage axis: the cumulative usage column (`"miles_cum"`).
#' @param events `"all"` claims (repeat claims included: the warranty view) or
#'   `"first"` claims only (vehicles leave the exposure once they have claimed,
#'   which is what a first-failure Weibull assumes).
#' @param asof As-of date; defaults to the table's attribute.
#' @param from,to Calendar axis: first and last period to show (any date in them).
#' @param cohort_col,event_col,failed_col Column names for the cohort date, the
#'   claim date and the failure flag.
#' @return A `cohort_chart` (also `nevada_chart` on the calendar axis) with
#'   `counts` (claims, cohorts x columns), `exposure` (the denominator of each
#'   cell), `fleet` (units per cohort), `cohort_start`/`cohort_end`, and either
#'   `period_start`/`period_end` or `bin_start`/`bin_end`, plus `asof`, `axis`,
#'   `events`. Methods: `print`, `summary`, `as.data.frame`, `plot`,
#'   [as_lifedata()], [fit_weibull()], [chart_signature()], [write_chart()].
#' @export
#' @examples
#' nv <- nevada_chart(camera_intervals)
#' nv
#' plot(nv, margins = TRUE)
#' lc <- cohort_chart(camera_intervals, axis = "age", by = "quarter", bin = 3)
#' plot(lc, value = "cumulative")
#' lot <- cohort_chart(badlot_intervals, axis = "age", cohort_col = "build_date", bin = 3)
#' plot(lot, margins = TRUE)
cohort_chart <- function(x, axis = c("calendar", "age", "usage"), by = c("month", "quarter", "year", "week"), breaks = NULL,
                         period_by = NULL, bin = NULL, bin_breaks = NULL, usage_col = NULL, events = c("all", "first"),
                         asof = attr(x, "asof"), from = NULL, to = NULL,
                         cohort_col = "in_service", event_col = "interval_end", failed_col = "failed") {
  axis <- match.arg(axis); by <- match.arg(by); events <- match.arg(events)
  period_by <- if (is.null(period_by)) by else match.arg(period_by, c("month", "quarter", "year", "week"))
  check_cols(x, c("vin", cohort_col, event_col, failed_col), "intervals")
  if (events == "first") check_cols(x, "event_number", "intervals")
  x <- as.data.frame(x)
  if (is.null(asof)) asof <- max(as_date_safe(x[[event_col]]), na.rm = TRUE)
  asof <- as_date_safe(asof)
  coh_date <- as_date_safe(x[[cohort_col]]); ev_date <- as_date_safe(x[[event_col]])
  ok <- !is.na(coh_date) & coh_date <= asof
  x <- x[ok, , drop = FALSE]; coh_date <- coh_date[ok]; ev_date <- ev_date[ok]
  # one unit per vehicle, in the cohort of its cohort date
  first <- !duplicated(x$vin)
  cb <- bin_dates(coh_date[first], by, breaks)
  keep_unit <- !is.na(cb$start)
  cohort_start <- sort(unique(cb$start[keep_unit]))
  cohort_end <- if (is.null(breaks)) period_end(cohort_start, by) else { b <- sort(unique(as_date_safe(breaks))); b[match(cohort_start, b) + 1L] - 1L }
  cohort_label <- if (is.null(breaks)) period_label(cohort_start, by) else format(cohort_start)
  unit_coh <- cb$start[keep_unit]; unit_vin <- x$vin[first][keep_unit]
  fleet <- as.integer(table(factor(as.character(unit_coh), levels = as.character(cohort_start))))
  by_used <- if (is.null(breaks)) by else "custom"
  is_fail <- x[[failed_col]] %in% 1 & !is.na(ev_date) & ev_date <= asof
  if (events == "first") is_fail <- is_fail & x$event_number %in% 1
  row_coh <- bin_dates(coh_date, by, breaks)$start
  is_fail <- is_fail & !is.na(row_coh) & x$vin %in% unit_vin
  base <- list(fleet = fleet, cohort_start = cohort_start, cohort_end = cohort_end, by = by_used, axis = axis, events = events,
               asof = asof, cohort_col = cohort_col, dropped_units = sum(!keep_unit))

  if (axis == "calendar") {
    claim_coh <- row_coh[is_fail]; claim_per <- period_floor(ev_date[is_fail], period_by)
    from <- if (is.null(from)) (if (any(is_fail)) min(claim_per) else min(cohort_start)) else period_floor(as_date_safe(from), period_by)
    to <- if (is.null(to)) period_floor(asof, period_by) else period_floor(as_date_safe(to), period_by)
    period_start <- period_seq(from, to, period_by)
    if (!length(period_start)) stop("empty period range: check `from`, `to` and `asof`", call. = FALSE)
    period_end_ <- period_end(period_start, period_by)
    in_win <- claim_per >= from & claim_per <= to
    counts <- table(factor(as.character(claim_coh[in_win]), levels = as.character(cohort_start)),
                    factor(as.character(claim_per[in_win]), levels = as.character(period_start)))
    counts <- matrix(as.integer(counts), nrow = length(cohort_start), dimnames = list(cohort = cohort_label, period = period_label(period_start, period_by)))
    before <- as.integer(table(factor(as.character(claim_coh[claim_per < from]), levels = as.character(cohort_start))))
    deployed <- outer(as.numeric(cohort_start), as.numeric(period_end_), `<=`)
    exposure <- deployed * fleet; dimnames(exposure) <- dimnames(counts)
    out <- c(list(counts = counts, exposure = exposure), base,
             list(period_by = period_by, period_start = period_start, period_end = period_end_, claims_before_window = before))
    return(structure(out, class = c("nevada_chart", "cohort_chart")))
  }

  # ---- age / usage axis: exposure = units that reached the bin -------------------------------
  vin_f <- factor(x$vin, levels = unit_vin)
  obs_end <- as.numeric(tapply(as.numeric(ev_date), vin_f, max, na.rm = TRUE))
  unit_from <- as.numeric(tapply(as.numeric(coh_date), vin_f, min, na.rm = TRUE))
  if (axis == "age") {
    unit_val <- (obs_end - unit_from) / 30.4375
    claim_val <- as.numeric(ev_date[is_fail] - coh_date[is_fail]) / 30.4375
    bin <- bin %||% 1; unit_name <- "months"; unit_lab <- "months in service"
  } else {
    if (is.null(usage_col)) stop("`usage_col` is needed for the usage axis (e.g. \"miles_cum\" from add_usage())", call. = FALSE)
    check_cols(x, usage_col, "intervals")
    u <- as.numeric(x[[usage_col]])
    last_row <- tapply(seq_len(nrow(x)), vin_f, function(i) i[which.max(as.numeric(ev_date[i]))])
    unit_val <- u[as.integer(last_row)]; claim_val <- u[is_fail]
    if (is.null(bin)) { mx <- max(c(unit_val, claim_val), na.rm = TRUE); bin <- signif(mx / 10, 1) }
    unit_name <- usage_col; unit_lab <- usage_col
  }
  claim_coh <- row_coh[is_fail]
  claim_ok <- !is.na(claim_val) & claim_val >= 0
  claim_val <- claim_val[claim_ok]; claim_coh <- claim_coh[claim_ok]
  top <- max(c(unit_val, claim_val), na.rm = TRUE)
  if (!is.null(bin_breaks)) {
    bb <- sort(unique(as.numeric(bin_breaks)))
    if (length(bb) < 2) stop("`bin_breaks` needs at least two boundaries", call. = FALSE)
    bin_start <- bb[-length(bb)]; bin_end <- bb[-1]; n_bins <- length(bin_start)
    k_claim <- findInterval(claim_val, bb) - 1L
    beyond <- claim_val >= bb[length(bb)] | claim_val < bb[1]
    bin <- NA_real_
  } else {
    n_bins <- max(1L, as.integer(ceiling(top / bin)))
    bin_start <- (seq_len(n_bins) - 1L) * bin; bin_end <- bin_start + bin
    k_claim <- pmin(floor(claim_val / bin), n_bins - 1L)
    beyond <- rep(FALSE, length(claim_val))
  }
  counts <- table(factor(as.character(claim_coh[!beyond]), levels = as.character(cohort_start)), factor(k_claim[!beyond], levels = 0:(n_bins - 1L)))
  counts <- matrix(as.integer(counts), nrow = length(cohort_start))
  val_at_risk <- unit_val
  first_val <- rep(NA_real_, length(unit_vin))
  if (events == "first") {
    ff <- is_fail & x$event_number %in% 1
    if (any(ff)) {
      fv <- if (axis == "age") as.numeric(ev_date[ff] - coh_date[ff]) / 30.4375 else as.numeric(x[[usage_col]][ff])
      first_val[match(x$vin[ff], unit_vin)] <- fv
    }
    val_at_risk <- ifelse(is.na(first_val), unit_val, pmin(unit_val, first_val))
  }
  exposure <- matrix(0L, length(cohort_start), n_bins)
  coh_idx <- match(as.character(unit_coh), as.character(cohort_start))
  okv <- !is.na(val_at_risk) & !is.na(coh_idx)
  for (k in seq_len(n_bins)) {
    reached <- okv & val_at_risk > bin_start[k]
    if (events == "first") reached <- reached & (is.na(first_val) | first_val >= bin_start[k])
    exposure[, k] <- as.integer(table(factor(coh_idx[reached], levels = seq_along(cohort_start))))
  }
  lab_num <- function(v) if (axis == "age") as.character(v) else format(v, big.mark = ",", trim = TRUE, scientific = FALSE)
  dimnames(counts) <- list(cohort = cohort_label, bin = paste0(lab_num(bin_start), "-", lab_num(bin_end))); dimnames(exposure) <- dimnames(counts)
  out <- c(list(counts = counts, exposure = exposure), base,
           list(bin = bin, bin_start = bin_start, bin_end = bin_end, unit = unit_name, unit_label = unit_lab, usage_col = usage_col,
                units_without_value = sum(is.na(unit_val)), claims_beyond_max = sum(beyond)))
  structure(out, class = "cohort_chart")
}

#' The Nevada chart
#'
#' Deployment cohorts (rows) by calendar period of the claim (columns), with
#' the number of vehicles in each cohort. Age runs along the diagonals, a
#' calendar effect straight down a column, a bad cohort along a row. This is
#' [cohort_chart()] with `axis = "calendar"`.
#'
#' @inheritParams cohort_chart
#' @param ... Passed to [cohort_chart()] (`from`, `to`, `events`, `cohort_col`, ...).
#' @return A `nevada_chart` (see [cohort_chart()]).
#' @export
#' @examples
#' nv <- nevada_chart(camera_intervals, by = "quarter")
#' nv
#' plot(nv, value = "rate", margins = TRUE)
#' fit_weibull(nv)                       # a Weibull from the chart alone
nevada_chart <- function(x, by = c("month", "quarter", "year", "week"), period_by = NULL, ...) {
  by <- match.arg(by)
  cohort_chart(x, axis = "calendar", by = by, period_by = period_by, ...)
}

# per-1,000 rate of each cell and its cumulative sum along the row
chart_rates <- function(x) {
  denom <- if (is.null(x$exposure)) matrix(x$fleet, nrow(x$counts), ncol(x$counts)) else x$exposure
  rate <- ifelse(denom > 0, 1000 * x$counts / denom, NA_real_)
  rate <- matrix(rate, nrow(x$counts), ncol(x$counts), dimnames = dimnames(x$counts))
  cum <- t(apply(rate, 1, function(r) cumsum(ifelse(is.na(r), 0, r))))
  if (nrow(rate) == 1) cum <- matrix(cum, 1)
  cum[is.na(rate)] <- NA_real_
  dimnames(cum) <- dimnames(x$counts)
  list(rate = rate, cumulative = cum, denom = denom)
}

#' @export
print.cohort_chart <- function(x, max_rows = 12, max_cols = 10, ...) {
  nr <- nrow(x$counts); nc <- ncol(x$counts)
  what <- if (x$axis == "calendar") sprintf("%s periods", x$period_by) else sprintf("%s bins", x$unit)
  cat(sprintf("<%s> %d %s cohorts x %d %s, %s vehicles, %s claims (%s), as of %s\n",
              if (x$axis == "calendar") "Nevada chart" else paste("cohort chart,", x$axis, "axis"), nr, x$by, nc, what,
              fmt_n(sum(x$fleet)), fmt_n(sum(x$counts)), if (x$events == "first") "first claims only" else "all claims", format(x$asof)))
  if (!is.null(x$claims_before_window) && sum(x$claims_before_window) > 0) cat(sprintf("  %s claims before the first column (left-truncated in the fit)\n", fmt_n(sum(x$claims_before_window))))
  show_r <- if (nr > max_rows) c(1:(max_rows - 1), nr) else seq_len(nr)
  show_c <- if (nc > max_cols) c(1:(max_cols - 1), nc) else seq_len(nc)
  tab <- cbind(units = x$fleet[show_r], x$counts[show_r, show_c, drop = FALSE])
  if (nc > max_cols) colnames(tab)[max_cols] <- paste0("...", colnames(tab)[max_cols])
  print(tab, ...)
  if (nr > max_rows) cat("# ...", nr - max_rows, "more cohorts\n")
  cat("  (claim counts; as.data.frame() gives exposure and rates, plot() the heat map)\n")
  invisible(x)
}

#' @export
summary.cohort_chart <- function(object, ...) {
  x <- object; r <- chart_rates(x)
  last <- apply(r$cumulative, 1, function(v) { v <- v[!is.na(v)]; if (length(v)) v[length(v)] else NA_real_ })
  data.frame(cohort = rownames(x$counts), cohort_start = x$cohort_start, units = x$fleet, claims = rowSums(x$counts),
             claims_per_1000 = 1000 * rowSums(x$counts) / pmax(x$fleet, 1), cumulative_per_1000 = last, stringsAsFactors = FALSE)
}

#' @export
as.data.frame.cohort_chart <- function(x, ...) {
  nr <- nrow(x$counts); nc <- ncol(x$counts); r <- chart_rates(x)
  col_start <- if (x$axis == "calendar") x$period_start else x$bin_start
  data.frame(cohort = rep(rownames(x$counts), times = nc), cohort_start = rep(x$cohort_start, times = nc),
             column = rep(colnames(x$counts), each = nr), column_start = rep(col_start, each = nr),
             units = rep(x$fleet, times = nc), exposure = as.vector(r$denom), claims = as.vector(x$counts),
             claims_per_1000 = as.vector(r$rate), cumulative_per_1000 = as.vector(r$cumulative), stringsAsFactors = FALSE)
}

#' Heat map of a cohort chart
#'
#' Rows are cohorts (oldest at the top), columns the chart's axis; colour and
#' optional labels show claim counts, claims per 1,000 units at risk, or the
#' cumulative per-1,000 along the row. `margins = TRUE` adds the units, claims
#' and claims per 1,000 of every row and the claim total of every column.
#'
#' @param x A `cohort_chart` / `nevada_chart`.
#' @param value `"count"`, `"rate"` or `"cumulative"`.
#' @param margins Draw the row and column totals.
#' @param label Write the value in every cell.
#' @param title,subtitle Plot titles (defaults describe the chart).
#' @param max_labels At most this many axis labels per side (the rest are thinned).
#' @param ... Ignored.
#' @return A ggplot object.
#' @export
plot.cohort_chart <- function(x, value = c("count", "rate", "cumulative"), margins = FALSE, label = FALSE, title = NULL, subtitle = NULL,
                              max_labels = 24, ...) {
  value <- match.arg(value); r <- chart_rates(x)
  m <- switch(value, count = x$counts, rate = r$rate, cumulative = r$cumulative)
  nr <- nrow(m); nc <- ncol(m)
  rows <- rownames(m); cols <- colnames(m)
  d <- data.frame(xi = rep(seq_len(nc), each = nr), yi = rep(nr + 1L - seq_len(nr), times = nc), value = as.vector(m), stringsAsFactors = FALSE)
  d$value[as.vector(r$denom) == 0] <- NA_real_
  d$lab <- ifelse(is.na(d$value), "", if (value == "count") fmt_n(d$value) else formatC(d$value, format = "f", digits = 1))
  ts <- max(1.7, min(3.2, 75 / max(nc, nr, 12)))
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$xi, y = .data$yi)) +
    ggplot2::geom_tile(ggplot2::aes(fill = .data$value), width = 1, height = 1, colour = "white", linewidth = 0.25) +
    ggplot2::scale_fill_gradient(low = "#fff5eb", high = "#b30000", na.value = "grey92",
                                 name = switch(value, count = "claims", rate = "per 1,000", cumulative = "cumulative\nper 1,000"))
  if (label) p <- p + ggplot2::geom_text(ggplot2::aes(label = .data$lab), size = ts * 0.85)
  thin <- function(n, k) seq(1L, n, by = max(1L, as.integer(ceiling(n / k))))
  xb <- thin(nc, max_labels); xl <- cols[xb]; yb <- thin(nr, max(max_labels, 30)); yl <- rows[yb]; y_pos <- nr + 1L - yb
  if (margins) {
    row_claims <- rowSums(x$counts); col_claims <- colSums(x$counts); w <- 2.4
    mx <- nc + 0.5 + w * (1:3 - 0.5) + 0.3
    f_rate <- function(v) ifelse(v >= 100, fmt_n(v), formatC(v, format = "f", digits = 1))
    side <- rbind(data.frame(xi = mx[1], yi = nr + 1L - seq_len(nr), lab = fmt_n(x$fleet)),
                  data.frame(xi = mx[2], yi = nr + 1L - seq_len(nr), lab = fmt_n(row_claims)),
                  data.frame(xi = mx[3], yi = nr + 1L - seq_len(nr), lab = f_rate(1000 * row_claims / pmax(x$fleet, 1))))
    bottom <- data.frame(xi = seq_len(nc), yi = 0, lab = fmt_n(col_claims), angle = if (nc > max_labels) 90 else 0)
    corner <- data.frame(xi = mx, yi = 0, lab = c(fmt_n(sum(x$fleet)), fmt_n(sum(col_claims)), f_rate(1000 * sum(col_claims) / max(sum(x$fleet), 1))))
    tiles <- rbind(data.frame(xi = rep(mx, each = nr), yi = rep(nr + 1L - seq_len(nr), 3), w = w),
                   data.frame(xi = seq_len(nc), yi = 0, w = 1), data.frame(xi = mx, yi = 0, w = w))
    p <- p + ggplot2::geom_tile(data = tiles, ggplot2::aes(width = .data$w), height = 1, fill = "grey95", colour = "white", linewidth = 0.25) +
      ggplot2::geom_text(data = side, ggplot2::aes(label = .data$lab), size = ts, fontface = "bold", colour = "grey20") +
      ggplot2::geom_text(data = bottom, ggplot2::aes(label = .data$lab, angle = .data$angle), size = ts * 0.9, fontface = "bold", colour = "grey20") +
      ggplot2::geom_text(data = corner, ggplot2::aes(label = .data$lab), size = ts, fontface = "bold", colour = "grey20")
    xb <- c(xb, mx); xl <- c(xl, "units", "claims", "per 1k"); y_pos <- c(y_pos, 0); yl <- c(yl, "claims")
  }
  x_lab <- if (x$axis == "calendar") "calendar period of claim" else x$unit_label
  title <- title %||% switch(value, count = "Claims by cohort", rate = "Claims per 1,000 units at risk", cumulative = "Cumulative claims per 1,000")
  subtitle <- subtitle %||% sprintf("%s cohorts by %s; %s vehicles, %s claims%s; as of %s", x$by, x$cohort_col, fmt_n(sum(x$fleet)), fmt_n(sum(x$counts)),
                                    if (x$events == "first") " (first claims only)" else "", format(x$asof))
  p + ggplot2::scale_x_continuous(breaks = xb, labels = xl, expand = ggplot2::expansion(add = 0.6)) +
    ggplot2::scale_y_continuous(breaks = y_pos, labels = yl, expand = ggplot2::expansion(add = 0.6)) +
    ggplot2::labs(x = x_lab, y = paste("cohort:", x$cohort_col), title = title, subtitle = subtitle) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 90, vjust = 0.5, hjust = 1), panel.grid = ggplot2::element_blank())
}

#' @rdname as_lifedata
#' @param returns_leave Nevada charts: claimed units leave the cohort's
#'   survivors (`TRUE`, right for a first-events chart and a close approximation
#'   otherwise).
#' @export
as_lifedata.cohort_chart <- function(x, returns_leave = TRUE, ...) {
  if (x$axis != "calendar") stop("life data can be read from a Nevada (calendar) chart only; fit the intervals table for the other axes", call. = FALSE)
  cs <- x$cohort_start; ce <- x$cohort_end
  entry <- cs + (as.numeric(ce - cs)) %/% 2                       # units enter mid-period
  ps <- x$period_start; pe <- x$period_end; asof <- x$asof
  idx <- which(x$counts > 0, arr.ind = TRUE)
  claims <- NULL
  if (nrow(idx)) {
    i <- idx[, 1]; j <- idx[, 2]
    lower <- pmax(0, as.numeric(ps[j] - entry[i])); upper <- pmax(lower + 1, as.numeric(pmin(pe[j], asof) - entry[i]))
    claims <- data.frame(lower = lower, upper = upper, weight = x$counts[idx], trunc = 0, type = "interval", cohort = rownames(x$counts)[i],
                         stringsAsFactors = FALSE)
  }
  claimed <- rowSums(x$counts) + x$claims_before_window
  surv <- if (returns_leave) pmax(0L, x$fleet - as.integer(claimed)) else x$fleet
  keep <- surv > 0
  survivors <- data.frame(lower = pmax(1, as.numeric(asof - entry))[keep], upper = Inf, weight = surv[keep], trunc = 0, type = "right",
                          cohort = rownames(x$counts)[keep], stringsAsFactors = FALSE)
  ld <- rbind(claims, survivors)
  ld$type[ld$type == "interval" & ld$lower <= 0] <- "left"
  # cohorts deployed before the first column: condition on survival to the window start
  win_start <- min(ps)
  tr <- stats::setNames(pmax(0, as.numeric(win_start - entry)), rownames(x$counts))
  ld$trunc <- ifelse(cs[match(ld$cohort, rownames(x$counts))] < win_start, tr[ld$cohort], 0)
  ld$trunc <- pmin(ld$trunc, ld$lower)
  new_lifedata(ld, unit = "days", asof = asof)
}

#' Write a cohort chart to CSV or Excel
#'
#' @param x A `cohort_chart`.
#' @param file Path ending in `.csv` or `.xlsx` (Excel needs **openxlsx**; the
#'   cells get a colour scale).
#' @param value `"count"`, `"rate"` or `"cumulative"`.
#' @return The file path, invisibly.
#' @export
write_chart <- function(x, file, value = c("count", "rate", "cumulative")) {
  value <- match.arg(value); r <- chart_rates(x)
  m <- switch(value, count = x$counts, rate = round(r$rate, 2), cumulative = round(r$cumulative, 2))
  wide <- data.frame(cohort = rownames(m), units = x$fleet, as.data.frame(m, check.names = FALSE), check.names = FALSE, stringsAsFactors = FALSE)
  if (tolower(tools::file_ext(file)) == "xlsx") {
    if (!requireNamespace("openxlsx", quietly = TRUE)) stop("writing Excel needs the openxlsx package", call. = FALSE)
    wb <- openxlsx::createWorkbook(); openxlsx::addWorksheet(wb, "chart")
    openxlsx::writeData(wb, "chart", wide)
    if (ncol(m) > 0) openxlsx::conditionalFormatting(wb, "chart", cols = 3:(ncol(m) + 2), rows = 2:(nrow(m) + 1), type = "colourScale",
                                                     style = c("#fff5eb", "#b30000"))
    openxlsx::saveWorkbook(wb, file, overwrite = TRUE)
  } else utils::write.csv(wide, file, row.names = FALSE)
  invisible(file)
}

#' Read a Nevada chart from a wide table
#'
#' The aggregate-only path: a CSV (or data frame) with one row per cohort, a
#' column of units and one column per calendar period of claims, as a warranty
#' system or a spreadsheet exports it. Cohort labels and period headers are
#' parsed as `2024-01`, `2024-Q1`, `2024` or `2024-W05`.
#'
#' @param x A file path or a data frame.
#' @param cohort,units Names (or positions) of the cohort-label and units columns.
#' @param asof The as-of date (default: the end of the last period).
#' @param ... Passed to `utils::read.csv()`.
#' @return A `nevada_chart`, ready for [fit_weibull()] and [plot()].
#' @export
#' @examples
#' f <- system.file("extdata", "camera_nevada.csv", package = "fieldRel")
#' nv <- read_nevada(f)
#' nv
#' fit_weibull(nv)
read_nevada <- function(x, cohort = 1, units = "units", asof = NULL, ...) {
  d <- if (is.character(x)) utils::read.csv(x, check.names = FALSE, stringsAsFactors = FALSE, ...) else as.data.frame(x, check.names = FALSE)
  coh_lab <- as.character(d[[cohort]]); u <- as.integer(d[[units]])
  coh_name <- if (is.numeric(cohort)) names(d)[cohort] else cohort
  per_cols <- setdiff(names(d), c(coh_name, units))
  parse_lab <- function(lab) {
    lab <- trimws(lab)
    if (all(grepl("^\\d{4}$", lab))) return(list(start = as.Date(paste0(lab, "-01-01")), by = "year"))
    if (all(grepl("^\\d{4}-?Q[1-4]$", lab, ignore.case = TRUE))) {
      y <- as.integer(substr(lab, 1, 4)); q <- as.integer(sub(".*Q", "", lab, ignore.case = TRUE))
      return(list(start = as.Date(sprintf("%d-%02d-01", y, (q - 1) * 3 + 1)), by = "quarter"))
    }
    if (all(grepl("^\\d{4}-?W\\d{2}$", lab, ignore.case = TRUE))) {
      y <- as.integer(substr(lab, 1, 4)); w <- as.integer(sub(".*W", "", lab, ignore.case = TRUE))
      jan4 <- as.Date(sprintf("%04d-01-04", y)); start <- jan4 - ((as.POSIXlt(jan4)$wday + 6L) %% 7L) + 7L * (w - 1L)
      return(list(start = start, by = "week"))
    }
    list(start = parse_month(lab), by = "month")
  }
  cp <- parse_lab(coh_lab); pp <- parse_lab(per_cols)
  if (any(is.na(cp$start))) stop("could not parse cohort labels: ", paste(coh_lab[is.na(cp$start)], collapse = ", "), call. = FALSE)
  if (any(is.na(pp$start))) stop("could not parse period headers: ", paste(per_cols[is.na(pp$start)], collapse = ", "), call. = FALSE)
  o <- order(cp$start); po <- order(pp$start)
  counts <- as.matrix(d[o, per_cols[po], drop = FALSE]); counts[is.na(counts)] <- 0L; mode(counts) <- "integer"
  cohort_start <- cp$start[o]; period_start <- pp$start[po]
  cohort_end <- period_end(cohort_start, cp$by); period_end_ <- period_end(period_start, pp$by)
  asof <- as_date_safe(asof %||% max(period_end_))
  dimnames(counts) <- list(cohort = period_label(cohort_start, cp$by), period = period_label(period_start, pp$by))
  deployed <- outer(as.numeric(cohort_start), as.numeric(period_end_), `<=`)
  exposure <- deployed * u[o]; dimnames(exposure) <- dimnames(counts)
  structure(list(counts = counts, exposure = exposure, fleet = u[o], cohort_start = cohort_start, cohort_end = cohort_end, by = cp$by, axis = "calendar",
                 events = "all", asof = asof, cohort_col = "in_service", dropped_units = 0L, period_by = pp$by, period_start = period_start,
                 period_end = period_end_, claims_before_window = integer(length(u))), class = c("nevada_chart", "cohort_chart"))
}

#' What kind of signature does a Nevada chart carry?
#'
#' A Nevada chart lights up along three directions: diagonals (age: every
#' cohort reaches the same age a period later than the one above it, the
#' ordinary Weibull picture), columns (calendar: a season, a software release,
#' a campaign that touched every cohort in the same period) and rows (cohort: a
#' bad build lot, a clean point). This reads the chart and says how much of the
#' cell-to-cell variation each direction explains, age first because age is
#' always expected: the share explained by age alone, then what calendar adds
#' on top of age, then what cohort adds on top of age (weighted least squares
#' on claims per 1,000 units, cells weighted by their fleet). One limit is built
#' into the geometry: a steady drift over calendar time cannot be told apart
#' from a steady drift across cohorts (age = period - cohort), so both shares
#' rise together then; stripes, seasons and hot rows are told apart without
#' trouble.
#'
#' @param x A `nevada_chart`.
#' @param min_units Cohorts with fewer units are left out.
#' @return A data frame of class `chart_signature` with `component`, `share`
#'   and `df`, and a `verdict` attribute.
#' @export
#' @examples
#' chart_signature(camera_nevada)                                         # summer stripes: calendar
#' chart_signature(nevada_chart(wearout_intervals))                       # the diagonals: age
#' chart_signature(nevada_chart(badlot_intervals, cohort_col = "build_date"))  # hot rows: cohort
chart_signature <- function(x, min_units = 30) {
  if (!inherits(x, "nevada_chart")) stop("`x` must be a nevada_chart()", call. = FALSE)
  keep <- x$fleet >= min_units
  counts <- x$counts[keep, , drop = FALSE]; fleet <- x$fleet[keep]
  if (nrow(counts) < 3 || ncol(counts) < 3) stop("too few cohorts or periods to read a signature", call. = FALSE)
  cs <- as.numeric(x$cohort_start[keep]); ce <- as.numeric(x$cohort_end[keep]); mid <- cs + (ce - cs) / 2
  pmid <- (as.numeric(x$period_start) + as.numeric(x$period_end)) / 2
  cells <- expand.grid(i = seq_len(nrow(counts)), j = seq_len(ncol(counts)))
  cells$age <- round((pmid[cells$j] - mid[cells$i]) / 30.4375)
  cells <- cells[cells$age >= 0, , drop = FALSE]
  cells$rate <- 1000 * counts[cbind(cells$i, cells$j)] / fleet[cells$i]
  cells$w <- fleet[cells$i]
  cells$age_f <- factor(cells$age); cells$cal <- factor(cells$j); cells$coh <- factor(cells$i)
  if (nlevels(cells$age_f) < 2 || nlevels(cells$cal) < 2 || nlevels(cells$coh) < 2) stop("not enough variation to read a signature", call. = FALSE)
  ss <- function(m) { r <- stats::residuals(m); sum(stats::weights(m) * r^2) }
  tot <- sum(cells$w * (cells$rate - stats::weighted.mean(cells$rate, cells$w))^2)
  m_age <- stats::lm(rate ~ age_f, data = cells, weights = cells$w)
  m_cal <- stats::lm(rate ~ age_f + cal, data = cells, weights = cells$w)
  m_coh <- stats::lm(rate ~ age_f + coh, data = cells, weights = cells$w)
  r2_age <- 1 - ss(m_age) / tot
  add_cal <- (ss(m_age) - ss(m_cal)) / tot; add_coh <- (ss(m_age) - ss(m_coh)) / tot
  out <- data.frame(component = c("age (diagonals)", "calendar on top of age (columns)", "cohort on top of age (rows)", "unexplained (noise and interactions)"),
                    share = c(r2_age, add_cal, add_coh, max(0, 1 - r2_age - add_cal - add_coh)),
                    df = c(nlevels(cells$age_f) - 1, nlevels(cells$cal) - 1, nlevels(cells$coh) - 1, NA_integer_), stringsAsFactors = FALSE)
  verdict <- if (add_cal >= 0.5 * r2_age && add_cal > 0.1) "a calendar signature: columns light up across cohorts (season, release, campaign)"
             else if (add_coh >= 0.5 * r2_age && add_coh > 0.1) "a cohort signature: some rows are hot (a build lot, a clean point); try cohort_col = \"build_date\""
             else if (r2_age > 0.3) "an age signature: the chart follows the diagonals, the ordinary Weibull picture"
             else "no strong signature: the cell rates are mostly noise at this fleet size"
  attr(out, "verdict") <- verdict; attr(out, "cells") <- nrow(cells); attr(out, "cohorts") <- nrow(counts); attr(out, "periods") <- ncol(counts)
  class(out) <- c("chart_signature", "data.frame")
  out
}

#' @export
print.chart_signature <- function(x, ...) {
  cat(sprintf("<chart signature> %d cohorts x %d periods, %d cells with exposure\n", attr(x, "cohorts"), attr(x, "periods"), attr(x, "cells")))
  d <- as.data.frame(x); d$share <- sprintf("%.0f%%", 100 * d$share)
  print(d, row.names = FALSE, ...)
  cat("verdict:", attr(x, "verdict"), "\n")
  invisible(x)
}
