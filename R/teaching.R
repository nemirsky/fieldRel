# Words and pictures for teaching: plain-English readings of the results,
# a glossary, and the picture behind "censored".

#' Explain a result in plain English
#'
#' A paragraph that reads a fitted Weibull, a returns forecast or a Nevada
#' chart the way an experienced engineer would say it in a meeting: what the
#' shape means, how much of the fleet will have failed by when, how firm the
#' numbers are, what the forecast assumes.
#'
#' @param x A `weibull_fit`, `returns_forecast` or `nevada_chart`.
#' @param ... Ignored.
#' @return The text, invisibly; it is printed.
#' @export
#' @examples
#' fit <- fit_weibull(camera_intervals)
#' explain(fit)
#' explain(forecast_returns(fit, at_risk(camera_intervals), horizon = 6, n_sims = 0))
#' explain(camera_nevada)
explain <- function(x, ...) UseMethod("explain")

#' @export
explain.default <- function(x, ...) stop("explain() knows weibull_fit, returns_forecast and nevada_chart objects", call. = FALSE)

say <- function(txt) { cat(strwrap(gsub("\\s+", " ", txt), width = 90), sep = "\n"); invisible(txt) }

#' @export
explain.weibull_fit <- function(x, ...) {
  b <- x$beta; e <- x$eta; unit <- x$unit %||% "days"
  key <- as.character(cut(b, c(-Inf, 0.9, 1.1, 2, 4, Inf), labels = c("infant", "random", "early", "wear", "strong"), right = FALSE))
  mech <- switch(key,
    infant = "failures arrive early and thin out as the weak units are gone: a manufacturing or installation defect on part of the population, not wear",
    random = "the chance of failing is about the same at any age: external events or a mix of mechanisms, not something that builds up",
    early = "the chance of failing rises slowly with age: a mild wear or degradation mechanism",
    wear = "the chance of failing rises clearly with age: wear, fatigue or degradation that accumulates",
    strong = "failures cluster tightly around one age: a well-defined wear-out limit")
  F_at <- function(t) 1 - exp(-(t / e)^b)
  horizon <- if (unit == "days") c(365, 730, 1095) else c(e / 2, e, 2 * e)
  hl <- if (unit == "days") c("1 year", "2 years", "3 years") else sprintf("%s %s", fmt_n(horizon), unit)
  shares <- paste(sprintf("%.1f%% by %s", 100 * F_at(horizon), hl), collapse = ", ")
  support <- if (x$n_fail < 10) "With fewer than ten failures the shape is barely pinned down: treat beta as provisional, prefer the likelihood-ratio bounds (lr_confint()) or bring a prior (fit_weibull_bayes())."
             else if (x$n_fail < 50) "A few dozen failures pin beta down to within roughly a third; the bounds matter more than the point estimate."
             else "There are enough failures that the bounds are tight; the question is whether one Weibull is the right model (weibull_plot(), hazard_plot())."
  bayes <- if (inherits(x, "weibull_bayes")) sprintf(" These are posterior medians under a prior on the shape (%s), so the data and the engineering judgement are both in the numbers.",
                                                      if (is.null(x$prior$beta)) "flat" else sprintf("median %g, sd(log) %g", x$prior$beta[1], x$prior$beta[2])) else ""
  say(sprintf(paste0("The fitted Weibull has shape beta = %.2f (%s) and characteristic life eta = %s %s, the age by which 63.2%% of a population like this ",
                     "one would have failed if nothing else intervened. Beta %s %s. Expected cumulative failures: %s. The B10 life, the age by which one unit in ten ",
                     "has failed, is %s %s.%s %s Based on %s failures and %s units still running%s."),
              b, sub(" \\(.*$", "", beta_class(b)), fmt_n(e), unit, if (b < 0.9) "below one means" else if (b <= 1.1) "near one means" else "above one means", mech,
              shares, fmt_n(x$b10), unit, bayes, support, fmt_n(x$n_fail), fmt_n(x$n_susp), if (!is.null(x$group)) paste0(" in group ", x$group) else ""))
}

