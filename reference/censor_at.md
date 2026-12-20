# Rewind an intervals table to an earlier as-of date

What the table looked like on an earlier day: intervals that started
after `asof` are dropped, and intervals that ended after it (by failure
or censoring) are censored at it. Used by
[`backtest_forecast()`](https://nemirsky.github.io/fieldRel/reference/backtest_forecast.md)
and for "what did we know in August" questions.

## Usage

``` r
censor_at(x, asof)
```

## Arguments

- x:

  An `fr_intervals` table.

- asof:

  The earlier date.

## Value

An `fr_intervals` table with `asof` updated.

## Examples

``` r
early <- censor_at(camera_intervals, "2025-06-30")
c(now = sum(camera_intervals$failed), then = sum(early$failed))
#>  now then 
#> 1122  391 
```
