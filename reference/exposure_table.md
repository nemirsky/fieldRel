# Observed and expected claims by calendar month

For each complete calendar month in the history: the claims observed and
the claims the (non-seasonal) Weibull fit expected given who was at risk
and how old they were. The ratio is the raw material of
[`estimate_seasonality()`](https://nemirsky.github.io/fieldRel/reference/estimate_seasonality.md)
and a diagnostic on its own (a rising O/E in the latest months means the
fit is out of date).

## Usage

``` r
exposure_table(x, fit, asof = attr(x, "asof"))
```

## Arguments

- x:

  An `fr_intervals` table.

- fit:

  A `weibull_fit`.

- asof:

  As-of date; partial final months are dropped.

## Value

A data frame: `month`, `label`, `observed`, `expected`, `units_at_risk`,
`o_over_e`.

## Examples

``` r
tail(exposure_table(camera_intervals, fit_weibull(camera_intervals)))
#>         month   label observed expected units_at_risk  o_over_e
#> 37 2026-01-01 2026-01       22 55.50847          9810 0.3963359
#> 38 2026-02-01 2026-02       17 51.04450          9806 0.3330428
#> 39 2026-03-01 2026-03       23 57.40708          9808 0.4006474
#> 40 2026-04-01 2026-04       27 56.40738          9814 0.4786607
#> 41 2026-05-01 2026-05       64 58.99745          9844 1.0847926
#> 42 2026-06-01 2026-06       76 55.79366          9850 1.3621619
```
