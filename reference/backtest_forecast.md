# Backtest the forecast from an earlier as-of date

Rewinds the table to `asof` with
[`censor_at()`](https://nemirsky.github.io/fieldRel/reference/censor_at.md),
refits, estimates seasonality from the rewound data only, feeds in the
vehicles that really entered service afterwards as the delivery plan,
forecasts `horizon` months and compares with what happened. Without
parameter draws (`n_sims = 0`) the band is a Poisson count band around
the expectation.

## Usage

``` r
backtest_forecast(
  x,
  asof,
  horizon = 12,
  seasonality = TRUE,
  future_production = c("actual", "none"),
  ...
)
```

## Arguments

- x:

  An `fr_intervals` table (as of today).

- asof:

  The earlier date to forecast from.

- horizon:

  Months to forecast.

- seasonality:

  `TRUE` to estimate from the rewound data, `FALSE` for none, or a
  `seasonality` object / 12-vector to impose.

- future_production:

  `"actual"` (the vehicles that really arrived) or `"none"`.

- ...:

  Passed to
  [`forecast_returns()`](https://nemirsky.github.io/fieldRel/reference/forecast_returns.md)
  (`renewals`, `warranty_days`, `n_sims` ...).

## Value

A `returns_backtest` (also a `returns_forecast`) with `actual`,
`units_in_service`, `expected_per_1000`, `actual_per_1000`, the band,
and attributes `mape`, `cumulative_error`, `backtest_fit`.

## Examples

``` r
bt <- backtest_forecast(camera_intervals, asof = "2025-06-30", horizon = 12, n_sims = 0)
bt
#> <returns backtest> forecast from 2025-06-30, 12 months; fit as of then: beta 1.274, eta 4,524
#>    label at_risk_start expected lower upper actual units_in_service
#>  2025-07          9767     65.5  52.2  78.8     89             9793
#>  2025-08          9767     91.1  75.4 106.8    133             9793
#>  2025-09          9767    115.4  97.7 133.1    109             9793
#>  2025-10          9767     73.0  59.0  87.1     99             9793
#>  2025-11          9767     30.0  21.0  39.0     47             9793
#>  2025-12          9767     30.8  21.6  39.9     25             9793
#>  2026-01          9767     18.1  11.1  25.2     22             9793
#>  2026-02          9767     11.9   6.2  17.5     17             9793
#>  2026-03          9767     12.3   6.5  18.0     23             9793
#>  2026-04          9767     32.0  22.7  41.4     27             9793
#>  2026-05          9767     47.2  35.9  58.5     64             9793
#>  2026-06          9767     61.5  48.6  74.4     76             9793
#>  expected_per_1000 actual_per_1000
#>                6.7             9.1
#>                9.3            13.6
#>               11.8            11.1
#>                7.5            10.1
#>                3.1             4.8
#>                3.1             2.6
#>                1.9             2.2
#>                1.2             1.7
#>                1.3             2.3
#>                3.3             2.8
#>                4.8             6.5
#>                6.3             7.8
#> months with actuals: 12; expected 589 vs actual 731 (-19%); mean abs. monthly error 26%; band: Poisson count band, expected +/- 1.645 sqrt(expected)
plot(bt, per_1000 = TRUE)
```
