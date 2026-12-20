# Reliability or unreliability curves

`F(t)` or `S(t)` against age on linear axes, with bands, for one fit or
several.

## Usage

``` r
reliability_plot(
  x,
  type = c("F", "S"),
  t_max = NULL,
  conf_level = 0.9,
  facet = FALSE,
  ...
)
```

## Arguments

- x:

  A `weibull_fit` or `weibull_fits`.

- type:

  `"F"` (fraction failed) or `"S"` (surviving).

- t_max:

  Age to draw to (default: the longest observed age).

- conf_level:

  Band level; `NULL` for none.

- facet:

  One panel per group.

- ...:

  Ignored.

## Value

A ggplot object.

## Examples

``` r
reliability_plot(fit_weibull(camera_intervals, by = "climate"))
```