#' @export
explain.returns_forecast <- function(x, ...) {
  d <- as.data.frame(x); n <- nrow(d); peak <- d$label[which.max(d$expected)]
  band <- if ("cum_upper" %in% names(d)) sprintf(" The %.0f%% band on the total runs from %s to %s.", 100 * attr(x, "conf_level"), fmt_n(d$cum_lower[n]), fmt_n(d$cum_upper[n])) else ""
  say(sprintf(paste0("Starting from %s units at risk as of %s, the model expects %s claims over the next %d months (%s to %s), peaking in %s with %s. ",
                     "Each surviving unit contributes the probability of failing in a month given that it has lasted to its current age%s%s.%s %s",
                     "This is a conditional forecast: it assumes the fitted hazard keeps holding and nothing changes in the field."),
              fmt_n(attr(x, "n_at_risk")), format(attr(x, "asof")), fmt_n(sum(d$expected)), n, d$label[1], d$label[n], peak, fmt_n(max(d$expected)),
              if (!is.null(attr(x, "seasonality"))) ", scaled by the calendar multiplier of that month" else "",
              if (isTRUE(attr(x, "renewals"))) ", and replaced parts can fail again" else "", band,
              if (!is.null(attr(x, "future_production"))) sprintf("%s units still to be delivered are included at their planned dates. ", fmt_n(sum(attr(x, "future_production")$units))) else ""))
}

#' @export
explain.nevada_chart <- function(x, ...) {
  tot <- rowSums(x$counts); rate <- 1000 * tot / pmax(x$fleet, 1)
  worst <- rownames(x$counts)[which.max(rate)]; col_tot <- colSums(x$counts); hot <- colnames(x$counts)[which.max(col_tot)]
  sig <- tryCatch(attr(chart_signature(x), "verdict"), error = function(e) NULL)
  say(sprintf(paste0("A Nevada chart: each row is a cohort of vehicles that entered service in the same %s (%d rows, %s vehicles), each column a calendar %s. ",
                     "A cell counts the claims that cohort produced in that period, so a row reads as a life story and a column as what happened to everyone at once. ",
                     "Diagonal streaks follow age (every cohort hits the same age a period later than the one above it); a vertical stripe is a calendar effect ",
                     "that touched every cohort in the same period, such as a season, a software release or a campaign; a hot row is a cohort problem. ",
                     "The heaviest row per vehicle is %s (%.1f claims per 1,000 so far); the busiest column is %s with %d claims.%s"),
              x$by, nrow(x$counts), fmt_n(sum(x$fleet)), x$period_by, worst, max(rate), hot, max(col_tot),
              if (!is.null(sig)) paste0(" chart_signature() reads it as ", sig, ".") else ""))
}

#' A field-reliability glossary
#'
#' Short definitions of the terms the package uses. Call it with no argument
#' for the whole list, or with a term (or part of one) to look something up.
#'
#' @param term Optional term to look up (case-insensitive, partial match).
#' @return A data frame with `term` and `definition`, invisibly; it is printed.
#' @export
#' @examples
#' glossary("censor")
#' glossary("B10")
glossary <- function(term = NULL) {
  g <- glossary_terms()
  if (!is.null(term)) {
    hit <- grepl(term, g$term, ignore.case = TRUE) | grepl(term, g$definition, ignore.case = TRUE)
    if (!any(hit)) hit <- agrepl(term, g$term, ignore.case = TRUE, max.distance = 0.3)
    g <- g[hit, , drop = FALSE]
    if (!nrow(g)) { cat("no glossary entry matches", shQuote(term), "\n"); return(invisible(g)) }
  }
  for (i in seq_len(nrow(g))) cat(strwrap(sprintf("%s: %s", g$term[i], g$definition[i]), width = 90, exdent = 4), sep = "\n")
  invisible(g)
}

