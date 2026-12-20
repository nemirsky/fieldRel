# Write a cohort chart to CSV or Excel

Write a cohort chart to CSV or Excel

## Usage

``` r
write_chart(x, file, value = c("count", "rate", "cumulative"))
```

## Arguments

- x:

  A `cohort_chart`.

- file:

  Path ending in `.csv` or `.xlsx` (Excel needs **openxlsx**; the cells
  get a colour scale).

- value:

  `"count"`, `"rate"` or `"cumulative"`.

## Value

The file path, invisibly.
