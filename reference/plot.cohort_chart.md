# Heat map of a cohort chart

Rows are cohorts (oldest at the top), columns the chart's axis; colour
and optional labels show claim counts, claims per 1,000 units at risk,
or the cumulative per-1,000 along the row. `margins = TRUE` adds the
units, claims and claims per 1,000 of every row and the claim total of
every column.

## Usage

``` r
# S3 method for class 'cohort_chart'
plot(
  x,
  value = c("count", "rate", "cumulative"),
  margins = FALSE,
  label = FALSE,
  title = NULL,
  subtitle = NULL,
  max_labels = 24,
  ...
)
```

## Arguments

- x:

  A `cohort_chart` / `nevada_chart`.

- value:

  `"count"`, `"rate"` or `"cumulative"`.

- margins:

  Draw the row and column totals.

- label:

  Write the value in every cell.

- title, subtitle:

  Plot titles (defaults describe the chart).

- max_labels:

  At most this many axis labels per side (the rest are thinned).

- ...:

  Ignored.

## Value

A ggplot object.
