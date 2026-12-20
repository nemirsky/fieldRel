# The population at risk: surviving parts by age

Collapses the still-running intervals into groups of identical age (in
days or in a usage unit), optionally per population (supplier, site,
clean-point population ...) and with each group's usage per day, which
the forecast needs for a usage clock or a two-dimensional warranty.

## Usage

``` r
at_risk(x, ...)

# S3 method for class 'data.frame'
at_risk(
  x,
  asof = attr(x, "asof"),
  population = NULL,
  clock = "runtime_days",
  rate = NULL,
  usage_rate = NULL,
  ...
)

# S3 method for class 'cohort_chart'
at_risk(x, asof = x$asof, ...)
```

## Arguments

- x:

  An `fr_intervals` table, or a `nevada_chart` (survivors per cohort).

- ...:

  Ignored.

- asof:

  As-of date (default: the table's).

- population:

  Optional column naming the population of each unit.

- clock:

  `"runtime_days"` or a usage column from
  [`add_usage()`](https://nemirsky.github.io/fieldRel/reference/add_usage.md)
  (e.g. `"miles"`).

- rate:

  On a usage clock: the usage-per-day column (`"miles_per_day"`) or a
  number.

- usage_rate:

  On the day clock: the usage-per-day column, for a usage limit in
  [`forecast_returns()`](https://nemirsky.github.io/fieldRel/reference/forecast_returns.md)
  (`warranty_usage`).

## Value

A data frame of class `at_risk` with `age`, `n`, `population`, `rate`,
`usage_rate` and attributes `asof`, `clock`, `rate_default`,
`usage_rate_default`.

## Examples

``` r
ar <- at_risk(camera_intervals)
ar
#> <at risk> 9,777 units in 1181 age groups, as of 2026-06-30, clock runtime_days
#>   all: 9,777 units, age 1 to 1,276 (median 626)
at_risk(camera_intervals, population = "supplier")
#> <at risk> 9,777 units in 2923 age groups and 3 populations, as of 2026-06-30, clock runtime_days
#>   S1: 4,435 units, age 2 to 1,276 (median 629)
#>   S2: 2,917 units, age 2 to 1,276 (median 616)
#>   S3: 2,425 units, age 1 to 1,275 (median 636)
```
