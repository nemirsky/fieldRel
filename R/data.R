# Documentation of the packaged datasets. All synthetic; built by
# data-raw/make_datasets.R with simulate_fleet().

#' Raw claims and roster of the camera example
#'
#' The pair every analysis starts from, as a warranty system would hand it
#' over: `camera_claims` has one row per ticket for a rear camera module on a
#' fictional fleet of compact SUVs (about 9,500 cars delivered January 2023 to
#' June 2025, observed to 2026-06-30), with the usual mess left in (duplicate
#' tickets, missing completed dates, cancelled tickets); `camera_fleet` is the
#' roster with every car's in-service date, build date, delivery site, home
#' state, climate zone, part supplier and factory software version.
#' [build_intervals()] turns the pair into [camera_intervals]. Nothing in it is real.
#'
#' @format `camera_claims`: a data frame with `vin`, `in_service`, `claim_id`,
#'   `created`, `completed`, `wo_completed`, `status`, `pay_type`,
#'   `part_number`, `labor_code`, `city`, `state`. `camera_fleet`: a data frame
#'   with `vin`, `in_service`, `build_date`, `site`, `home_state`, `climate`,
#'   `supplier`, `software`.
#' @source Simulated with [simulate_fleet()]; parameters in [scenario_truth]`$camera`.
#' @name camera_raw
#' @examples
#' iv <- build_intervals(camera_claims, camera_fleet, asof = "2026-06-30")
NULL

#' @rdname camera_raw
"camera_claims"

#' @rdname camera_raw
"camera_fleet"

#' Rear-camera intervals on a fictional car fleet
#'
#' The package's running example, built from [camera_claims] and [camera_fleet]
#' with [build_intervals()]. Simulated with Weibull wear life `beta = 1.4`,
#' `eta = 4000` days, a characteristic life that shrinks in humid climates
#' (Miami 0.35x, Phoenix 2.4x), a hazard that peaks in July-September, repeat
#' failures after replacement, and two factor columns with planted effects:
#' `supplier` (S1 / S2 / S3 at 45 / 30 / 25 %; S2 parts live 20 % shorter, S3
#' 5 % longer) and `software`, the factory software version by build date (1.0;
#' 1.1 from 2024-03-01 with 25 % shorter life; 2.0 from 2025-01-15 back to normal).
#'
#' @format An `fr_intervals` data frame with one row per camera interval:
#' \describe{
#'   \item{vin}{Vehicle id (`V000001` ...).}
#'   \item{event_number}{1 for the original camera, 2 for the first replacement, ...}
#'   \item{in_service}{Vehicle in-service date (the cohort date).}
#'   \item{interval_start, interval_end}{Run-time window of this camera.}
#'   \item{runtime_days}{`interval_end - interval_start`.}
#'   \item{failed, censor}{1 if the interval ended in a claim; `censor = 1 - failed`.}
#'   \item{claim_id, claim_created, claim_completed, days_down}{The failing claim.}
#'   \item{start_source}{Which rule set `interval_start` (`in-service`, `completed`, ...).}
#'   \item{city, state}{From the claim (`keep` columns).}
#'   \item{build_date, site, home_state, climate, supplier, software}{From the roster.}
#' }
#' Attribute `asof` is `2026-06-30`.
#' @source Simulated with [simulate_fleet()]; parameters in [scenario_truth]`$camera`.
#' @seealso [camera_nevada], [infant_intervals], [cleanpoint_intervals], [badlot_intervals], [wearout_intervals], [usage_intervals]
"camera_intervals"

#' Nevada chart of the camera example
#'
#' `nevada_chart(camera_intervals)`: monthly in-service cohorts by calendar
#' month of claim, with the cars per cohort. Kept so the aggregate-only path
#' ([fit_weibull()] on a chart, [chart_signature()]) can be shown without the
#' vehicle table. The same chart is shipped as a wide CSV in
#' `inst/extdata/camera_nevada.csv` for [read_nevada()].
#'
#' @format A `nevada_chart` (see [cohort_chart()]).
"camera_nevada"

#' Early-life failures
#'
#' One site, Weibull wear life (`beta = 1.6`, `eta = 3000`) plus a defect mode
#' (`beta = 0.5`, `eta = 120`) on 7 % of parts: the left side of the bathtub.
#' The hazard plot shows points falling away above the Weibull line at young ages.
#'
#' @format An `fr_intervals` data frame; columns as in [camera_intervals] minus
#'   the factor columns.
#' @source Simulated with [simulate_fleet()]; parameters in [scenario_truth]`$infant`.
"infant_intervals"

#' A build-date clean point
#'
#' One site, `beta = 1.5`, `eta = 2200`; vehicles built from 2024-07-01 carry
#' an 80 % effective fix (hazard x 0.2). Split on `build_date`, fit each
#' population and forecast with one fit per population.
#'
#' @format An `fr_intervals` data frame; columns as in [infant_intervals].
#' @source Simulated with [simulate_fleet()]; parameters in [scenario_truth]`$clean_point`.
"cleanpoint_intervals"

