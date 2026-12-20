# Interactive explorer

A Shiny app on an intervals table: pick the chart axis (calendar, age or
usage), the cohort granularity and date, the cell value, a grouping
factor, the event filter and the age bin, and watch the cohort chart,
the Weibull probability plot with its still-running strip, the fit table
with B-lives, the forecast and the claims-per-1,000 table update
together. Needs the **shiny** package; runs until the window is closed.

## Usage

``` r
field_app(x, factors = NULL, ...)
```

## Arguments

- x:

  An `fr_intervals` table.

- factors:

  Candidate grouping columns (default: every character or factor column
  with 2 to 30 levels, apart from identifiers).

- ...:

  Passed to
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html) (e.g.
  `launch.browser = TRUE`).

## Value

What [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html)
returns.

## Examples

``` r
if (FALSE) { # \dontrun{
field_app(camera_intervals)
} # }
```
