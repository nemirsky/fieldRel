# Wear-out inside a 36-month warranty

One site, `beta = 3`, `eta = 1500` days, deliveries July 2020 to
December 2022 observed through a 1,095-day warranty: a steep slope, and
nothing visible after expiry. Survivors are censored at expiry, and the
chart follows its diagonals.

## Usage

``` r
wearout_intervals
```

## Format

An `fr_intervals` data frame; attribute `warranty_days = 1095`.

## Source

Simulated with
[`simulate_fleet()`](https://nemirsky.github.io/fieldRel/reference/simulate_fleet.md);
parameters in
[scenario_truth](https://nemirsky.github.io/fieldRel/reference/scenario_truth.md)`$wearout`.
