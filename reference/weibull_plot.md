# Weibull probability plot

Age on a log axis, percent failed on the Weibull scale, so a Weibull
population is a straight line with slope `beta`. Points are the
nonparametric estimate (Kaplan-Meier by default, which is right for a
fleet with staggered entry; or median ranks, the hand-calculation
positions) and the line is the fit with its confidence band. A strip
above the plot shows the still-running units at their age today, so the
eye sees how much of the fleet has not failed yet. Several fits (from
`fit_weibull(by = )`) draw as several lines; `colour` and `facet` pick
which factor does what.

## Usage

``` r
weibull_plot(
  x,
  conf_level = 0.9,
  points = "km",
  point_bounds = FALSE,
  max_points = 60,
  t_range = NULL,
  colour = NULL,
  facet = NULL,
  censored = TRUE,
  title = "Weibull probability plot",
  ...
)
```

## Arguments

- x:

  A `weibull_fit`, `weibull_fits` or `weibull_bayes` object.

- conf_level:

  Band level; `NULL` for no band.

- points:

  `"km"`, `"ranks"` or `"none"` (`TRUE`/`FALSE` also work).

- point_bounds:

  Draw the points' own bounds (KM log-log, or 5-95 % ranks).

- max_points:

  Thin the points to about this many per group.

- t_range:

  Age range to draw the line over (default: the data).

- colour, facet:

  For multi-factor fits: which factor sets the colour and which the
  panels.

- censored:

  Draw the still-running strip.

- title:

  Plot title.

- ...:

  Ignored.

## Value

A ggplot object.

## Examples

``` r
weibull_plot(fit_weibull(camera_intervals))
#> Warning: NaNs produced

weibull_plot(fit_weibull(camera_intervals, by = "climate"))
#> Warning: NaNs produced

weibull_plot(fit_weibull(bench_test, time = "hours", unit = "hours"),
             points = "ranks", point_bounds = TRUE)
#> Warning: NaNs produced
```