glossary_terms <- function() {
  data.frame(term = c(
    "Interval (part interval)", "Censored / suspension", "Failed", "Runtime", "As-of date", "Event number", "Cascade", "Roster", "Claim",
    "Warranty window", "Fleet exit", "Weibull distribution", "Beta (shape)", "Eta (scale, characteristic life)", "B10 life", "MTTF", "Hazard rate",
    "Bathtub curve", "Weibull probability plot", "Kaplan-Meier", "Median ranks", "Rank regression", "Maximum likelihood", "Confidence bounds",
    "Likelihood-ratio bounds", "Prior / Bayesian fit", "Nevada chart", "Cohort chart (age axis)", "Cohort", "Exposure", "Claims per 1,000",
    "Chart signature", "Seasonality", "Clean point", "Bad lot", "Renewal", "Forecast (conditional)", "At risk", "Two-dimensional warranty",
    "Backtest", "Warranty reserve", "MCF", "Usage clock"),
  definition = c(
    "One row of the analysis table: one part on one vehicle, from the day it was installed to the day it failed or the as-of date.",
    "A part that was still running when observation ended; its row carries the age it reached without failing, which is evidence, not missing data.",
    "The interval ended in a claim; failed = 1 and censor = 0 (the two flags are always opposite).",
    "Days (or usage) between the start and the end of an interval: the part's age at failure or at the as-of date.",
    "The date the data were pulled; every part still running is censored there and nothing after it is used.",
    "1 for the original part, 2 for the first replacement, and so on, per vehicle.",
    "The rule that turns claims into intervals: a replacement's clock starts when the previous claim was completed, not when it was opened.",
    "The list of every vehicle in service with its in-service date; without it the vehicles with no claims would be invisible.",
    "A warranty record: a vehicle, a date the problem was reported (created), a date the repair finished (completed), a part.",
    "The age after which failures are no longer reported because the warranty has run out; survivors are censored at expiry.",
    "A vehicle that stops being observed before the as-of date (sold, scrapped); it is censored at its exit date.",
    "A two-parameter life distribution, F(t) = 1 - exp(-(t / eta)^beta), that covers early-life, random and wear-out failures with one shape dial.",
    "The shape parameter: below 1 the hazard falls with age (early life), 1 is constant (random), above 1 it rises (wear-out). The slope on Weibull paper.",
    "The scale parameter: the age by which 63.2% of the population has failed. Changing eta moves the line on Weibull paper without tilting it.",
    "The age by which 10% of units have failed (B1, B5, B50 likewise): the life figure that targets are usually written in.",
    "Mean time to failure, eta * Gamma(1 + 1 / beta).",
    "The chance of failing in the next instant given survival so far; for a Weibull it is (beta / eta) (t / eta)^(beta - 1).",
    "The hazard of a real population over its life: falling (defects), flat (random), rising (wear) - three Weibull regimes in a row.",
    "Axes that make a Weibull a straight line (log age against log(-log(1 - F))); the points are Kaplan-Meier or median-rank estimates.",
    "The nonparametric estimate of the share failed by each age, built from the units at risk at each failure time; it uses the censored rows correctly.",
    "Plotting positions for a hand-drawn probability plot: the rank of each failure (adjusted for suspensions) turned into an estimated F.",
    "The least-squares line through the median-rank points on Weibull paper: the fit before computers.",
    "Choosing beta and eta so the observed failures and survivals are as probable as possible; works with any censoring.",
    "The range that would contain the true value in a stated share of repeated samples; Fisher bounds come from the curvature of the likelihood.",
    "Bounds that profile the likelihood instead of assuming normality: wider and asymmetric with few failures, which is when they matter.",
    "Engineering knowledge of the shape expressed as a distribution on beta, combined with the data into a posterior: the few-failures fit.",
    "A table with one row per deployment cohort and one column per calendar period, counting claims; diagonals are age, columns are calendar effects, rows are cohorts.",
    "The same counts laid out by age instead of calendar time, divided by the vehicles that reached each age, so every cohort's life curve starts at zero.",
    "Vehicles grouped by when they entered service (or were built); the unit of a Nevada chart row.",
    "What the claims are divided by: vehicles in service, vehicles that reached an age, or unit-years of observation.",
    "Claims per thousand vehicles: by an age (first claims from Kaplan-Meier, all claims from the MCF) or in a period (per vehicles in service).",
    "What a Nevada chart is showing: how much of the cell-to-cell variation runs along the diagonals (age), the columns (calendar) or the rows (cohort).",
    "A calendar effect on the hazard: a multiplier per calendar month estimated from observed over expected claims.",
    "A build or install date from which units carry a fix; the population after it is analysed and forecast separately.",
    "A set of build months whose parts are worse than the rest; a hot stripe of rows on a build-month Nevada chart.",
    "A replacement part that can fail again; the forecast counts its failures as well.",
    "Expected future claims from the units at risk, each weighted by its probability of failing in the coming months given its age today.",
    "The still-running parts on the as-of date, grouped by age (and population and usage rate): the starting point of the forecast.",
    "A warranty that ends at whichever comes first, a number of days or a usage limit; each unit's own usage rate sets its cap.",
    "Rewind the data to an earlier date, forecast from there, and compare with what then happened.",
    "The expected claims between now and the end of each vehicle's warranty, summed and priced.",
    "Mean cumulative function: claims per vehicle by age, repeat claims included - the repairable-system counterpart of F(t).",
    "Measuring life in miles, cycles or hours instead of days, from odometer readings or telemetry."),
  stringsAsFactors = FALSE)
}

