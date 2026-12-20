# Life data from intervals, a chart or a plain data frame

Every fitting function works on life data: rows with `lower`, `upper`,
`weight`, `trunc` and `type` (`"exact"`, `"right"`, `"interval"`,
`"left"`). An intervals table gives exact failure times and
right-censored survivors on the part clock (`time = "runtime_days"`, or
a usage column from
[`add_usage()`](https://nemirsky.github.io/fieldRel/reference/add_usage.md)).
A Nevada chart gives interval-censored failures (the part entered
service somewhere in its cohort period and failed somewhere in the claim
period), right-censored survivors at their current age, and left
truncation for cohorts deployed before the chart's first column.

## Usage

``` r
# S3 method for class 'cohort_chart'
as_lifedata(x, returns_leave = TRUE, ...)

as_lifedata(x, ...)

# S3 method for class 'data.frame'
as_lifedata(
  x,
  time = "runtime_days",
  event = "failed",
  event_value = 1,
  unit = if (time == "runtime_days") "days" else time,
  ...
)

# S3 method for class 'fr_lifedata'
as_lifedata(x, ...)
```

## Arguments

- x:

  An `fr_intervals` table / data frame, or a `nevada_chart`.

- returns_leave:

  Nevada charts: claimed units leave the cohort's survivors (`TRUE`,
  right for a first-events chart and a close approximation otherwise).

- ...:

  Passed to methods.

- time, event, event_value:

  Column names for the time and the failure flag, and the value that
  means "failed".

- unit:

  Label of the time unit.

## Value

A data frame of class `fr_lifedata` with attribute `unit`.

## Examples

``` r
ld <- as_lifedata(camera_intervals)
ld
#> <life data> 10,899 rows: 1,122 failures (1,122 exact, 0 interval, 0 left-censored), 9,777 suspensions; unit days
#>   lower upper weight trunc  type
#> 1   654   654      1     0 exact
#> 2   607   Inf      1     0 right
#> 3  1252   Inf      1     0 right
#> 4  1263   Inf      1     0 right
#> 5  1246   Inf      1     0 right
#> 6  1254   Inf      1     0 right
#> # ... 10,893 more rows
as_lifedata(camera_nevada)
#> <life data> 515 rows: 1,122 failures (0 exact, 1,118 interval, 4 left-censored), 8,671 suspensions; unit days; 85 rows left-truncated
#>   lower upper weight trunc     type  cohort
#> 1   107   136      1   107 interval 2023-02
#> 2    47    76      1    47 interval 2023-04
#> 3   107   137      2    77 interval 2023-03
#> 4    77   107      1    47 interval 2023-04
#> 5    16    46      1     0 interval 2023-06
#> 6   168   198      2   107 interval 2023-02
#> # ... 509 more rows
```
