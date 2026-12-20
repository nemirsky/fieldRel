# Raw claims and roster of the camera example

The pair every analysis starts from, as a warranty system would hand it
over: `camera_claims` has one row per ticket for a rear camera module on
a fictional fleet of compact SUVs (about 9,500 cars delivered January
2023 to June 2025, observed to 2026-06-30), with the usual mess left in
(duplicate tickets, missing completed dates, cancelled tickets);
`camera_fleet` is the roster with every car's in-service date, build
date, delivery site, home state, climate zone, part supplier and factory
software version.
[`build_intervals()`](https://nemirsky.github.io/fieldRel/reference/build_intervals.md)
turns the pair into
[camera_intervals](https://nemirsky.github.io/fieldRel/reference/camera_intervals.md).
Nothing in it is real.

## Usage

``` r
camera_claims

camera_fleet
```

## Format

`camera_claims`: a data frame with `vin`, `in_service`, `claim_id`,
`created`, `completed`, `wo_completed`, `status`, `pay_type`,
`part_number`, `labor_code`, `city`, `state`. `camera_fleet`: a data
frame with `vin`, `in_service`, `build_date`, `site`, `home_state`,
`climate`, `supplier`, `software`.

An object of class `data.frame` with 1156 rows and 12 columns.

An object of class `data.frame` with 9793 rows and 8 columns.

## Source

Simulated with
[`simulate_fleet()`](https://nemirsky.github.io/fieldRel/reference/simulate_fleet.md);
parameters in
[scenario_truth](https://nemirsky.github.io/fieldRel/reference/scenario_truth.md)`$camera`.

## Examples

``` r
iv <- build_intervals(camera_claims, camera_fleet, asof = "2026-06-30")
#> intervals as of 2026-06-30
#>   claims: 1,156 rows -> 1,147 tickets; 9 cancelled, 0 not this part, 0 without vin/date, 0 completed before created, 25 duplicate tickets merged (median turnaround 6 d)
#>   fleet: 9,793 vehicles with an in-service date, 1,044 with tickets, 0 with tickets but no in-service date
#>   intervals: 10,899 (1,122 failures, 9,777 censored = 90%); events 1..6+: 9,793 / 1,029 / 70 / 5 / 2 / 0
#>   replacement starts imputed: 3.2%; dropped runtime <= 0: 5; starting after as-of: 11
#>   max runtime 1,276 days; overlapping intervals within a vehicle: 0
```
