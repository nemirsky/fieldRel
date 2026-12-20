# Forecast returns by population: supplier, site, software ...

Runs
[`forecast_returns()`](https://nemirsky.github.io/fieldRel/reference/forecast_returns.md)
once per population of the at-risk table with that population's own fit
and stacks the results: expected returns per month and population with
bands, plus a total whose band comes from adding the simulated paths.
The view a one-fleet forecast hides: a supplier that is a small share of
the fleet but most of next summer's claims.

## Usage

``` r
forecast_by(fit, at_risk, ...)
```

## Arguments

- fit:

  A `weibull_fits` / named list keyed by population (one fit for
  everybody also works).

- at_risk:

  From `at_risk(x, population = "supplier")`.

- ...:

  Passed to
  [`forecast_returns()`](https://nemirsky.github.io/fieldRel/reference/forecast_returns.md)
  (`horizon`, `seasonality`, `future_production` with a `population`
  column, `warranty_days`, `n_sims`, `seed` ...).

## Value

A data frame of class `returns_by` with `population`, `month`, `label`,
`at_risk_start`, `expected`, `lower`, `upper`, `cumulative`, and the
total as population `"total"`; attribute `forecasts` holds the
individual forecasts.

## Examples

``` r
fits <- fit_weibull(camera_intervals, by = "supplier")
ar <- at_risk(camera_intervals, population = "supplier")
fb <- forecast_by(fits, ar, horizon = 12, n_sims = 50, seed = 1)
fb
#> <returns by population> 3 populations, 12 months from 2026-07, as of 2026-06-30
#> expected over the horizon:
#>  population expected share
#>          S1    304.8   41%
#>          S2    282.5   38%
#>          S3    160.2   21%
#> fleet total by month:
#>    label at_risk_start expected lower upper cumulative
#>  2026-07          9777     60.4  55.5  66.1       60.4
#>  2026-08          9777     61.0  56.1  66.9      121.4
#>  2026-09          9777     59.7  54.7  65.5      181.1
#>  2026-10          9777     62.2  56.9  68.4      243.4
#>  2026-11          9777     60.8  55.4  66.9      304.2
#>  2026-12          9777     63.4  57.6  69.8      367.5
#>  2027-01          9777     63.9  57.9  70.5      431.4
#>  2027-02          9777     58.2  52.6  64.3      489.6
#>  2027-03          9777     64.8  58.5  71.8      554.4
#>  2027-04          9777     63.2  56.8  70.0      617.6
#>  2027-05          9777     65.8  59.0  73.0      683.4
#>  2027-06          9777     64.1  57.4  71.2      747.5
plot(fb)
```
