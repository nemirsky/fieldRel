# Adopt an intervals table built elsewhere

When the cascade has already been run (in SQL, or by another tool), this
attaches the class and attributes the rest of the package expects. The
table needs the vehicle id, the in-service date, the interval start and
end dates and the failure flag; `runtime_days`, `censor` and
`event_number` are filled in when missing.

## Usage

``` r
as_intervals(
  x,
  asof = NULL,
  vin = "vin",
  in_service = "in_service",
  start = "interval_start",
  end = "interval_end",
  failed = "failed",
  warranty_days = NULL
)
```

## Arguments

- x:

  A data frame, one row per part interval.

- asof:

  The as-of date; defaults to the latest interval end.

- vin, in_service, start, end, failed:

  Column names.

- warranty_days:

  Optional warranty length, stored as an attribute.

## Value

An `fr_intervals` table.

## Examples

``` r
raw <- as.data.frame(camera_intervals)[, c("vin", "in_service", "interval_start",
                                            "interval_end", "failed")]
iv <- as_intervals(raw, asof = "2026-06-30")
summary(iv)
#> intervals as of 2026-06-30
#>   intervals: 10,899 (1,122 failures, 9,777 censored = 90%); events 1..6+: 9,793 / 1,029 / 70 / 5 / 2 / 0
#>   max runtime 1,276 days; overlapping intervals within a vehicle: 0
```
