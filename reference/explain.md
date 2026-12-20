# Explain a result in plain English

A paragraph that reads a fitted Weibull, a returns forecast or a Nevada
chart the way an experienced engineer would say it in a meeting: what
the shape means, how much of the fleet will have failed by when, how
firm the numbers are, what the forecast assumes.

## Usage

``` r
explain(x, ...)
```

## Arguments

- x:

  A `weibull_fit`, `returns_forecast` or `nevada_chart`.

- ...:

  Ignored.

## Value

The text, invisibly; it is printed.

## Examples

``` r
fit <- fit_weibull(camera_intervals)
explain(fit)
#> The fitted Weibull has shape beta = 1.27 (early wear-out) and characteristic life eta =
#> 3,890 days, the age by which 63.2% of a population like this one would have failed if
#> nothing else intervened. Beta above one means the chance of failing rises slowly with
#> age: a mild wear or degradation mechanism. Expected cumulative failures: 4.8% by 1 year,
#> 11.3% by 2 years, 18.1% by 3 years. The B10 life, the age by which one unit in ten has
#> failed, is 662 days. There are enough failures that the bounds are tight; the question is
#> whether one Weibull is the right model (weibull_plot(), hazard_plot()). Based on 1,122
#> failures and 9,777 units still running.
explain(forecast_returns(fit, at_risk(camera_intervals), horizon = 6, n_sims = 0))
#> Starting from 9,777 units at risk as of 2026-06-30, the model expects 367 claims over the
#> next 6 months (2026-07 to 2026-12), peaking in 2026-12 with 63. Each surviving unit
#> contributes the probability of failing in a month given that it has lasted to its current
#> age, and replaced parts can fail again. This is a conditional forecast: it assumes the
#> fitted hazard keeps holding and nothing changes in the field.
explain(camera_nevada)
#> A Nevada chart: each row is a cohort of vehicles that entered service in the same month
#> (30 rows, 9,793 vehicles), each column a calendar month. A cell counts the claims that
#> cohort produced in that period, so a row reads as a life story and a column as what
#> happened to everyone at once. Diagonal streaks follow age (every cohort hits the same age
#> a period later than the one above it); a vertical stripe is a calendar effect that
#> touched every cohort in the same period, such as a season, a software release or a
#> campaign; a hot row is a cohort problem. The heaviest row per vehicle is 2023-04 (207.1
#> claims per 1,000 so far); the busiest column is 2025-08 with 133 claims.
#> chart_signature() reads it as a calendar signature: columns light up across cohorts
#> (season, release, campaign).
```
