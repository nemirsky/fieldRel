# Claims by cohort against calendar time, age in service or usage

The generalisation of the Nevada chart. Rows are deployment cohorts
(`cohort_col` binned by week, month, quarter, year or custom `breaks`);
columns are one of three axes:

- `"calendar"`:

  Calendar periods of the claim date: the **Nevada chart**. A calendar
  effect (a season, a software release, a campaign) runs straight down a
  column; age runs along the diagonals.

- `"age"`:

  Months in service at the claim: the warranty triangle with the age
  diagonal straightened into columns. Each cell's denominator is the
  cohort's **exposure**, the vehicles observed long enough to have
  reached that age, so young cohorts compare fairly with old ones;
  `cumulative` along a row is the cumulative claims per thousand.

- `"usage"`:

  Bins of a cumulative usage variable at the claim (miles, hours;
  `usage_col`, a `*_cum` column from
  [`add_usage()`](https://nemirsky.github.io/fieldRel/reference/add_usage.md)),
  with exposure = vehicles whose usage has reached the bin.

A production effect (a bad lot) runs along a row on any axis; use
`cohort_col = "build_date"` to make the rows build cohorts.

## Usage

``` r
cohort_chart(
  x,
  axis = c("calendar", "age", "usage"),
  by = c("month", "quarter", "year", "week"),
  breaks = NULL,
  period_by = NULL,
  bin = NULL,
  bin_breaks = NULL,
  usage_col = NULL,
  events = c("all", "first"),
  asof = attr(x, "asof"),
  from = NULL,
  to = NULL,
  cohort_col = "in_service",
  event_col = "interval_end",
  failed_col = "failed"
)
```

## Arguments

- x:

  An `fr_intervals` table.

- axis:

  `"calendar"`, `"age"` or `"usage"`.

- by:

  Cohort granularity: `"month"`, `"quarter"`, `"year"` or `"week"`.

- breaks:

  Optional custom cohort boundaries (dates); overrides `by`.

- period_by:

  Calendar axis: width of the columns (default: same as `by`).

- bin:

  Age axis: bin width in months (default 1). Usage axis: bin width in
  the usage unit (default: a round tenth of the maximum).

- bin_breaks:

  Explicit, possibly unequal bin boundaries for the age or usage axis,
  e.g. `c(0, 1, 3, 6, 12, 24, 36)`; claims beyond the last boundary are
  dropped and counted.

- usage_col:

  Usage axis: the cumulative usage column (`"miles_cum"`).

- events:

  `"all"` claims (repeat claims included: the warranty view) or
  `"first"` claims only (vehicles leave the exposure once they have
  claimed, which is what a first-failure Weibull assumes).

- asof:

  As-of date; defaults to the table's attribute.

- from, to:

  Calendar axis: first and last period to show (any date in them).

- cohort_col, event_col, failed_col:

  Column names for the cohort date, the claim date and the failure flag.

## Value

A `cohort_chart` (also `nevada_chart` on the calendar axis) with
`counts` (claims, cohorts x columns), `exposure` (the denominator of
each cell), `fleet` (units per cohort), `cohort_start`/`cohort_end`, and
either `period_start`/`period_end` or `bin_start`/`bin_end`, plus
`asof`, `axis`, `events`. Methods: `print`, `summary`, `as.data.frame`,
`plot`,
[`as_lifedata()`](https://nemirsky.github.io/fieldRel/reference/as_lifedata.md),
[`fit_weibull()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull.md),
[`chart_signature()`](https://nemirsky.github.io/fieldRel/reference/chart_signature.md),
[`write_chart()`](https://nemirsky.github.io/fieldRel/reference/write_chart.md).

## Examples

``` r
nv <- nevada_chart(camera_intervals)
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
plot(nv, margins = TRUE)

lc <- cohort_chart(camera_intervals, axis = "age", by = "quarter", bin = 3)
plot(lc, value = "cumulative")

lot <- cohort_chart(badlot_intervals, axis = "age", cohort_col = "build_date", bin = 3)
plot(lot, margins = TRUE)
```
