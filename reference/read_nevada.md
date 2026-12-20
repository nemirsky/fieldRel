# Read a Nevada chart from a wide table

The aggregate-only path: a CSV (or data frame) with one row per cohort,
a column of units and one column per calendar period of claims, as a
warranty system or a spreadsheet exports it. Cohort labels and period
headers are parsed as `2024-01`, `2024-Q1`, `2024` or `2024-W05`.

## Usage

``` r
read_nevada(x, cohort = 1, units = "units", asof = NULL, ...)
```

## Arguments

- x:

  A file path or a data frame.

- cohort, units:

  Names (or positions) of the cohort-label and units columns.

- asof:

  The as-of date (default: the end of the last period).

- ...:

  Passed to
  [`utils::read.csv()`](https://rdrr.io/r/utils/read.table.html).

## Value

A `nevada_chart`, ready for
[`fit_weibull()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull.md)
and [`plot()`](https://rdrr.io/r/graphics/plot.default.html).

## Examples

``` r
f <- system.file("extdata", "camera_nevada.csv", package = "fieldRel")
nv <- read_nevada(f)
nv
#> <Nevada chart> 30 month cohorts x 37 month periods, 9,793 vehicles, 1,122 claims (all claims), as of 2026-06-30
#>         units 2023-06 2023-07 2023-08 2023-09 2023-10 2023-11 2023-12 2024-01
#> 2023-01   129       0       0       0       0       2       0       1       0
#> 2023-02   132       1       0       2       1       0       0       0       0
#> 2023-03   136       0       2       0       2       1       0       0       0
#> 2023-04   140       1       1       1       0       0       0       0       0
#> 2023-05   146       0       0       0       1       2       1       0       0
#> 2023-06   153       0       1       0       0       1       0       0       0
#> 2023-07   162       0       0       0       0       1       0       1       0
#> 2023-08   174       0       0       0       1       0       1       1       0
#> 2023-09   187       0       0       0       0       2       0       0       0
#> 2023-10   203       0       0       0       0       0       0       0       0
#> 2023-11   222       0       0       0       0       0       0       0       0
#> 2025-06   513       0       0       0       0       0       0       0       0
#>         ...2024-02 2026-06
#> 2023-01          0       0
#> 2023-02          0       1
#> 2023-03          0       1
#> 2023-04          0       2
#> 2023-05          0       0
#> 2023-06          0       1
#> 2023-07          0       2
#> 2023-08          0       2
#> 2023-09          0       0
#> 2023-10          0       0
#> 2023-11          0       2
#> 2025-06          0       2
#> # ... 18 more cohorts
#>   (claim counts; as.data.frame() gives exposure and rates, plot() the heat map)
fit_weibull(nv)
#> Weibull fit (MLE) from a Nevada chart
#>   beta = 1.327  (90%: 1.268 to 1.389)   early wear-out (1.1 < beta < 2)
#>   eta  = 3,477 days  (90%: 3213 to 3762)
#>   MTTF = 3,198, B10 = 638, B50 = 2,638 days
#>   1,122 failures, 8,671 suspensions; log-likelihood -6996.098
```
