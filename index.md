# fieldRel ![Nevada chart of warranty claims by delivery cohort and calendar month](reference/figures/README-nevada.png)

Field reliability from warranty returns, kept small enough to learn in
an afternoon: raw claims and a roster become one row per part interval,
the intervals become a Nevada chart and a censored Weibull fit, the fit
becomes a month-by-month forecast of the returns still to come, and a
backtest says whether to believe it. Forty-eight functions, every one
with a runnable example; the estimators are checked against the
**survival** package; the example data are synthetic, plus one
de-identified fleet derived from a real warranty population (new ids,
half the vehicles, shifted dates, no ticket numbers or cities). Nothing
in the box names a real fleet.

## Install

``` r

# install.packages("remotes")
remotes::install_github("nemirsky/fieldRel", build_vignettes = TRUE)
library(fieldRel)
vignette("getting-started")
```

Pure R, no compiler needed. Documentation site:
<https://nemirsky.github.io/fieldRel/>.

## Why

The same four steps — claims and a roster to one row per part, the
Nevada chart, a Weibull fit that respects the parts still running, the
forecast — take sixty-odd lines of base R and `survival` that stop short
of the interesting questions, or nine lines that keep going:

``` r

iv  <- build_intervals(claims, fleet, asof = "2026-06-30")        # + a QA block: cancelled, merged, imputed, overlaps
nv  <- nevada_chart(iv); plot(nv, value = "rate", margins = TRUE); chart_signature(nv)   # age, calendar or cohort?
fit <- fit_weibull(iv); weibull_plot(fit); explain(fit)           # censored MLE, bounds, B-lives, in words
seas <- estimate_seasonality(fit, iv)
fc  <- forecast_returns(fit, at_risk(iv), horizon = 12, seasonality = seas)
backtest_forecast(iv, asof = "2025-06-30", horizon = 12)         # would the recipe have worked last year?
```

