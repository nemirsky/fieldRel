# Claims per 1,000 vehicles at given ages, by group

For each group and each age in months: the vehicles, how many were
observed to that age, the first-claim share at that age from the
Kaplan-Meier curve (per 1,000, with bounds) and the all-claims rate from
the mean cumulative function (repeat claims included, per 1,000). Ages
are on the vehicle clock (from the in-service date).

## Usage

``` r
rate_table(
  x,
  at = c(12, 24),
  by = NULL,
  conf_level = 0.9,
  asof = attr(x, "asof")
)
```

## Arguments

- x:

  An `fr_intervals` table.

- at:

  Ages in months.

- by:

  Grouping column(s), or `NULL` for the whole fleet.

- conf_level:

  Confidence level for the first-claim bounds.

- asof:

  As-of date (default: the table's).

## Value

A data frame of class `rate_table`: the `by` columns, `at`, `units`,
`exposed`, `claims_first`, `claims_all`, `first_per_1000`, `lower`,
`upper`, `all_per_1000`; with a
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) method.

## Examples

``` r
rate_table(camera_intervals, at = c(12, 24), by = "supplier")
#> <rate table> claims per 1,000 vehicles at 12, 24 months by supplier, as of 2026-06-30; 90% bounds on the first-claim rate
#>  supplier at units exposed claims_first claims_all first_per_1000 lower upper
#>        S1 12  4444    4439          179        183           40.3  35.7  45.4
#>        S1 24  4444    1813          373        388          104.0  95.6 113.2
#>        S2 12  2920    2914          175        183           59.9  53.1  67.6
#>        S2 24  2920    1189          342        373          140.3 128.7 152.9
#>        S3 12  2429    2425           92         94           37.9  32.0  44.8
#>        S3 24  2429    1008          207        219          106.8  95.2 119.6
#>  all_per_1000
#>          41.2
#>         108.9
#>          62.7
#>         154.9
#>          38.7
#>         113.8
plot(rate_table(camera_intervals, at = 24, by = "climate"))
```
