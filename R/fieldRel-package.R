#' fieldRel: field reliability from warranty returns
#'
#' The warranty-returns workflow end to end, kept small enough to learn in an
#' afternoon:
#' \enumerate{
#'   \item [build_intervals()] -- raw claims plus a roster to one row per part
#'     interval, with the cascade for interim replacements and a QA block
#'     ([read_claims_file()], [guess_columns()], [check_claims()] get a file into shape;
#'     [add_usage()] puts a usage clock on it).
#'   \item [nevada_chart()] / [cohort_chart()] -- cohorts by calendar period, age
#'     or usage, with exposure and margins; [chart_signature()] says whether the
#'     chart shows age, calendar or cohort; [as_lifedata()] feeds a chart to a fit.
#'   \item [fit_weibull()] -- maximum likelihood for exact, right- and
#'     interval-censored data, by any factor, with [b_life()], [lr_confint()],
#'     [compare_fits()], [weibull_plot()]; [fit_weibull_bayes()] for few failures;
#'     [kaplan_meier()], [median_ranks()], [rank_regression()], [hazard_plot()]
#'     alongside; [rate_table()] for claims per 1,000 at given ages.
#'   \item [forecast_returns()] -- the conditional forecast of the surviving
#'     fleet with seasonality, deliveries, renewals, clean-point multipliers and a
#'     two-dimensional warranty; [forecast_by()] per population;
#'     [backtest_forecast()] to check it; [warranty_reserve()].
#'   \item [mcf()] -- the mean cumulative function for repeat claims.
#' }
#' [field_report()] writes the one-call HTML report, [field_app()] opens the
#' explorer, [simulate_fleet()] makes data with known answers, and [explain()]
#' and [glossary()] put the results into words. Example data (synthetic):
#' [camera_claims] and [camera_fleet] (the raw pair), [camera_intervals] and
#' [camera_nevada], [infant_intervals], [cleanpoint_intervals],
#' [badlot_intervals], [wearout_intervals], [usage_intervals], [bench_test],
#' with the generating parameters in [scenario_truth]; plus one de-identified
#' real-derived fleet, [heater_intervals] with its raw pair [heater_claims] and
#' [heater_fleet].
#'
#' @keywords internal
#' @importFrom rlang .data
#' @importFrom stats quantile predict confint coef vcov logLik
"_PACKAGE"