#' One row per part, most of them still running
#'
#' Timelines for a handful of vehicles from an intervals table: one bar per
#' part interval (the original part, then each replacement), a cross where a
#' part failed, an open circle where it was still running at the as-of date.
#' The picture behind the word "censored": the rows that end today with the
#' part still working are evidence of survival, not missing data. By default
#' it picks the vehicles with the most claims plus a few with none.
#'
#' @param x An `fr_intervals` table.
#' @param vins Vehicles to draw (default: `n` chosen as above).
#' @param n How many vehicles when `vins` is `NULL`.
#' @param clock `"calendar"` (dates on the x axis) or `"age"` (days since in service).
#' @param asof As-of date.
#' @return A ggplot object.
#' @export
#' @examples
#' censoring_plot(camera_intervals)
#' censoring_plot(camera_intervals, clock = "age", n = 8)
censoring_plot <- function(x, vins = NULL, n = 6, clock = c("calendar", "age"), asof = attr(x, "asof")) {
  clock <- match.arg(clock)
  check_cols(x, c("vin", "event_number", "in_service", "interval_start", "interval_end", "failed"), "intervals")
  d <- as.data.frame(x)
  asof <- as_date_safe(asof %||% max(as_date_safe(d$interval_end), na.rm = TRUE))
  if (is.null(vins)) {
    cnt <- sort(table(d$vin[d$failed %in% 1]), decreasing = TRUE)
    busy <- names(cnt)[seq_len(min(length(cnt), ceiling(n / 2)))]
    vins <- c(busy, utils::head(setdiff(unique(d$vin), names(cnt)), n - length(busy)))
  }
  d <- d[d$vin %in% vins, , drop = FALSE]
  if (!nrow(d)) stop("none of `vins` is in the table", call. = FALSE)
  d$start <- as_date_safe(d$interval_start); d$end <- as_date_safe(d$interval_end); d$ins <- as_date_safe(d$in_service)
  if (clock == "age") { d$x0 <- as.numeric(d$start - d$ins); d$x1 <- as.numeric(d$end - d$ins) } else { d$x0 <- d$start; d$x1 <- d$end }
  d$vin <- factor(d$vin, levels = rev(vins)); d$part <- paste("part", d$event_number); d$status <- ifelse(d$failed %in% 1, "failed", "still running")
  p <- ggplot2::ggplot(d) +
    ggplot2::geom_segment(ggplot2::aes(x = .data$x0, xend = .data$x1, y = .data$vin, yend = .data$vin, colour = .data$part), linewidth = 4, lineend = "butt") +
    ggplot2::geom_point(ggplot2::aes(x = .data$x1, y = .data$vin, shape = .data$status), size = 3, stroke = 1.1) +
    ggplot2::scale_shape_manual(values = c(failed = 4, `still running` = 1), name = NULL) +
    ggplot2::labs(x = if (clock == "age") "days since the vehicle entered service" else NULL, y = NULL, colour = NULL, title = "One row per part, most of them still running",
                  subtitle = "each bar is one interval of the table; x = the part failed (a claim), o = still running at the as-of date (censored)") +
    ggplot2::theme_minimal(base_size = 11) + ggplot2::theme(legend.position = "bottom")
  if (clock == "calendar") p <- p + ggplot2::geom_vline(xintercept = asof, linetype = 2, colour = "grey40") + ggplot2::labs(caption = paste("dashed: as-of date", format(asof)))
  p
}
