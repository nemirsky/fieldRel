# Put a usage clock on every interval

Days are the default clock, but many parts age by use. Given either
cumulative **readings** (odometer at delivery, at each visit, at the
pull date: `vin`, `date`, value) or a **daily** table of usage per
vehicle-day (`vin`, `date`, value), this adds three columns per usage
variable to the intervals: the usage accumulated during the interval
(`miles`: the usage clock for `fit_weibull(x, time = "miles")`), the
vehicle's cumulative usage at the end of the interval (`miles_cum`, for
[`cohort_chart()`](https://nemirsky.github.io/fieldRel/reference/cohort_chart.md)
on the usage axis and the two-dimensional warranty) and the interval's
usage per day (`miles_per_day`, the rate
[`at_risk()`](https://nemirsky.github.io/fieldRel/reference/at_risk.md)
converts with).

## Usage

``` r
add_usage(
  x,
  usage,
  cols,
  source = c("readings", "daily"),
  vin = "vin",
  date = "date",
  extrapolate = c("rate", "flat")
)
```

## Arguments

- x:

  An `fr_intervals` table.

- usage:

  A data frame of readings or daily values.

- cols:

  Usage column(s) in `usage`, e.g. `"miles"`.

- source:

  `"readings"` (cumulative values at dates) or `"daily"` (usage per
  day).

- vin, date:

  Column names in `usage`.

- extrapolate:

  For readings: `"rate"` or `"flat"` beyond the last reading.

## Value

`x` with `<col>`, `<col>_cum` and `<col>_per_day` added; vehicles
without usage data get `NA`. Attribute `usage_cols` lists the variables.

## Details

Readings are interpolated linearly between dates; after the last reading
the value is extended at the vehicle's average rate
(`extrapolate = "rate"`) or held flat. A reading of 0 at the in-service
date is assumed when the first reading is later.

## Examples

``` r
sim <- simulate_fleet(600, beta = 2, eta = 60000, asof = "2026-06-30",
                      usage_rate = list(mean = 50, sd_log = 0.5), usage_driven = TRUE, seed = 3)
iv <- build_intervals(sim$claims, sim$fleet, asof = "2026-06-30", verbose = FALSE)
iv <- add_usage(iv, sim$readings, cols = "miles")
head(iv[, c("vin", "runtime_days", "failed", "miles", "miles_cum", "miles_per_day")])
#> Warning: argument is not numeric or logical: returning NA
#> <intervals> 6 rows, 5 vehicles, 1 failures, 0 censored (NA%), as of 2026-06-30
#>       vin runtime_days failed      miles miles_cum miles_per_day
#> 1 V000001         1121      0  37620.000     37620      33.55932
#> 2 V000002         1028      1  51347.000     51347      49.94844
#> 3 V000002           66      0   3296.333     54943      49.94444
#> 4 V000003         1114      0  25006.000     25006      22.44704
#> 5 V000004         1119      0  93892.000     93892      83.90706
#> 6 V000005         1122      0 141239.000    141239     125.88146
fit_weibull(iv, time = "miles", unit = "miles")
#> Weibull fit (MLE)
#>   beta = 1.607  (90%: 1.473 to 1.754)   early wear-out (1.1 < beta < 2)
#>   eta  = 65,572 miles  (90%: 59917 to 71761)
#>   MTTF = 58,766, B10 = 16,169, B50 = 52,202 miles
#>   176 failures, 598 suspensions; log-likelihood -2168.217
```
