# The mean cumulative function: repeat claims per vehicle by age.

# one observation window per vehicle on the vehicle clock, with the ages of all its claims
vehicle_events <- function(x, by = NULL) {
  check_cols(x, c("vin", "event_number", "in_service", "interval_end", "failed", by), "intervals")
  d <- as.data.frame(x); d <- d[order(d$vin, d$event_number), , drop = FALSE]
  first <- !duplicated(d$vin); units <- d$vin[first]
  ins <- as.numeric(as_date_safe(d$in_service)); age_end <- as.numeric(as_date_safe(d$interval_end)) - ins
  obs <- as.numeric(tapply(age_end, factor(d$vin, levels = units), max, na.rm = TRUE))
  grp <- group_key(d[first, , drop = FALSE], by); grp[is.na(grp)] <- "(missing)"
  ev <- d$failed %in% 1
  list(units = units, obs = obs, group = grp, ev_unit = match(d$vin[ev], units), ev_age = age_end[ev])
}

#' Mean cumulative function: claims per vehicle by age, repeat claims included
#'
#' The repairable-system counterpart of `F(t)`: the expected number of claims
#' a vehicle has produced by each age, counting every claim, with vehicles
#' leaving the risk set when their observation ends (Nelson's estimator and
#' variance). Where the MCF bends upward the fleet is getting worse with age;
#' a straight line through the origin is a constant claim rate. Split by a
#' factor to compare suppliers or sites with their repeats counted.
#'
#' @param x An `fr_intervals` table.
#' @param by Optional grouping column(s).
#' @param conf_level Confidence level for the bounds.
#' @param unit `"months"` or `"days"` for the age axis.
#' @return A data frame of class `mcf_estimate`: `group`, `time`, `n_risk`,
#'   `events`, `mcf`, `se`, `lower`, `upper`; `print`, `plot`, [mcf_at()], [mcf_compare()].
#' @export
#' @examples
#' m <- mcf(camera_intervals, by = "supplier")
#' m
#' plot(m)
#' mcf_at(m, c(12, 24))
#' mcf_compare(m, groups = c("S1", "S2"), at = c(12, 24))
mcf <- function(x, by = NULL, conf_level = 0.90, unit = c("months", "days")) {
  unit <- match.arg(unit); scale <- if (unit == "months") 30.4375 else 1
  ve <- vehicle_events(x, by); z <- z_two_sided(conf_level)
  rows <- list()
  for (g in sort(unique(ve$group))) {
    sel <- which(ve$group == g)
    obs <- ve$obs[sel] / scale
    ev_sel <- ve$ev_unit %in% sel
    ages <- ve$ev_age[ev_sel] / scale; units <- ve$ev_unit[ev_sel]
    ua <- sort(unique(ages))
    if (!length(ua)) next
    n_risk <- length(obs) - findInterval(ua, sort(obs), left.open = TRUE)              # vehicles observed to at least this age
    d_j <- as.numeric(table(factor(ages, levels = ua)))
    cnt <- table(factor(ages, levels = ua), units)
    var_inc <- ifelse(n_risk > 0, (rowSums(cnt^2) - d_j^2 / n_risk) / n_risk^2, 0)     # Nelson's variance
    m <- cumsum(ifelse(n_risk > 0, d_j / n_risk, 0)); se <- sqrt(cumsum(pmax(var_inc, 0)))
    mc <- pmax(m, 1e-12)
    rows[[length(rows) + 1]] <- data.frame(group = g, time = ua, n_risk = n_risk, events = d_j, mcf = m, se = se,
                                           lower = mc * exp(-z * se / mc), upper = mc * exp(z * se / mc), stringsAsFactors = FALSE)
  }
  out <- do.call(rbind, rows); rownames(out) <- NULL
  attr(out, "by") <- by; attr(out, "unit") <- unit; attr(out, "conf_level") <- conf_level
  class(out) <- c("mcf_estimate", "data.frame")
  out
}

