# Changelog

## fieldRel 1.0.1

- J. Edward Swan II (Mississippi State University) joins as author.
- `CITATION.cff` added and the repository archived on Zenodo, so every
  release has a DOI; `citation("fieldRel")` now reports the installed
  version and the DOI.
- Documentation site: <https://nemirsky.github.io/fieldRel/>

## fieldRel 1.0.0

The rewrite from zero (built as 0.9.0, released as 1.0.0 once check,
tests and the validation vignette all passed) around five jobs:
intervals, Nevada / cohort charts, Weibull fitting and plotting,
forecasting, and the mean cumulative function, plus the report and the
Shiny explorer. Thirty-odd functions instead of a hundred and
twenty-five; every one documented with a runnable example, tested, and
the estimators checked against the survival package.

- `build_intervals(claims, fleet, asof)` with the cascade, QA block,
  warranty window, roster exit dates and `keep` columns;
  [`as_intervals()`](https://nemirsky.github.io/fieldRel/reference/as_intervals.md),
  [`censor_at()`](https://nemirsky.github.io/fieldRel/reference/censor_at.md),
  [`summary()`](https://rdrr.io/r/base/summary.html);
  [`read_claims_file()`](https://nemirsky.github.io/fieldRel/reference/read_claims_file.md),
  [`guess_columns()`](https://nemirsky.github.io/fieldRel/reference/guess_columns.md),
  [`rename_columns()`](https://nemirsky.github.io/fieldRel/reference/rename_columns.md),
  [`check_claims()`](https://nemirsky.github.io/fieldRel/reference/check_claims.md);
  [`add_usage()`](https://nemirsky.github.io/fieldRel/reference/add_usage.md).
- [`nevada_chart()`](https://nemirsky.github.io/fieldRel/reference/nevada_chart.md)
  /
  [`cohort_chart()`](https://nemirsky.github.io/fieldRel/reference/cohort_chart.md)
  (calendar, age, usage axes; exposure; margins; `events = "first"`),
  [`as_lifedata()`](https://nemirsky.github.io/fieldRel/reference/as_lifedata.md),
  [`read_nevada()`](https://nemirsky.github.io/fieldRel/reference/read_nevada.md),
  [`write_chart()`](https://nemirsky.github.io/fieldRel/reference/write_chart.md),
  [`chart_signature()`](https://nemirsky.github.io/fieldRel/reference/chart_signature.md).
- [`fit_weibull()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull.md)
  (exact, right-, left-, interval-censored, truncated, weighted;
  Weibayes; `by =` one or more factors) with
  [`predict()`](https://rdrr.io/r/stats/predict.html),
  [`quantile()`](https://rdrr.io/r/stats/quantile.html),
  [`b_life()`](https://nemirsky.github.io/fieldRel/reference/b_life.md),
  [`confint()`](https://rdrr.io/r/stats/confint.html),
  [`lr_confint()`](https://nemirsky.github.io/fieldRel/reference/lr_confint.md),
  [`compare_fits()`](https://nemirsky.github.io/fieldRel/reference/compare_fits.md);
  [`fit_weibull_bayes()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull_bayes.md);
  [`kaplan_meier()`](https://nemirsky.github.io/fieldRel/reference/kaplan_meier.md),
  [`km_at()`](https://nemirsky.github.io/fieldRel/reference/km_at.md),
  [`nelson_aalen()`](https://nemirsky.github.io/fieldRel/reference/nelson_aalen.md),
  [`hazard_table()`](https://nemirsky.github.io/fieldRel/reference/hazard_table.md)
  /
  [`hazard_plot()`](https://nemirsky.github.io/fieldRel/reference/hazard_table.md),
  [`median_ranks()`](https://nemirsky.github.io/fieldRel/reference/median_ranks.md),
  [`rank_regression()`](https://nemirsky.github.io/fieldRel/reference/rank_regression.md);
  [`weibull_plot()`](https://nemirsky.github.io/fieldRel/reference/weibull_plot.md),
  [`reliability_plot()`](https://nemirsky.github.io/fieldRel/reference/reliability_plot.md);
  [`rate_table()`](https://nemirsky.github.io/fieldRel/reference/rate_table.md).
- A forecast from a mid-month as-of date starts with the rest of that
  month as its first period (no day is skipped, deliveries in those days
  are counted); the `returns_forecast` table carries `from`, the first
  day each period covers.
- [`at_risk()`](https://nemirsky.github.io/fieldRel/reference/at_risk.md),
  [`forecast_returns()`](https://nemirsky.github.io/fieldRel/reference/forecast_returns.md)
  (seasonality, deliveries, renewals, hazard multipliers by population,
  warranty in days / usage / whichever comes first, cost, Monte-Carlo
  bands),
  [`forecast_by()`](https://nemirsky.github.io/fieldRel/reference/forecast_by.md),
  [`estimate_seasonality()`](https://nemirsky.github.io/fieldRel/reference/estimate_seasonality.md),
  [`exposure_table()`](https://nemirsky.github.io/fieldRel/reference/exposure_table.md),
  [`claims_by_month()`](https://nemirsky.github.io/fieldRel/reference/claims_by_month.md),
  [`backtest_forecast()`](https://nemirsky.github.io/fieldRel/reference/backtest_forecast.md)
  (Poisson band without draws, per-1,000 view),
  [`warranty_reserve()`](https://nemirsky.github.io/fieldRel/reference/warranty_reserve.md).
- [`mcf()`](https://nemirsky.github.io/fieldRel/reference/mcf.md),
  [`mcf_at()`](https://nemirsky.github.io/fieldRel/reference/mcf_at.md),
  [`mcf_compare()`](https://nemirsky.github.io/fieldRel/reference/mcf_compare.md).
- [`explain()`](https://nemirsky.github.io/fieldRel/reference/explain.md)
  for fits, forecasts and Nevada charts,
  [`glossary()`](https://nemirsky.github.io/fieldRel/reference/glossary.md),
  [`censoring_plot()`](https://nemirsky.github.io/fieldRel/reference/censoring_plot.md).
- [`field_report()`](https://nemirsky.github.io/fieldRel/reference/field_report.md)
  (QA, chart + signature, age view, fit, B-lives, hazard, by-group,
  seasonality, forecast, MCF) and
  [`field_app()`](https://nemirsky.github.io/fieldRel/reference/field_app.md)
  (chart / Weibull / fit table / forecast / rates tabs).
- Three vignettes: getting started, the full tour, validation.
- `heater_claims`, `heater_fleet`, `heater_intervals`: a real-shaped
  fleet (about 29,000 vans, 2022-2026, a cabin heater) derived from a
  real warranty population and de-identified (random half of the
  vehicles, new ids, per-vehicle date shift, no ticket numbers or
  cities, suppliers assigned at random). The one dataset with a
  countermeasure in it: the 2026 summer came in far below a forecast
  frozen at the end of 2025.
- [`as_intervals()`](https://nemirsky.github.io/fieldRel/reference/as_intervals.md)
  reports the rows it drops (no dates, run time of zero or less).
- [`simulate_fleet()`](https://nemirsky.github.io/fieldRel/reference/simulate_fleet.md)
  with sites, seasonality, infant mode, clean point, bad lot, warranty
  window, factors (random or by build date), usage rates and the ticket
  mess; eleven synthetic datasets including the raw `camera_claims` /
  `camera_fleet` pair.
- Dropped from 0.8.0: accelerated life tests, degradation, mixtures and
  competing modes, cure fraction, other life distributions, regression,
  control charts and the emerging-issue screen, Crow-AMSAA,
  reporting-delay corrections, maps, rankings, timelines, assembly
  factors, SQL templates. The 0.8.0 source is kept under `archive/`.
