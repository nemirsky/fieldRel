# The Nevada chart

Deployment cohorts (rows) by calendar period of the claim (columns),
with the number of vehicles in each cohort. Age runs along the
diagonals, a calendar effect straight down a column, a bad cohort along
a row. This is
[`cohort_chart()`](https://nemirsky.github.io/fieldRel/reference/cohort_chart.md)
with `axis = "calendar"`.

## Usage

``` r
nevada_chart(
  x,
  by = c("month", "quarter", "year", "week"),
  period_by = NULL,
  ...
)
```

## Arguments

- x:

  An `fr_intervals` table.

- by:

  Cohort granularity: `"month"`, `"quarter"`, `"year"` or `"week"`.

- period_by:

  Calendar axis: width of the columns (default: same as `by`).

- ...:

  Passed to
  [`cohort_chart()`](https://nemirsky.github.io/fieldRel/reference/cohort_chart.md)
  (`from`, `to`, `events`, `cohort_col`, ...).

## Value

A `nevada_chart` (see
[`cohort_chart()`](https://nemirsky.github.io/fieldRel/reference/cohort_chart.md)).

## Examples

``` r
nv <- nevada_chart(camera_intervals, by = "quarter")
nv
#> <Nevada chart> 10 quarter cohorts x 13 quarter periods, 9,793 vehicles, 1,122 claims (all claims), as of 2026-06-30
#>         units 2023-Q2 2023-Q3 2023-Q4 2024-Q1 2024-Q2 2024-Q3 2024-Q4 2025-Q1
#> 2023-Q1   397       1       7       4       0       4      13       6       2
#> 2023-Q2   439       1       4       4       0       4      20       6       4
#> 2023-Q3   523       0       1       6       1       2      15       8       0
#> 2023-Q4   669       0       0       0       2       4      19       9       6
#> 2024-Q1   881       0       0       0       0       5      19      11       2
#> 2024-Q2  1115       0       0       0       0       2      32      13       2
#> 2024-Q3  1308       0       0       0       0       0      10      11       3
#> 2024-Q4  1431       0       0       0       0       0       0       3       7
#> 2025-Q1  1498       0       0       0       0       0       0       0       0
#> 2025-Q2  1532       0       0       0       0       0       0       0       0
#>         ...2025-Q2 2026-Q2
#> 2023-Q1          5       4
#> 2023-Q2          5       7
#> 2023-Q3          7      11
#> 2023-Q4         11      11
#> 2024-Q1         11      13
#> 2024-Q2         20      22
#> 2024-Q3         24      27
#> 2024-Q4         16      31
#> 2025-Q1         11      25
#> 2025-Q2          8      16
#>   (claim counts; as.data.frame() gives exposure and rates, plot() the heat map)
plot(nv, value = "rate", margins = TRUE)

fit_weibull(nv)                       # a Weibull from the chart alone
#> Weibull fit (MLE) from a Nevada chart
#>   beta = 1.326  (90%: 1.267 to 1.388)   early wear-out (1.1 < beta < 2)
#>   eta  = 3,492 days  (90%: 3224 to 3782)
#>   MTTF = 3,213, B10 = 640, B50 = 2,649 days
#>   1,122 failures, 8,671 suspensions; log-likelihood -5761.7873
```