[`showcase/with_and_without.qmd`](https://nemirsky.github.io/fieldRel/showcase/with_and_without.qmd)
runs both versions side by side on the packaged data and tallies the
lines.

## A case study

The package was written for a real question: a high-voltage cabin heater
in a fleet of 58,840 electric delivery vans that failed almost only in
summer and almost only in humid places. A censored Weibull fit (β ≈ 1.4,
the same shape in every climate zone, a characteristic life ten times
shorter in the humid tropics than on the Pacific coast), a Nevada chart
that lit up in columns, a climate-zone map, a seasonal forecast frozen
before the summer of 2026 and the backtest that showed that summer
arriving 71 % below it after a redesign — every figure is one or two
calls to the package.

![Köppen-Geiger climate zones of the contiguous United States coloured
by the share of heaters failed within two
years](reference/figures/README-map.png)![Frozen-model backtest:
forecast against actual claims per 1,000 vans, September 2025 to
September 2026](reference/figures/README-backtest.png)

## The workflow

``` r

# 1. claims + roster -> one row per part interval (the cascade for interim replacements), with a QA block
check_claims(camera_claims, camera_fleet, asof = "2026-06-30")
iv <- build_intervals(camera_claims, camera_fleet, asof = "2026-06-30", keep = c("city", "state"))

# 2. the Nevada chart, and what it is showing
nv <- nevada_chart(iv); plot(nv, value = "rate", margins = TRUE)
chart_signature(nv)
fit_weibull(nv)                                        # a Weibull from the chart alone

# 3. the Weibull fit, by any factor
fit <- fit_weibull(iv); fit; explain(fit)
weibull_plot(fit_weibull(iv, by = "supplier"))
b_life(fit); rate_table(iv, at = c(12, 24), by = "software")
fit_weibull_bayes(iv[iv$site == "S05", ], beta_prior = c(1.5, 0.25))   # few failures? bring a prior

# 4. the forecast, and the check
seas <- estimate_seasonality(fit, iv)
fc <- forecast_returns(fit, at_risk(iv), horizon = 12, seasonality = seas, n_sims = 200)
plot(fc, history = claims_by_month(iv))
forecast_by(fit_weibull(iv, by = "supplier"), at_risk(iv, population = "supplier"), horizon = 12)
plot(backtest_forecast(iv, asof = "2025-06-30", horizon = 12, n_sims = 0), per_1000 = TRUE)

# 5. repeat claims, the report, the explorer
plot(mcf(iv, by = "supplier"))
field_report(iv, "camera.html", title = "Rear camera", by = "supplier")
field_app(iv)
```

Column names are arguments
(`build_intervals(..., vin = "vehicle_id", created = "opened_at")`), and
[`read_claims_file()`](https://nemirsky.github.io/fieldRel/reference/read_claims_file.md)
/
[`guess_columns()`](https://nemirsky.github.io/fieldRel/reference/guess_columns.md)
map a CSV or Excel export onto them.

## What is here

| Area | Functions |
|----|----|
| Getting data in | [`build_intervals()`](https://nemirsky.github.io/fieldRel/reference/build_intervals.md), [`as_intervals()`](https://nemirsky.github.io/fieldRel/reference/as_intervals.md), [`censor_at()`](https://nemirsky.github.io/fieldRel/reference/censor_at.md), [`summary()`](https://rdrr.io/r/base/summary.html); [`read_claims_file()`](https://nemirsky.github.io/fieldRel/reference/read_claims_file.md), [`guess_columns()`](https://nemirsky.github.io/fieldRel/reference/guess_columns.md), [`rename_columns()`](https://nemirsky.github.io/fieldRel/reference/rename_columns.md), [`check_claims()`](https://nemirsky.github.io/fieldRel/reference/check_claims.md); [`add_usage()`](https://nemirsky.github.io/fieldRel/reference/add_usage.md) |
| Charts | [`nevada_chart()`](https://nemirsky.github.io/fieldRel/reference/nevada_chart.md), [`cohort_chart()`](https://nemirsky.github.io/fieldRel/reference/cohort_chart.md) (calendar / age / usage axes, exposure, margins, first events), [`as_lifedata()`](https://nemirsky.github.io/fieldRel/reference/as_lifedata.md), [`read_nevada()`](https://nemirsky.github.io/fieldRel/reference/read_nevada.md), [`write_chart()`](https://nemirsky.github.io/fieldRel/reference/write_chart.md), [`chart_signature()`](https://nemirsky.github.io/fieldRel/reference/chart_signature.md) |
| Weibull | [`fit_weibull()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull.md) (MLE; exact, right-, left-, interval-censored, truncated, weighted; Weibayes; `by =`), [`predict()`](https://rdrr.io/r/stats/predict.html), [`quantile()`](https://rdrr.io/r/stats/quantile.html), [`b_life()`](https://nemirsky.github.io/fieldRel/reference/b_life.md), [`confint()`](https://rdrr.io/r/stats/confint.html), [`lr_confint()`](https://nemirsky.github.io/fieldRel/reference/lr_confint.md), [`compare_fits()`](https://nemirsky.github.io/fieldRel/reference/compare_fits.md), [`fit_weibull_bayes()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull_bayes.md), [`beta_class()`](https://nemirsky.github.io/fieldRel/reference/beta_class.md) |
| Nonparametric | [`kaplan_meier()`](https://nemirsky.github.io/fieldRel/reference/kaplan_meier.md), [`km_at()`](https://nemirsky.github.io/fieldRel/reference/km_at.md), [`nelson_aalen()`](https://nemirsky.github.io/fieldRel/reference/nelson_aalen.md), [`hazard_table()`](https://nemirsky.github.io/fieldRel/reference/hazard_table.md), [`hazard_plot()`](https://nemirsky.github.io/fieldRel/reference/hazard_table.md), [`median_ranks()`](https://nemirsky.github.io/fieldRel/reference/median_ranks.md), [`rank_regression()`](https://nemirsky.github.io/fieldRel/reference/rank_regression.md) |
| Plots | [`weibull_plot()`](https://nemirsky.github.io/fieldRel/reference/weibull_plot.md), [`reliability_plot()`](https://nemirsky.github.io/fieldRel/reference/reliability_plot.md), [`censoring_plot()`](https://nemirsky.github.io/fieldRel/reference/censoring_plot.md), [`plot()`](https://rdrr.io/r/graphics/plot.default.html) for charts, fits, ranks, forecasts, MCFs, rate tables |
| Forecast | [`at_risk()`](https://nemirsky.github.io/fieldRel/reference/at_risk.md), [`forecast_returns()`](https://nemirsky.github.io/fieldRel/reference/forecast_returns.md) (seasonality, deliveries, renewals, hazard multipliers, warranty in days / usage / whichever first, cost, bands), [`forecast_by()`](https://nemirsky.github.io/fieldRel/reference/forecast_by.md), [`estimate_seasonality()`](https://nemirsky.github.io/fieldRel/reference/estimate_seasonality.md), [`exposure_table()`](https://nemirsky.github.io/fieldRel/reference/exposure_table.md), [`claims_by_month()`](https://nemirsky.github.io/fieldRel/reference/claims_by_month.md), [`backtest_forecast()`](https://nemirsky.github.io/fieldRel/reference/backtest_forecast.md), [`warranty_reserve()`](https://nemirsky.github.io/fieldRel/reference/warranty_reserve.md) |
| Repeat claims | [`mcf()`](https://nemirsky.github.io/fieldRel/reference/mcf.md), [`mcf_at()`](https://nemirsky.github.io/fieldRel/reference/mcf_at.md), [`mcf_compare()`](https://nemirsky.github.io/fieldRel/reference/mcf_compare.md) |
| Tables and words | [`rate_table()`](https://nemirsky.github.io/fieldRel/reference/rate_table.md), [`explain()`](https://nemirsky.github.io/fieldRel/reference/explain.md), [`glossary()`](https://nemirsky.github.io/fieldRel/reference/glossary.md) |
| Report and app | [`field_report()`](https://nemirsky.github.io/fieldRel/reference/field_report.md), [`report_template()`](https://nemirsky.github.io/fieldRel/reference/report_template.md), [`field_app()`](https://nemirsky.github.io/fieldRel/reference/field_app.md) |
| Data | [`simulate_fleet()`](https://nemirsky.github.io/fieldRel/reference/simulate_fleet.md); `camera_claims` / `camera_fleet` (the raw pair), `camera_intervals`, `camera_nevada`, `infant_intervals`, `cleanpoint_intervals`, `badlot_intervals`, `wearout_intervals`, `usage_intervals`, `bench_test`, `scenario_truth`; `heater_claims` / `heater_fleet` / `heater_intervals` (real-shaped, de-identified) |

## Validation

[`vignette("validation")`](https://nemirsky.github.io/fieldRel/articles/validation.md)
and the test suite check the estimators against the **survival** package
([`fit_weibull()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull.md)
on right- and interval-censored data vs `survreg()`,
[`kaplan_meier()`](https://nemirsky.github.io/fieldRel/reference/kaplan_meier.md)
/
[`nelson_aalen()`](https://nemirsky.github.io/fieldRel/reference/nelson_aalen.md)
vs `survfit()`,
[`mcf()`](https://nemirsky.github.io/fieldRel/reference/mcf.md) vs
`survfit()` on counting-process data), median ranks and rank regression
against the textbook formulas, the forecast engine against a closed form
and a brute-force simulation, and every fit against the parameters that
generated the data.

## Background

The Nevada-chart-to-life-data conversion and the conditional returns
forecast follow the warranty-analysis literature (Kalbfleisch, Lawless &
Robinson 1991; Meeker & Escobar 1998) and what commercial tools such as
JMP’s Reliability Forecast and Weibull++’s warranty folio do; fieldRel
is an open-source R implementation of that workflow end to end.

## Authors

Nicholas Nemirsky (author, maintainer) and [J. Edward Swan
II](https://ed-swan.github.io), Mississippi State University (author).
MIT licence; cite with `citation("fieldRel")`.