#' A bad production lot
#'
#' One site, `beta = 1.4`, `eta = 4000`; original parts built in February and
#' March 2024 have a quarter of the life. On a Nevada chart with
#' `cohort_col = "build_date"` two rows light up: the cohort signature.
#'
#' @format An `fr_intervals` data frame; columns as in [infant_intervals].
#' @source Simulated with [simulate_fleet()]; parameters in [scenario_truth]`$bad_lot`.
"badlot_intervals"

#' Wear-out inside a 36-month warranty
#'
#' One site, `beta = 3`, `eta = 1500` days, deliveries July 2020 to December
#' 2022 observed through a 1,095-day warranty: a steep slope, and nothing
#' visible after expiry. Survivors are censored at expiry, and the chart follows
#' its diagonals.
#'
#' @format An `fr_intervals` data frame; attribute `warranty_days = 1095`.
#' @source Simulated with [simulate_fleet()]; parameters in [scenario_truth]`$wearout`.
"wearout_intervals"

#' A mileage-driven part with a usage clock
#'
#' A seal whose life is Weibull in **miles** (`beta = 2`, `eta = 60,000`) on a
#' fleet that drives at very different rates (lognormal around 55 miles a day,
#' log-sd 0.5). Built with [build_intervals()] and [add_usage()] from odometer
#' readings, so every interval carries `miles` (the usage clock for
#' `fit_weibull(x, time = "miles")`), `miles_cum` (the odometer at the end of
#' the interval) and `miles_per_day` (the rate for [at_risk()] and the
#' two-dimensional warranty). On the day clock the mixture of drivers flattens
#' the slope; on the mile clock the fit recovers the truth.
#'
#' @format An `fr_intervals` data frame; columns as in [infant_intervals] plus
#'   `miles`, `miles_cum`, `miles_per_day` and the simulator's `miles_per_day_true`.
#' @source Simulated with [simulate_fleet()]; parameters in [scenario_truth]`$usage`.
"usage_intervals"

#' A bench test to analyse by hand
#'
#' Twenty units on test: fourteen failed, two were withdrawn for another test
#' (150 and 420 hours) and four were still running when the test stopped at 650
#' hours. The failure times are the exact percentiles of a Weibull with
#' `beta = 2`, `eta = 500` hours, shuffled, so [median_ranks()],
#' [rank_regression()] and [fit_weibull()] can be checked against a known answer.
#'
#' @format A data frame with `unit`, `hours`, `failed` (1 / 0) and `note`.
#' @source `data-raw/make_datasets.R`; parameters in [scenario_truth]`$bench`.
#' @examples
#' median_ranks(bench_test, time = "hours")
#' rank_regression(bench_test, time = "hours")
#' fit_weibull(bench_test, time = "hours", unit = "hours")
"bench_test"

#' The parameters behind the example data
#'
#' The `truth` element returned by [simulate_fleet()] for each packaged dataset
#' (`camera`, `infant`, `clean_point`, `bad_lot`, `wearout`, `usage`) and the
#' bench-test settings, so every method can be checked against what generated
#' the data.
#'
#' @format A named list.
"scenario_truth"

#' A real-shaped fleet: the cabin heater of a van fleet, de-identified
#'
#' The one dataset in the package that is not simulated. It is derived from a
#' real warranty population - a cabin heater on about 29,000 light commercial
#' vans delivered May 2022 to December 2026, observed to 2026-12-06 - and
#' de-identified before it came anywhere near the package: a random half of the
#' vehicles was kept, every vehicle got a new id (`VIN00001` ...) in random
#' order, all of a vehicle's dates were shifted earlier by the same random 0-14
#' days, ticket numbers and delivery-station cities were dropped, and the
#' `supplier` column (S1 / S2 / S3) was assigned at random and carries no
#' information. State and climate zone are kept. The raw pair is reconstructed
#' from the de-identified intervals so [build_intervals()] rebuilds the table
#' with the package's own cascade (`dedupe_days = 0`, the upstream table being
#' already de-duplicated).
#'
#' What it shows that the simulated fleets cannot: a real fleet ramp, a real
#' claim history with a sharp summer peak in the humid climates, repeat
#' claims, and a 2026 in which the summer came in far below what a model frozen
#' at the end of 2025 expected - a countermeasure in the field, visible in
#' `plot(backtest_forecast(heater_intervals, asof = "2025-12-06"), per_1000 = TRUE)`.
#' There is no entry in [scenario_truth] for it: the truth is unknown.
#'
#' @format `heater_claims`: a data frame with `vin`, `claim_id`, `created`,
#'   `completed`, `status`, `part_number`, `labor_code` (one row per claim,
#'   already de-duplicated). `heater_fleet`: `vin`, `in_service`, `home_state`,
#'   `climate` (Koppen-Geiger code), `supplier`. `heater_intervals`: an
#'   `fr_intervals` table built from the pair, as of 2026-12-06.
#' @source A real warranty population, de-identified with `data-raw/deidentify_heater.py`.
#' @name heater_data
#' @examples
#' summary(heater_intervals)
#' fit_weibull(heater_intervals, by = "climate")
#' bt <- backtest_forecast(heater_intervals, asof = "2025-12-06", horizon = 12, n_sims = 0)
#' plot(bt, per_1000 = TRUE)
NULL

#' @rdname heater_data
"heater_claims"

#' @rdname heater_data
"heater_fleet"

#' @rdname heater_data
"heater_intervals"
