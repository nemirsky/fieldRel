# Life data: the common input of the fitting functions. One row per
# observation (or per group of identical observations, with a weight):
# exact failure times, right-censored suspensions, interval-censored failures
# and left truncation.

#' Life data from intervals, a chart or a plain data frame
#'
#' Every fitting function works on life data: rows with `lower`, `upper`,
#' `weight`, `trunc` and `type` (`"exact"`, `"right"`, `"interval"`, `"left"`).
#' An intervals table gives exact failure times and right-censored survivors on
#' the part clock (`time = "runtime_days"`, or a usage column from
#' [add_usage()]). A Nevada chart gives interval-censored failures (the part
#' entered service somewhere in its cohort period and failed somewhere in the
#' claim period), right-censored survivors at their current age, and left
#' truncation for cohorts deployed before the chart's first column.
#'
#' @param x An `fr_intervals` table / data frame, or a `nevada_chart`.
#' @param ... Passed to methods.
#' @return A data frame of class `fr_lifedata` with attribute `unit`.
#' @export
#' @examples
#' ld <- as_lifedata(camera_intervals)
#' ld
#' as_lifedata(camera_nevada)
as_lifedata <- function(x, ...) UseMethod("as_lifedata")

#' @rdname as_lifedata
#' @param time,event,event_value Column names for the time and the failure
#'   flag, and the value that means "failed".
#' @param unit Label of the time unit.
#' @export
as_lifedata.data.frame <- function(x, time = "runtime_days", event = "failed", event_value = 1, unit = if (time == "runtime_days") "days" else time, ...) {
  check_cols(x, c(time, event), "data")
  t <- as.numeric(x[[time]]); f <- x[[event]] %in% event_value
  ok <- !is.na(t) & t > 0
  n_bad <- sum(!ok)
  ld <- data.frame(lower = t[ok], upper = ifelse(f[ok], t[ok], Inf), weight = 1, trunc = 0,
                   type = ifelse(f[ok], "exact", "right"), stringsAsFactors = FALSE)
  new_lifedata(ld, unit = unit, asof = attr(x, "asof"), dropped = n_bad)
}

#' @rdname as_lifedata
#' @export
as_lifedata.fr_lifedata <- function(x, ...) x

new_lifedata <- function(ld, unit = "days", asof = NULL, dropped = 0L) {
  rownames(ld) <- NULL
  attr(ld, "unit") <- unit; attr(ld, "asof") <- asof; attr(ld, "dropped") <- dropped
  class(ld) <- c("fr_lifedata", "data.frame")
  ld
}

#' @export
print.fr_lifedata <- function(x, ...) {
  w <- x$weight
  cat(sprintf("<life data> %s rows: %s failures (%s exact, %s interval, %s left-censored), %s suspensions; unit %s%s\n",
              fmt_n(nrow(x)), fmt_n(sum(w[x$type != "right"])), fmt_n(sum(w[x$type == "exact"])), fmt_n(sum(w[x$type == "interval"])),
              fmt_n(sum(w[x$type == "left"])), fmt_n(sum(w[x$type == "right"])), attr(x, "unit") %||% "?",
              if (any(x$trunc > 0)) sprintf("; %s rows left-truncated", fmt_n(sum(x$trunc > 0))) else ""))
  print(utils::head(as.data.frame(x), 6), ...)
  if (nrow(x) > 6) cat("# ...", fmt_n(nrow(x) - 6), "more rows\n")
  invisible(x)
}

type_to_code <- function(type) {
  code <- match(type, c("exact", "right", "interval", "left"))
  if (any(is.na(code))) stop("unknown observation type(s): ", paste(unique(type[is.na(code)]), collapse = ", "), call. = FALSE)
  code
}
