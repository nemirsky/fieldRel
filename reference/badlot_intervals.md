# A bad production lot

One site, `beta = 1.4`, `eta = 4000`; original parts built in February
and March 2024 have a quarter of the life. On a Nevada chart with
`cohort_col = "build_date"` two rows light up: the cohort signature.

## Usage

``` r
badlot_intervals
```

## Format

An `fr_intervals` data frame; columns as in
[infant_intervals](https://nemirsky.github.io/fieldRel/reference/infant_intervals.md).

## Source

Simulated with
[`simulate_fleet()`](https://nemirsky.github.io/fieldRel/reference/simulate_fleet.md);
parameters in
[scenario_truth](https://nemirsky.github.io/fieldRel/reference/scenario_truth.md)`$bad_lot`.
