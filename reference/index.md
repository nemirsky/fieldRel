# Package index

## From claims to intervals

Read a claims file and a roster, check them, and build one row per part
interval with the cascade for interim replacements.

- [`read_claims_file()`](https://nemirsky.github.io/fieldRel/reference/read_claims_file.md)
  : Read a claims or roster file
- [`guess_columns()`](https://nemirsky.github.io/fieldRel/reference/guess_columns.md)
  : Guess which column plays which role
- [`rename_columns()`](https://nemirsky.github.io/fieldRel/reference/rename_columns.md)
  : Rename columns to the standard roles
- [`check_claims()`](https://nemirsky.github.io/fieldRel/reference/check_claims.md)
  : Check a claims table before building intervals
- [`build_intervals()`](https://nemirsky.github.io/fieldRel/reference/build_intervals.md)
  : Build the one-row-per-part-interval table from warranty claims
- [`as_intervals()`](https://nemirsky.github.io/fieldRel/reference/as_intervals.md)
  : Adopt an intervals table built elsewhere
- [`censor_at()`](https://nemirsky.github.io/fieldRel/reference/censor_at.md)
  : Rewind an intervals table to an earlier as-of date
- [`summary(`*`<fr_intervals>`*`)`](https://nemirsky.github.io/fieldRel/reference/summary.fr_intervals.md)
  : The QA block of an intervals table
- [`add_usage()`](https://nemirsky.github.io/fieldRel/reference/add_usage.md)
  : Put a usage clock on every interval
- [`as_lifedata()`](https://nemirsky.github.io/fieldRel/reference/as_lifedata.md)
  : Life data from intervals, a chart or a plain data frame

## Nevada and cohort charts

- [`nevada_chart()`](https://nemirsky.github.io/fieldRel/reference/nevada_chart.md)
  : The Nevada chart
- [`cohort_chart()`](https://nemirsky.github.io/fieldRel/reference/cohort_chart.md)
  : Claims by cohort against calendar time, age in service or usage
- [`plot(`*`<cohort_chart>`*`)`](https://nemirsky.github.io/fieldRel/reference/plot.cohort_chart.md)
  : Heat map of a cohort chart
- [`chart_signature()`](https://nemirsky.github.io/fieldRel/reference/chart_signature.md)
  : What kind of signature does a Nevada chart carry?
- [`read_nevada()`](https://nemirsky.github.io/fieldRel/reference/read_nevada.md)
  : Read a Nevada chart from a wide table
- [`write_chart()`](https://nemirsky.github.io/fieldRel/reference/write_chart.md)
  : Write a cohort chart to CSV or Excel

## Weibull fitting and plotting

- [`fit_weibull()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull.md)
  : Fit a two-parameter Weibull by maximum likelihood
- [`predict(`*`<weibull_fit>`*`)`](https://nemirsky.github.io/fieldRel/reference/predict.weibull_fit.md)
  : Predict from a Weibull fit
- [`b_life()`](https://nemirsky.github.io/fieldRel/reference/b_life.md)
  : B-lives with bounds
- [`beta_class()`](https://nemirsky.github.io/fieldRel/reference/beta_class.md)
  : Name a Weibull shape
- [`lr_confint()`](https://nemirsky.github.io/fieldRel/reference/lr_confint.md)
  : Likelihood-ratio bounds on B-lives
- [`compare_fits()`](https://nemirsky.github.io/fieldRel/reference/compare_fits.md)
  : Compare Weibull fits: part A vs part B, supplier vs supplier
- [`fit_weibull_bayes()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull_bayes.md)
  : Bayesian Weibull with a prior on the shape
- [`weibull_plot()`](https://nemirsky.github.io/fieldRel/reference/weibull_plot.md)
  : Weibull probability plot
- [`reliability_plot()`](https://nemirsky.github.io/fieldRel/reference/reliability_plot.md)
  : Reliability or unreliability curves
- [`kaplan_meier()`](https://nemirsky.github.io/fieldRel/reference/kaplan_meier.md)
  : Kaplan-Meier estimate of the fraction failed
- [`km_at()`](https://nemirsky.github.io/fieldRel/reference/km_at.md) :
  Read the Kaplan-Meier curve at given ages
- [`nelson_aalen()`](https://nemirsky.github.io/fieldRel/reference/nelson_aalen.md)
  : Nelson-Aalen cumulative hazard
- [`hazard_table()`](https://nemirsky.github.io/fieldRel/reference/hazard_table.md)
  [`hazard_plot()`](https://nemirsky.github.io/fieldRel/reference/hazard_table.md)
  : Hazard by age bin, with the Weibull hazard over it
- [`median_ranks()`](https://nemirsky.github.io/fieldRel/reference/median_ranks.md)
  : Median ranks: the plotting positions of the hand calculation
- [`rank_regression()`](https://nemirsky.github.io/fieldRel/reference/rank_regression.md)
  : Rank regression on Weibull paper
- [`rate_table()`](https://nemirsky.github.io/fieldRel/reference/rate_table.md)
  : Claims per 1,000 vehicles at given ages, by group

## Forecasting

- [`at_risk()`](https://nemirsky.github.io/fieldRel/reference/at_risk.md)
  : The population at risk: surviving parts by age
- [`forecast_returns()`](https://nemirsky.github.io/fieldRel/reference/forecast_returns.md)
  : Forecast warranty returns month by month
- [`plot(`*`<returns_forecast>`*`)`](https://nemirsky.github.io/fieldRel/reference/plot.returns_forecast.md)
  : Plot a returns forecast or backtest
- [`forecast_by()`](https://nemirsky.github.io/fieldRel/reference/forecast_by.md)
  : Forecast returns by population: supplier, site, software ...
- [`estimate_seasonality()`](https://nemirsky.github.io/fieldRel/reference/estimate_seasonality.md)
  : Calendar-month hazard multipliers
- [`exposure_table()`](https://nemirsky.github.io/fieldRel/reference/exposure_table.md)
  : Observed and expected claims by calendar month
- [`claims_by_month()`](https://nemirsky.github.io/fieldRel/reference/claims_by_month.md)
  : Claims and vehicles in service by calendar month
- [`backtest_forecast()`](https://nemirsky.github.io/fieldRel/reference/backtest_forecast.md)
  : Backtest the forecast from an earlier as-of date
- [`warranty_reserve()`](https://nemirsky.github.io/fieldRel/reference/warranty_reserve.md)
  : Warranty reserve: expected claims to the end of each vehicle's
  warranty

## Repeat claims

- [`mcf()`](https://nemirsky.github.io/fieldRel/reference/mcf.md) : Mean
  cumulative function: claims per vehicle by age, repeat claims included
- [`mcf_at()`](https://nemirsky.github.io/fieldRel/reference/mcf_at.md)
  : Read the MCF at given ages
- [`mcf_compare()`](https://nemirsky.github.io/fieldRel/reference/mcf_compare.md)
  : Compare two groups' MCFs

## Words, pictures, report and explorer

- [`explain()`](https://nemirsky.github.io/fieldRel/reference/explain.md)
  : Explain a result in plain English
- [`glossary()`](https://nemirsky.github.io/fieldRel/reference/glossary.md)
  : A field-reliability glossary
- [`censoring_plot()`](https://nemirsky.github.io/fieldRel/reference/censoring_plot.md)
  : One row per part, most of them still running
- [`field_report()`](https://nemirsky.github.io/fieldRel/reference/field_report.md)
  : Render a field reliability report
- [`report_template()`](https://nemirsky.github.io/fieldRel/reference/report_template.md)
  : Path of the report template
- [`field_app()`](https://nemirsky.github.io/fieldRel/reference/field_app.md)
  : Interactive explorer

## Simulation and example data

- [`simulate_fleet()`](https://nemirsky.github.io/fieldRel/reference/simulate_fleet.md)
  : Simulate a fleet and its warranty claims
- [`scenario_truth`](https://nemirsky.github.io/fieldRel/reference/scenario_truth.md)
  : The parameters behind the example data
- [`camera_claims`](https://nemirsky.github.io/fieldRel/reference/camera_raw.md)
  [`camera_fleet`](https://nemirsky.github.io/fieldRel/reference/camera_raw.md)
  : Raw claims and roster of the camera example
- [`camera_intervals`](https://nemirsky.github.io/fieldRel/reference/camera_intervals.md)
  : Rear-camera intervals on a fictional car fleet
- [`camera_nevada`](https://nemirsky.github.io/fieldRel/reference/camera_nevada.md)
  : Nevada chart of the camera example
- [`heater_claims`](https://nemirsky.github.io/fieldRel/reference/heater_data.md)
  [`heater_fleet`](https://nemirsky.github.io/fieldRel/reference/heater_data.md)
  [`heater_intervals`](https://nemirsky.github.io/fieldRel/reference/heater_data.md)
  : A real-shaped fleet: the cabin heater of a van fleet, de-identified
- [`infant_intervals`](https://nemirsky.github.io/fieldRel/reference/infant_intervals.md)
  : Early-life failures
- [`cleanpoint_intervals`](https://nemirsky.github.io/fieldRel/reference/cleanpoint_intervals.md)
  : A build-date clean point
- [`badlot_intervals`](https://nemirsky.github.io/fieldRel/reference/badlot_intervals.md)
  : A bad production lot
- [`wearout_intervals`](https://nemirsky.github.io/fieldRel/reference/wearout_intervals.md)
  : Wear-out inside a 36-month warranty
- [`usage_intervals`](https://nemirsky.github.io/fieldRel/reference/usage_intervals.md)
  : A mileage-driven part with a usage clock
- [`bench_test`](https://nemirsky.github.io/fieldRel/reference/bench_test.md)
  : A bench test to analyse by hand

## Package

- [`fieldRel`](https://nemirsky.github.io/fieldRel/reference/fieldRel-package.md)
  [`fieldRel-package`](https://nemirsky.github.io/fieldRel/reference/fieldRel-package.md)
  : fieldRel: field reliability from warranty returns
