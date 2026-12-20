# Rear-camera intervals on a fictional car fleet

The package's running example, built from
[camera_claims](https://nemirsky.github.io/fieldRel/reference/camera_raw.md)
and
[camera_fleet](https://nemirsky.github.io/fieldRel/reference/camera_raw.md)
with
[`build_intervals()`](https://nemirsky.github.io/fieldRel/reference/build_intervals.md).
Simulated with Weibull wear life `beta = 1.4`, `eta = 4000` days, a
characteristic life that shrinks in humid climates (Miami 0.35x, Phoenix
2.4x), a hazard that peaks in July-September, repeat failures after
replacement, and two factor columns with planted effects: `supplier` (S1
/ S2 / S3 at 45 / 30 / 25 %; S2 parts live 20 % shorter, S3 5 % longer)
and `software`, the factory software version by build date (1.0; 1.1
from 2024-03-01 with 25 % shorter life; 2.0 from 2025-01-15 back to
normal).

## Usage

``` r
camera_intervals
```

## Format

An `fr_intervals` data frame with one row per camera interval:

- vin:

  Vehicle id (`V000001` ...).

- event_number:

  1 for the original camera, 2 for the first replacement, ...

- in_service:

  Vehicle in-service date (the cohort date).

- interval_start, interval_end:

  Run-time window of this camera.

- runtime_days:

  `interval_end - interval_start`.

- failed, censor:

  1 if the interval ended in a claim; `censor = 1 - failed`.

- claim_id, claim_created, claim_completed, days_down:

  The failing claim.

- start_source:

  Which rule set `interval_start` (`in-service`, `completed`, ...).

- city, state:

  From the claim (`keep` columns).

- build_date, site, home_state, climate, supplier, software:

  From the roster.

Attribute `asof` is `2026-06-30`.

## Source

Simulated with
[`simulate_fleet()`](https://nemirsky.github.io/fieldRel/reference/simulate_fleet.md);
parameters in
[scenario_truth](https://nemirsky.github.io/fieldRel/reference/scenario_truth.md)`$camera`.

## See also

[camera_nevada](https://nemirsky.github.io/fieldRel/reference/camera_nevada.md),
[infant_intervals](https://nemirsky.github.io/fieldRel/reference/infant_intervals.md),
[cleanpoint_intervals](https://nemirsky.github.io/fieldRel/reference/cleanpoint_intervals.md),
[badlot_intervals](https://nemirsky.github.io/fieldRel/reference/badlot_intervals.md),
[wearout_intervals](https://nemirsky.github.io/fieldRel/reference/wearout_intervals.md),
[usage_intervals](https://nemirsky.github.io/fieldRel/reference/usage_intervals.md)
