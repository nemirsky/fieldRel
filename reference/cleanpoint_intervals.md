# A build-date clean point

One site, `beta = 1.5`, `eta = 2200`; vehicles built from 2024-07-01
carry an 80 % effective fix (hazard x 0.2). Split on `build_date`, fit
each population and forecast with one fit per population.

## Usage

``` r
cleanpoint_intervals
```

## Format

An `fr_intervals` data frame; columns as in
[infant_intervals](https://nemirsky.github.io/fieldRel/reference/infant_intervals.md).

## Source

Simulated with
[`simulate_fleet()`](https://nemirsky.github.io/fieldRel/reference/simulate_fleet.md);
parameters in
[scenario_truth](https://nemirsky.github.io/fieldRel/reference/scenario_truth.md)`$clean_point`.