#' @export
print.mcf_estimate <- function(x, ...) {
  cat(sprintf("<MCF> claims per vehicle by age in %s%s; %.0f%% bounds\n", attr(x, "unit"),
              if (!is.null(attr(x, "by"))) paste0(", by ", paste(attr(x, "by"), collapse = " x ")) else "", 100 * attr(x, "conf_level")))
  at <- c(6, 12, 24, 36); if (attr(x, "unit") == "days") at <- at * 30.4375
  print(mcf_at(x, at), row.names = FALSE, ...)
  invisible(x)
}

#' Read the MCF at given ages
#'
#' @param m An `mcf_estimate`.
#' @param at Ages (in the MCF's unit).
#' @return A data frame: `group`, `at`, `mcf`, `lower`, `upper`, `n_risk`.
#' @export
mcf_at <- function(m, at) {
  do.call(rbind, lapply(unique(m$group), function(g) {
    s <- m[m$group == g, , drop = FALSE]; idx <- findInterval(at, s$time)
    pick <- function(v) ifelse(idx == 0, NA_real_, v[pmax(idx, 1)])
    data.frame(group = g, at = at, mcf = ifelse(idx == 0, 0, s$mcf[pmax(idx, 1)]), lower = pick(s$lower), upper = pick(s$upper), n_risk = pick(s$n_risk),
               stringsAsFactors = FALSE)
  }))
}

#' Compare two groups' MCFs
#'
#' The difference of two MCFs at given ages with a normal-approximation bound
#' and the ratio.
#'
#' @param m An `mcf_estimate` with groups.
#' @param groups Two group names (default: the first two).
#' @param at Ages.
#' @return A data frame: `at`, `mcf_1`, `mcf_2`, `difference`, `lower`, `upper`, `ratio`, `z`, `p`.
#' @export
mcf_compare <- function(m, groups = NULL, at) {
  lv <- unique(m$group); groups <- groups %||% lv[1:2]
  if (length(groups) != 2 || !all(groups %in% lv)) stop("`groups` must name two groups present in the MCF", call. = FALSE)
  pick <- function(g) { s <- m[m$group == g, , drop = FALSE]; idx <- findInterval(at, s$time)
    list(mcf = ifelse(idx == 0, 0, s$mcf[pmax(idx, 1)]), se = ifelse(idx == 0, 0, s$se[pmax(idx, 1)])) }
  a <- pick(groups[1]); b <- pick(groups[2]); z <- z_two_sided(attr(m, "conf_level") %||% 0.9)
  diff <- a$mcf - b$mcf; se <- sqrt(a$se^2 + b$se^2); zz <- ifelse(se > 0, diff / se, NA_real_)
  out <- data.frame(at = at, mcf_1 = a$mcf, mcf_2 = b$mcf, difference = diff, lower = diff - z * se, upper = diff + z * se,
                    ratio = ifelse(b$mcf > 0, a$mcf / b$mcf, NA_real_), z = zz, p = 2 * stats::pnorm(-abs(zz)), stringsAsFactors = FALSE)
  names(out)[2:3] <- paste0("mcf_", groups)
  out
}

#' @export
plot.mcf_estimate <- function(x, ...) {
  d <- as.data.frame(x); multi <- length(unique(d$group)) > 1
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$time, y = .data$mcf, group = .data$group))
  p <- p + if (multi) ggplot2::geom_ribbon(ggplot2::aes(ymin = .data$lower, ymax = .data$upper, fill = .data$group), alpha = 0.15) else
    ggplot2::geom_ribbon(ggplot2::aes(ymin = .data$lower, ymax = .data$upper), alpha = 0.15, fill = "steelblue")
  p <- p + if (multi) ggplot2::geom_step(ggplot2::aes(colour = .data$group), linewidth = 0.8) else ggplot2::geom_step(colour = "steelblue4", linewidth = 0.8)
  p + ggplot2::labs(x = paste0("age (", attr(x, "unit"), ")"), y = "claims per vehicle (cumulative)", title = "Mean cumulative function",
                    subtitle = sprintf("repeat claims included; %.0f%% bounds", 100 * attr(x, "conf_level")),
                    colour = if (multi) paste(attr(x, "by"), collapse = " x ") else NULL, fill = if (multi) paste(attr(x, "by"), collapse = " x ") else NULL) +
    ggplot2::theme_minimal(base_size = 11)
}
