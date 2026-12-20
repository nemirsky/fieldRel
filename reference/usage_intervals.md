# A mileage-driven part with a usage clock

A seal whose life is Weibull in **miles** (`beta = 2`, `eta = 60,000`)
on a fleet that drives at very different rates (lognormal around 55
miles a day, log-sd 0.5). Built with
[`build_intervals()`](https://nemirsky.github.io/fieldRel/reference/build_intervals.md)
and
[`add_usage()`](https://nemirsky.github.io/fieldRel/reference/add_usage.md)
from odometer readings, so every interval carries `miles` (the usage
clock for `fit_weibull(x, time = "miles")`), `miles_cum` (the odometer
at the end of the interval) and `miles_per_day` (the rate for
[`at_risk()`](https://nemirsky.github.io/fieldRel/reference/at_risk.md)
and the two-dimensional warranty). On the day clock the mixture of
drivers flattens the slope; on the mile clock the fit recovers the
truth.

## Usage

``` r
usage_intervals
```

## Format

An `fr_intervals` data frame; columns as in
[infant_intervals](https://nemirsky.github.io/fieldRel/reference/infant_intervals.md)
plus `miles`, `miles_cum`, `miles_per_day` and the simulator's
`miles_per_day_true`.

## Source

Simulated with
[`simulate_fleet()`](https://nemirsky.github.io/fieldRel/reference/simulate_fleet.md);
parameters in
[scenario_truth](https://nemirsky.github.io/fieldRel/reference/scenario_truth.md)`$usage`.
