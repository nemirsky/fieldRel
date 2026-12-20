# Hazard by age bin, with the Weibull hazard over it

The bathtub curve read from the data: failures divided by the time at
risk in each age bin, as points, with the fitted Weibull hazard as a
line. A single Weibull is monotone, so an early-life mode shows as
points falling away above the line at the start, and a plateau as points
flat where the line keeps rising.

## Usage

``` r
hazard_table(
  x,
  bins = 10,
  time = "runtime_days",
  event = "failed",
  event_value = 1,
  conf_level = 0.9
)

hazard_plot(
  x,
  fit = NULL,
  bins = 10,
  time = "runtime_days",
  event = "failed",
  event_value = 1,
  conf_level = 0.9,
  unit = NULL
)
```

## Arguments

- x:

  An `fr_intervals` table / data frame, or `fr_lifedata`.

- bins:

  Number of equal-count age bins.

- time, event, event_value:

  Columns for data frames.

- conf_level:

  Confidence level.

- fit:

  Optional `weibull_fit` to draw over the points.

- unit:

  Time unit label.

## Value

`hazard_table()`: a data frame with `bin_start`, `bin_end`, `failures`,
`exposure`, `hazard`, `lower`, `upper`. `hazard_plot()`: a ggplot.

## Examples

``` r
hazard_table(infant_intervals, bins = 8)
#>   bin_start bin_end failures  exposure       hazard        lower        upper
#> 1       0.0   202.0      522 1643165.0 0.0003176796 0.0002951600 0.0003415216
#> 2     202.0   281.0      115  556329.0 0.0002067122 0.0001760603 0.0002413422
#> 3     281.0   368.0       93  517464.0 0.0001797226 0.0001502058 0.0002135326
#> 4     368.0   461.0       91  453022.0 0.0002008732 0.0001675367 0.0002391156
#> 5     461.0   561.5       77  379185.5 0.0002030668 0.0001665594 0.0002454547
#> 6     561.5   690.0       78  343660.5 0.0002269682 0.0001864147 0.0002740083
#> 7     690.0   856.5       67  264598.0 0.0002532143 0.0002045680 0.0003103126
#> 8     856.5  1095.0       40  122613.0 0.0003262297 0.0002462687 0.0004246643
hazard_plot(infant_intervals, fit_weibull(infant_intervals), bins = 10)
```
