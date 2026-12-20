# fieldRel <img src="man/figures/README-nevada.png" align="right" width="300" alt="Nevada chart of warranty claims by delivery cohort and calendar month" />

<!-- badges: start -->
[![R-CMD-check](https://github.com/nemirsky/fieldRel/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/nemirsky/fieldRel/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/nemirsky/fieldRel/actions/workflows/pkgdown.yaml/badge.svg)](https://nemirsky.github.io/fieldRel/)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE.md)
[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25435723.svg)](https://doi.org/10.5281/zenodo.25435723)
<!-- badges: end -->

Field reliability from warranty returns, kept small enough to learn in an
afternoon: raw claims and a roster become one row per part interval, the
intervals become a Nevada chart and a censored Weibull fit, the fit becomes a
month-by-month forecast of the returns still to come, and a backtest says
whether to believe it. Forty-eight functions, every one with a runnable
example; the estimators are checked against the **survival** package; the
example data are synthetic, plus one de-identified fleet derived from a real
warranty population (new ids, half the vehicles, shifted dates, no ticket
numbers or cities). Nothing in the box names a real fleet.

## Install

```r
# install.packages("remotes")
remotes::install_github("nemirsky/fieldRel", build_vignettes = TRUE)
library(fieldRel)
vignette("getting-started")
```

Pure R, no compiler needed. Documentation site: <https://nemirsky.github.io/fieldRel/>.

## Why

The same four steps — claims and a roster to one row per part, the Nevada
chart, a Weibull fit that respects the parts still running, the forecast —
take sixty-odd lines of base R and `survival` that stop short of the
interesting questions, or nine lines that keep going:

```r
iv  <- build_intervals(claims, fleet, asof = "2026-06-30")        # + a QA block: cancelled, merged, imputed, overlaps
nv  <- nevada_chart(iv); plot(nv, value = "rate", margins = TRUE); chart_signature(nv)   # age, calendar or cohort?
fit <- fit_weibull(iv); weibull_plot(fit); explain(fit)           # censored MLE, bounds, B-lives, in words
seas <- estimate_seasonality(fit, iv)
fc  <- forecast_returns(fit, at_risk(iv), horizon = 12, seasonality = seas)
backtest_forecast(iv, asof = "2025-06-30", horizon = 12)         # would the recipe have worked last year?
```

[`showcase/with_and_without.qmd`](showcase/with_and_without.qmd) runs both
versions side by side on the packaged data and tallies the lines.

## A case study

The package was written for a real question: a high-voltage cabin heater in a
fleet of 58,840 electric delivery vans that failed almost only in summer and
almost only in humid places. A censored Weibull fit (β ≈ 1.4, the same shape in
every climate zone, a characteristic life ten times shorter in the humid
tropics than on the Pacific coast), a Nevada chart that lit up in columns, a
climate-zone map, a seasonal forecast frozen before the summer of 2026 and
the backtest that showed that summer arriving 71 % below it after a redesign
— every figure is one or two calls to the package.

<p align="center">
<img src="man/figures/README-map.png" width="48%" alt="Köppen-Geiger climate zones of the contiguous United States coloured by the share of heaters failed within two years" />
<img src="man/figures/README-backtest.png" width="48%" alt="Frozen-model backtest: forecast against actual claims per 1,000 vans, September 2025 to September 2026" />
</p>

## The workflow

```r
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

Column names are arguments (`build_intervals(..., vin = "vehicle_id", created = "opened_at")`),
and `read_claims_file()` / `guess_columns()` map a CSV or Excel export onto them.

## What is here

| Area | Functions |
|---|---|
| Getting data in | `build_intervals()`, `as_intervals()`, `censor_at()`, `summary()`; `read_claims_file()`, `guess_columns()`, `rename_columns()`, `check_claims()`; `add_usage()` |
| Charts | `nevada_chart()`, `cohort_chart()` (calendar / age / usage axes, exposure, margins, first events), `as_lifedata()`, `read_nevada()`, `write_chart()`, `chart_signature()` |
| Weibull | `fit_weibull()` (MLE; exact, right-, left-, interval-censored, truncated, weighted; Weibayes; `by =`), `predict()`, `quantile()`, `b_life()`, `confint()`, `lr_confint()`, `compare_fits()`, `fit_weibull_bayes()`, `beta_class()` |
| Nonparametric | `kaplan_meier()`, `km_at()`, `nelson_aalen()`, `hazard_table()`, `hazard_plot()`, `median_ranks()`, `rank_regression()` |
| Plots | `weibull_plot()`, `reliability_plot()`, `censoring_plot()`, `plot()` for charts, fits, ranks, forecasts, MCFs, rate tables |
| Forecast | `at_risk()`, `forecast_returns()` (seasonality, deliveries, renewals, hazard multipliers, warranty in days / usage / whichever first, cost, bands), `forecast_by()`, `estimate_seasonality()`, `exposure_table()`, `claims_by_month()`, `backtest_forecast()`, `warranty_reserve()` |
| Repeat claims | `mcf()`, `mcf_at()`, `mcf_compare()` |
| Tables and words | `rate_table()`, `explain()`, `glossary()` |
| Report and app | `field_report()`, `report_template()`, `field_app()` |
| Data | `simulate_fleet()`; `camera_claims` / `camera_fleet` (the raw pair), `camera_intervals`, `camera_nevada`, `infant_intervals`, `cleanpoint_intervals`, `badlot_intervals`, `wearout_intervals`, `usage_intervals`, `bench_test`, `scenario_truth`; `heater_claims` / `heater_fleet` / `heater_intervals` (real-shaped, de-identified) |

## Validation

`vignette("validation")` and the test suite check the estimators against the
**survival** package (`fit_weibull()` on right- and interval-censored data vs
`survreg()`, `kaplan_meier()` / `nelson_aalen()` vs `survfit()`, `mcf()` vs
`survfit()` on counting-process data), median ranks and rank regression
against the textbook formulas, the forecast engine against a closed form and
a brute-force simulation, and every fit against the parameters that generated
the data.

## Background

The Nevada-chart-to-life-data conversion and the conditional returns forecast
follow the warranty-analysis literature (Kalbfleisch, Lawless & Robinson 1991;
Meeker & Escobar 1998) and what commercial tools such as JMP's Reliability
Forecast and Weibull++'s warranty folio do; fieldRel is an open-source R
implementation of that workflow end to end.

## Authors

Nicholas Nemirsky (author, maintainer) and [J. Edward Swan II](https://ed-swan.github.io), Mississippi State
University (author). MIT licence; cite with `citation("fieldRel")`.
