# fieldRel 1.0.1

* J. Edward Swan II (Mississippi State University) joins as author.
* `CITATION.cff` added and the repository archived on Zenodo, so every release has a DOI;
  `citation("fieldRel")` now reports the installed version and the DOI.
* Documentation site: https://nemirsky.github.io/fieldRel/

# fieldRel 1.0.0

The rewrite from zero (built as 0.9.0, released as 1.0.0 once check, tests and the
validation vignette all passed) around five jobs: intervals, Nevada / cohort charts,
Weibull fitting and plotting, forecasting, and the mean cumulative function,
plus the report and the Shiny explorer. Thirty-odd functions instead of a
hundred and twenty-five; every one documented with a runnable example,
tested, and the estimators checked against the survival package.

* `build_intervals(claims, fleet, asof)` with the cascade, QA block, warranty
  window, roster exit dates and `keep` columns; `as_intervals()`, `censor_at()`,
  `summary()`; `read_claims_file()`, `guess_columns()`, `rename_columns()`,
  `check_claims()`; `add_usage()`.
* `nevada_chart()` / `cohort_chart()` (calendar, age, usage axes; exposure;
  margins; `events = "first"`), `as_lifedata()`, `read_nevada()`, `write_chart()`,
  `chart_signature()`.
* `fit_weibull()` (exact, right-, left-, interval-censored, truncated, weighted;
  Weibayes; `by =` one or more factors) with `predict()`, `quantile()`,
  `b_life()`, `confint()`, `lr_confint()`, `compare_fits()`; `fit_weibull_bayes()`;
  `kaplan_meier()`, `km_at()`, `nelson_aalen()`, `hazard_table()` / `hazard_plot()`,
  `median_ranks()`, `rank_regression()`; `weibull_plot()`, `reliability_plot()`;
  `rate_table()`.
* A forecast from a mid-month as-of date starts with the rest of that month as
  its first period (no day is skipped, deliveries in those days are counted);
  the `returns_forecast` table carries `from`, the first day each period covers.
* `at_risk()`, `forecast_returns()` (seasonality, deliveries, renewals, hazard
  multipliers by population, warranty in days / usage / whichever comes first,
  cost, Monte-Carlo bands), `forecast_by()`, `estimate_seasonality()`,
  `exposure_table()`, `claims_by_month()`, `backtest_forecast()` (Poisson band
  without draws, per-1,000 view), `warranty_reserve()`.
* `mcf()`, `mcf_at()`, `mcf_compare()`.
* `explain()` for fits, forecasts and Nevada charts, `glossary()`, `censoring_plot()`.
* `field_report()` (QA, chart + signature, age view, fit, B-lives, hazard, by-group,
  seasonality, forecast, MCF) and `field_app()` (chart / Weibull / fit table /
  forecast / rates tabs).
* Three vignettes: getting started, the full tour, validation.
* `heater_claims`, `heater_fleet`, `heater_intervals`: a real-shaped fleet
  (about 29,000 vans, 2022-2026, a cabin heater) derived from a real warranty
  population and de-identified (random half of the vehicles, new ids, per-vehicle
  date shift, no ticket numbers or cities, suppliers assigned at random). The one
  dataset with a countermeasure in it: the 2026 summer came in far below a
  forecast frozen at the end of 2025.
* `as_intervals()` reports the rows it drops (no dates, run time of zero or less).
* `simulate_fleet()` with sites, seasonality, infant mode, clean point, bad lot,
  warranty window, factors (random or by build date), usage rates and the
  ticket mess; eleven synthetic datasets including the raw `camera_claims` /
  `camera_fleet` pair.
* Dropped from 0.8.0: accelerated life tests, degradation, mixtures and
  competing modes, cure fraction, other life distributions, regression,
  control charts and the emerging-issue screen, Crow-AMSAA, reporting-delay
  corrections, maps, rankings, timelines, assembly factors, SQL templates.
  The 0.8.0 source is kept under `archive/`.
