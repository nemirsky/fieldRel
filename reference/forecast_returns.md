# Forecast warranty returns month by month

The conditional reliability forecast. For every group of surviving units
of age *a*, the expected returns in a month of length *L* are
`n * (1 - exp(-k * (H(a + L) - H(a))))`, where `H` is the fitted Weibull
cumulative hazard and `k` multiplies the hazard for calendar seasonality
and countermeasure effectiveness. Survivors age and shrink; with
`renewals` every expected return puts a new part at age zero back into
the population; planned deliveries enter mid-month and start their own
clocks; a warranty window stops claims at its edge, in days, in usage,
or at whichever a unit reaches first; parameter uncertainty is
propagated by sampling the fit's `(log beta, log eta)` from its
covariance.

## Usage

``` r
forecast_returns(
  fit,
  at_risk,
  horizon = 12,
  asof = attr(at_risk, "asof"),
  seasonality = NULL,
  future_production = NULL,
  renewals = TRUE,
  hazard_mult = 1,
  renewal_hazard_mult = 1,
  warranty_days = NULL,
  warranty_usage = NULL,
  cost_per_repair = NULL,
  n_sims = 200,
  conf_level = 0.9,
  poisson = FALSE,
  seed = NULL
)
```

## Arguments

- fit:

  A `weibull_fit` (or `weibull_bayes`), or a named list / `weibull_fits`
  keyed by the `population` values in `at_risk` (clean-point
  populations, suppliers ...).

- at_risk:

  From
  [`at_risk()`](https://nemirsky.github.io/fieldRel/reference/at_risk.md).

- horizon:

  Periods to forecast. Periods are calendar months; when `asof` is not a
  month end the first period is the rest of that month.

- asof:

  As-of date (default: from `at_risk`).

- seasonality:

  `NULL`, a `seasonality` object from
  [`estimate_seasonality()`](https://nemirsky.github.io/fieldRel/reference/estimate_seasonality.md),
  or 12 hazard multipliers (January first).

- future_production:

  Optional deliveries still to come: a data frame with `month`
  (`"2026-07"` or a date), `units` and optionally `population`,
  `hazard_mult`, `rate`, `usage_rate`.

- renewals:

  Replaced parts re-enter at age zero and can fail again.

- hazard_mult:

  Multiplier on the hazard of the existing units: one number, or a named
  vector by population (a clean point: `c(pre = 1, post = 0.2)`).

- renewal_hazard_mult:

  Multiplier for the replacement parts (a redesigned service part
  believed 90 % effective: `0.1`).

- warranty_days, warranty_usage:

  Warranty limits. Both together mean "whichever comes first" per unit,
  which needs the units' usage per day (`at_risk(x, usage_rate = )`, or
  the rate on a usage clock).

- cost_per_repair:

  Optional cost per return: adds `expected_cost`.

- n_sims:

  Parameter draws for the band (0 for none).

- conf_level:

  Band level.

- poisson:

  Add Poisson count noise to the simulated paths.

- seed:

  Random seed for the draws.

## Value

A data frame of class `returns_forecast`: `month` (first of the month),
`from` (first day forecast), `label`, `days`, `at_risk_start`,
`expected`, `from_existing`, `from_future`, `from_renewals`,
`cumulative`, and with `n_sims > 0` `lower`, `upper`, `cum_lower`,
`cum_upper`. Methods: `print`, `plot`,
[`explain()`](https://nemirsky.github.io/fieldRel/reference/explain.md).

## See also

[`forecast_by()`](https://nemirsky.github.io/fieldRel/reference/forecast_by.md),
[`backtest_forecast()`](https://nemirsky.github.io/fieldRel/reference/backtest_forecast.md),
[`warranty_reserve()`](https://nemirsky.github.io/fieldRel/reference/warranty_reserve.md)

## Examples

``` r
fit <- fit_weibull(camera_intervals)
ar <- at_risk(camera_intervals)
seas <- estimate_seasonality(fit, camera_intervals)
plan <- data.frame(month = c("2026-07", "2026-08", "2026-09"), units = c(400, 400, 300))
fc <- forecast_returns(fit, ar, horizon = 12, seasonality = seas, future_production = plan,
                       n_sims = 100, seed = 1)
fc
#> <returns forecast> 12 months from 2026-07, 9,777 units at risk, seasonal, renewals, 1,100 future units
#>    label at_risk_start expected lower upper cumulative
#>  2026-07          9777    102.0  96.3 109.1      102.0
#>  2026-08         10177    147.7 139.4 157.7      249.8
#>  2026-09         10577    138.9 131.2 148.2      388.7
#>  2026-10         10877    111.0 104.9 118.4      499.8
#>  2026-11         10877     49.8  47.1  53.2      549.6
#>  2026-12         10877     33.8  31.9  36.1      583.4
#>  2027-01         10877     24.9  23.5  26.6      608.3
#>  2027-02         10877     17.9  16.9  19.1      626.1
#>  2027-03         10877     21.8  20.5  23.3      647.9
#>  2027-04         10877     35.6  33.6  38.2      683.5
#>  2027-05         10877     66.7  63.0  71.7      750.3
#>  2027-06         10877     82.3  77.7  88.5      832.6
#> total expected over the horizon: 832.6  (90% band 787 to 890)
plot(fc, history = claims_by_month(camera_intervals))

# a redesigned service part believed 90 % effective
forecast_returns(fit, ar, horizon = 12, seasonality = seas, renewal_hazard_mult = 0.1,
                 n_sims = 0)
#> <returns forecast> 12 months from 2026-07, 9,777 units at risk, seasonal, renewals
#>    label at_risk_start expected cumulative
#>  2026-07          9777    101.4      101.4
#>  2026-08          9777    143.7      245.2
#>  2026-09          9777    131.7      376.9
#>  2026-10          9777    103.1      480.0
#>  2026-11          9777     45.7      525.7
#>  2026-12          9777     30.7      556.4
#>  2027-01          9777     22.5      578.8
#>  2027-02          9777     16.1      594.9
#>  2027-03          9777     19.5      614.4
#>  2027-04          9777     31.7      646.1
#>  2027-05          9777     59.2      705.3
#>  2027-06          9777     72.7      778.0
#> total expected over the horizon: 778
```
