# Warranty reserve: expected claims to the end of each vehicle's warranty

For every surviving part, the expected number of claims between now and
the vehicle's warranty expiry (days, or days and usage, whichever comes
first), summed by in-service cohort and priced.

## Usage

``` r
warranty_reserve(
  fit,
  x,
  warranty_days,
  warranty_usage = NULL,
  usage_cum = NULL,
  usage_rate = NULL,
  cost_per_repair = 1,
  by = c("month", "quarter", "year", "none"),
  renewals = TRUE,
  asof = attr(x, "asof")
)
```

## Arguments

- fit:

  A `weibull_fit`.

- x:

  An `fr_intervals` table.

- warranty_days:

  Warranty length in days.

- warranty_usage:

  Optional usage limit; needs `usage_cum` and `usage_rate` columns (from
  [`add_usage()`](https://nemirsky.github.io/fieldRel/reference/add_usage.md):
  `"miles_cum"`, `"miles_per_day"`).

- usage_cum, usage_rate:

  Column names for the cumulative usage at the as-of date and the usage
  per day.

- cost_per_repair:

  Cost of one return.

- by:

  Cohort rows: `"month"`, `"quarter"`, `"year"` or `"none"`.

- renewals:

  Count repeat claims (`TRUE`: expected claims = hazard increment) or
  first claims only.

- asof:

  As-of date.

## Value

A data frame of class `warranty_reserve`: `cohort`, `units`,
`in_warranty`, `mean_remaining_months`, `expected_claims`,
`expected_cost`; attribute `total`.

## Examples

``` r
fit <- fit_weibull(camera_intervals)
warranty_reserve(fit, camera_intervals, warranty_days = 1095, cost_per_repair = 850,
                 by = "quarter")
#> <warranty reserve> as of 2026-06-30, 1,095-day warranty: 9,777 surviving parts, 8,936 still in warranty
#>   cohort units in_warranty mean_remaining_months expected_claims expected_cost
#>  2023-Q1   397           0                   0.0             0.0             0
#>  2023-Q2   438           0                   0.0             0.0             0
#>  2023-Q3   523         517                   1.6             5.6          4736
#>  2023-Q4   668         668                   4.6            20.5         17463
#>  2024-Q1   880         880                   7.6            44.5         37829
#>  2024-Q2  1113        1113                  10.6            77.4         65777
#>  2024-Q3  1306        1306                  13.6           115.6         98255
#>  2024-Q4  1429        1429                  16.6           152.9        129960
#>  2025-Q1  1494        1494                  19.5           186.5        158534
#>  2025-Q2  1529        1529                  22.5           216.9        184326
#> expected claims to end of warranty: 819.9; cost 696,880 (repeat claims included)
```
