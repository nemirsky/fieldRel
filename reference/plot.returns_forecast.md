# Plot a returns forecast or backtest

Bars for the claim history (when supplied), a line with a band for the
forecast, and red points for the actuals of a backtest.

## Usage

``` r
# S3 method for class 'returns_forecast'
plot(x, history = NULL, per_1000 = FALSE, min_units = 1000, ...)
```

## Arguments

- x:

  A `returns_forecast` or `returns_backtest`.

- history:

  Optional data frame with `month` and `claims`
  ([`claims_by_month()`](https://nemirsky.github.io/fieldRel/reference/claims_by_month.md)).

- per_1000:

  Backtests: draw claims per 1,000 vehicles in service, so a growing
  fleet does not look like a rising rate.

- min_units:

  For `per_1000`: months with fewer vehicles in service are not drawn.

- ...:

  Ignored.

## Value

A ggplot object.
