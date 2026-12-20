# One row per part, most of them still running

Timelines for a handful of vehicles from an intervals table: one bar per
part interval (the original part, then each replacement), a cross where
a part failed, an open circle where it was still running at the as-of
date. The picture behind the word "censored": the rows that end today
with the part still working are evidence of survival, not missing data.
By default it picks the vehicles with the most claims plus a few with
none.

## Usage

``` r
censoring_plot(
  x,
  vins = NULL,
  n = 6,
  clock = c("calendar", "age"),
  asof = attr(x, "asof")
)
```

## Arguments

- x:

  An `fr_intervals` table.

- vins:

  Vehicles to draw (default: `n` chosen as above).

- n:

  How many vehicles when `vins` is `NULL`.

- clock:

  `"calendar"` (dates on the x axis) or `"age"` (days since in service).

- asof:

  As-of date.

## Value

A ggplot object.

## Examples

``` r
censoring_plot(camera_intervals)

censoring_plot(camera_intervals, clock = "age", n = 8)
```
