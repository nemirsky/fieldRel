# fieldRel: field reliability from warranty returns

The warranty-returns workflow end to end, kept small enough to learn in
an afternoon:

1.  [`build_intervals()`](https://nemirsky.github.io/fieldRel/reference/build_intervals.md)
    – raw claims plus a roster to one row per part interval, with the
    cascade for interim replacements and a QA block
    ([`read_claims_file()`](https://nemirsky.github.io/fieldRel/reference/read_claims_file.md),
    [`guess_columns()`](https://nemirsky.github.io/fieldRel/reference/guess_columns.md),
    [`check_claims()`](https://nemirsky.github.io/fieldRel/reference/check_claims.md)
    get a file into shape;
    [`add_usage()`](https://nemirsky.github.io/fieldRel/reference/add_usage.md)
    puts a usage clock on it).

2.  [`nevada_chart()`](https://nemirsky.github.io/fieldRel/reference/nevada_chart.md)
    /
    [`cohort_chart()`](https://nemirsky.github.io/fieldRel/reference/cohort_chart.md)
    – cohorts by calendar period, age or usage, with exposure and
    margins;
    [`chart_signature()`](https://nemirsky.github.io/fieldRel/reference/chart_signature.md)
    says whether the chart shows age, calendar or cohort;
    [`as_lifedata()`](https://nemirsky.github.io/fieldRel/reference/as_lifedata.md)
    feeds a chart to a fit.

3.  [`fit_weibull()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull.md)
    – maximum likelihood for exact, right- and interval-censored data,
    by any factor, with
    [`b_life()`](https://nemirsky.github.io/fieldRel/reference/b_life.md),
    [`lr_confint()`](https://nemirsky.github.io/fieldRel/reference/lr_confint.md),
    [`compare_fits()`](https://nemirsky.github.io/fieldRel/reference/compare_fits.md),
    [`weibull_plot()`](https://nemirsky.github.io/fieldRel/reference/weibull_plot.md);
    [`fit_weibull_bayes()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull_bayes.md)
    for few failures;
    [`kaplan_meier()`](https://nemirsky.github.io/fieldRel/reference/kaplan_meier.md),
    [`median_ranks()`](https://nemirsky.github.io/fieldRel/reference/median_ranks.md),
    [`rank_regression()`](https://nemirsky.github.io/fieldRel/reference/rank_regression.md),
    [`hazard_plot()`](https://nemirsky.github.io/fieldRel/reference/hazard_table.md)
    alongside;
    [`rate_table()`](https://nemirsky.github.io/fieldRel/reference/rate_table.md)
    for claims per 1,000 at given ages.

4.  [`forecast_returns()`](https://nemirsky.github.io/fieldRel/reference/forecast_returns.md)
    – the conditional forecast of the surviving fleet with seasonality,
    deliveries, renewals, clean-point multipliers and a two-dimensional
    warranty;
    [`forecast_by()`](https://nemirsky.github.io/fieldRel/reference/forecast_by.md)
    per population;
    [`backtest_forecast()`](https://nemirsky.github.io/fieldRel/reference/backtest_forecast.md)
    to check it;
    [`warranty_reserve()`](https://nemirsky.github.io/fieldRel/reference/warranty_reserve.md).

5.  [`mcf()`](https://nemirsky.github.io/fieldRel/reference/mcf.md) –
    the mean cumulative function for repeat claims.

[`field_report()`](https://nemirsky.github.io/fieldRel/reference/field_report.md)
writes the one-call HTML report,
[`field_app()`](https://nemirsky.github.io/fieldRel/reference/field_app.md)
opens the explorer,
[`simulate_fleet()`](https://nemirsky.github.io/fieldRel/reference/simulate_fleet.md)
makes data with known answers, and
[`explain()`](https://nemirsky.github.io/fieldRel/reference/explain.md)
and
[`glossary()`](https://nemirsky.github.io/fieldRel/reference/glossary.md)
put the results into words. Example data (synthetic):
[camera_claims](https://nemirsky.github.io/fieldRel/reference/camera_raw.md)
and
[camera_fleet](https://nemirsky.github.io/fieldRel/reference/camera_raw.md)
(the raw pair),
[camera_intervals](https://nemirsky.github.io/fieldRel/reference/camera_intervals.md)
and
[camera_nevada](https://nemirsky.github.io/fieldRel/reference/camera_nevada.md),
[infant_intervals](https://nemirsky.github.io/fieldRel/reference/infant_intervals.md),
[cleanpoint_intervals](https://nemirsky.github.io/fieldRel/reference/cleanpoint_intervals.md),
[badlot_intervals](https://nemirsky.github.io/fieldRel/reference/badlot_intervals.md),
[wearout_intervals](https://nemirsky.github.io/fieldRel/reference/wearout_intervals.md),
[usage_intervals](https://nemirsky.github.io/fieldRel/reference/usage_intervals.md),
[bench_test](https://nemirsky.github.io/fieldRel/reference/bench_test.md),
with the generating parameters in
[scenario_truth](https://nemirsky.github.io/fieldRel/reference/scenario_truth.md);
plus one de-identified real-derived fleet,
[heater_intervals](https://nemirsky.github.io/fieldRel/reference/heater_data.md)
with its raw pair
[heater_claims](https://nemirsky.github.io/fieldRel/reference/heater_data.md)
and
[heater_fleet](https://nemirsky.github.io/fieldRel/reference/heater_data.md).

## See also

Useful links:

- <https://github.com/nemirsky/fieldRel>

- <https://nemirsky.github.io/fieldRel/>

- Report bugs at <https://github.com/nemirsky/fieldRel/issues>

## Author

**Maintainer**: Nicholas Nemirsky <nemirsky@gmail.com> \[copyright
holder\]

Authors:

- Nicholas Nemirsky <nemirsky@gmail.com> \[copyright holder\]

- J. Edward Swan II (Mississippi State University)
  (https://ed-swan.github.io)
