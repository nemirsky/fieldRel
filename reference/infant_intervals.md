# Early-life failures

One site, Weibull wear life (`beta = 1.6`, `eta = 3000`) plus a defect
mode (`beta = 0.5`, `eta = 120`) on 7 % of parts: the left side of the
bathtub. The hazard plot shows points falling away above the Weibull
line at young ages.

## Usage

``` r
infant_intervals
```

## Format

An `fr_intervals` data frame; columns as in
[camera_intervals](https://nemirsky.github.io/fieldRel/reference/camera_intervals.md)
minus the factor columns.

## Source

Simulated with
[`simulate_fleet()`](https://nemirsky.github.io/fieldRel/reference/simulate_fleet.md);
parameters in
[scenario_truth](https://nemirsky.github.io/fieldRel/reference/scenario_truth.md)`$infant`.
