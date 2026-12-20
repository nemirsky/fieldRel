# Claims per thousand vehicles at given ages, by any grouping: the table a
# quality meeting reads.

#' Claims per 1,000 vehicles at given ages, by group
#'
#' For each group and each age in months: the vehicles, how many were observed
#' to that age, the first-claim share at that age from the Kaplan-Meier curve
#' (per 1,000, with bounds) and the all-claims rate from the mean cumulative
#' function (repeat claims included, per 1,000). Ages are on the vehicle clock
#' (from the in-service date).
#'
#' @param x An `fr_intervals` table.
#' @param at Ages in months.
#' @param by Grouping column(s), or `NULL` for the whole fleet.
#' @param conf_level Confidence level for the first-claim bounds.
#' @param asof As-of date (default: the table's).
#' @return A data frame of class `rate_table`: the `by` columns, `at`, `units`,
#'   `exposed`, `claims_first`, `claims_all`, `first_per_1000`, `lower`,
#'   `upper`, `all_per_1000`; with a `plot()` method.
#' @export
#' @examples
#' rate_table(camera_intervals, at = c(12, 24), by = "supplier")
#' plot(rate_table(camera_intervals, at = 24, by = "climate"))
rate_table <- function(x, at = c(12, 24), by = NULL, conf_level = 0.90, asof = attr(x, "asof")) {
  check_cols(x, c("vin", "event_number", "in_service", "interval_end", "runtime_days", "failed"), "intervals")
  d <- as.data.frame(x); d <- d[order(d$vin, d$event_number), , drop = FALSE]
  first <- !duplicated(d$vin)
  grp <- group_key(d[first, , drop = FALSE], by); grp[is.na(grp)] <- "(missing)"
  units <- d$vin[first]
  ins <- as.numeric(as_date_safe(d$in_service)); age_end <- as.numeric(as_date_safe(d$interval_end)) - ins
  obs <- as.numeric(tapply(age_end, factor(d$vin, levels = units), max, na.rm = TRUE))
  f1 <- d$event_number == 1L & d$failed %in% 1
  first_age <- rep(NA_real_, length(units)); first_age[match(d$vin[f1], units)] <- as.numeric(d$runtime_days[f1])
  all_age <- age_end[d$failed %in% 1]; all_unit <- match(d$vin[d$failed %in% 1], units)
  z <- z_two_sided(conf_level)
  rows <- list()
  for (g in sort(unique(grp))) {
    sel <- which(grp == g); n <- length(sel)
    o <- obs[sel]; fa <- first_age[sel]
    # Kaplan-Meier on first failures: time = first-failure age, else observed age (censored)
    t <- ifelse(is.na(fa), o, fa); ev <- !is.na(fa)
    km <- kaplan_meier(data.frame(t = t, ev = as.integer(ev)), time = "t", event = "ev", conf_level = conf_level)
    # MCF of all claims on the vehicle clock
    ea <- all_age[all_unit %in% sel]; ua <- sort(unique(ea)); os <- sort(o)
    n_risk <- n - findInterval(ua, os, left.open = TRUE)
    dcount <- as.numeric(table(factor(ea, levels = ua)))
    mcf_steps <- cumsum(ifelse(n_risk > 0, dcount / n_risk, 0))
    for (a in at) {
      ad <- a * 30.4375
      k <- km_at(km, ad); idx <- findInterval(ad, ua)
      rows[[length(rows) + 1]] <- data.frame(group = g, at = a, units = n, exposed = sum(o >= ad), claims_first = sum(fa <= ad, na.rm = TRUE),
                                             claims_all = sum(ea <= ad), first_per_1000 = 1000 * k$F, lower = 1000 * k$lower, upper = 1000 * k$upper,
                                             all_per_1000 = 1000 * (if (idx == 0) 0 else mcf_steps[idx]), stringsAsFactors = FALSE)
    }
  }
  out <- do.call(rbind, rows); rownames(out) <- NULL
  out <- add_group_columns(out, by)
  attr(out, "by") <- by; attr(out, "conf_level") <- conf_level; attr(out, "asof") <- asof
  class(out) <- c("rate_table", "data.frame")
  out
}

#' @export
print.rate_table <- function(x, digits = 1, ...) {
  cat(sprintf("<rate table> claims per 1,000 vehicles at %s months%s, as of %s; %.0f%% bounds on the first-claim rate\n",
              paste(unique(x$at), collapse = ", "), if (!is.null(attr(x, "by"))) paste0(" by ", paste(attr(x, "by"), collapse = " x ")) else "",
              format(attr(x, "asof")), 100 * attr(x, "conf_level")))
  d <- as.data.frame(x); d$group <- NULL
  for (cn in c("first_per_1000", "lower", "upper", "all_per_1000")) d[[cn]] <- round(d[[cn]], digits)
  print(d, row.names = FALSE, ...)
  invisible(x)
}

#' @export
plot.rate_table <- function(x, ...) {
  d <- as.data.frame(x)
  d$label <- factor(d$group, levels = rev(unique(d$group[order(d$first_per_1000)])))
  d$age <- factor(paste(d$at, "months"), levels = paste(sort(unique(d$at)), "months"))
  ggplot2::ggplot(d, ggplot2::aes(x = .data$first_per_1000, y = .data$label)) +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = .data$lower, xmax = .data$upper), width = 0, colour = "grey60") +
    ggplot2::geom_point(ggplot2::aes(size = .data$exposed), colour = "steelblue4") +
    ggplot2::geom_point(ggplot2::aes(x = .data$all_per_1000), shape = 4, colour = "firebrick") +
    ggplot2::facet_wrap(ggplot2::vars(.data$age), scales = "free_x") +
    ggplot2::scale_size_area(max_size = 5, name = "vehicles reaching the age") +
    ggplot2::labs(x = "claims per 1,000 vehicles (dot: first claims with bounds; x: all claims)", y = NULL,
                  title = "Claims per 1,000 vehicles by age", subtitle = if (!is.null(attr(x, "by"))) paste("by", paste(attr(x, "by"), collapse = " x ")) else NULL) +
    ggplot2::theme_minimal(base_size = 11)
}
