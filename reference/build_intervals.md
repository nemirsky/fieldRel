# Build the one-row-per-part-interval table from warranty claims

The first step of every analysis here. Each row is one part on one
vehicle, from the day it started running to the day it failed (a claim)
or the as-of date (still running: censored). The rules, applied per
vehicle to its claims sorted by created date:

1.  The original part runs from the in-service date to the first claim's
    created date (`failed = 1`). A vehicle with no claim gets one
    censored row from in-service to the as-of date, which is why the
    roster is needed: the vehicles without claims are the denominator.

2.  Replacement k runs from claim k's completed date (when the new part
    was installed) to claim k+1's created date. Down time between
    created and completed is not run time; it is kept as `days_down`.

3.  The last part runs from its install to the as-of date, censored.

4.  A missing completed date falls back to the work-order completed
    date, then to created + the median turnaround of the tickets that
    have both dates; a completed date earlier than its created date is
    treated as missing. `start_source` records which rule set each
    start.

5.  A second ticket created before the previous one was completed, or
    within `dedupe_days` after it, is the same failure and is merged.

6.  Intervals starting after the as-of date are dropped; claims after it
    become censored at it. With `warranty_days`, each vehicle is
    observed only to its warranty expiry, and with a roster `fleet_end`
    column only to the day it left the fleet.

7.  Rows with a run time of zero or less are dropped and counted.

Any roster column besides the id and the dates (site, build date,
supplier, ...) is carried onto every row of the vehicle; `keep` names
claim columns to carry from the failing claim.

## Usage

``` r
build_intervals(
  claims,
  fleet = NULL,
  asof = NULL,
  vin = "vin",
  in_service = "in_service",
  claim_id = "claim_id",
  created = "created",
  completed = "completed",
  wo_completed = "wo_completed",
  status = "status",
  cancel_values = c("Cancelled", "Canceled", "Rejected", "Duplicate"),
  part_cols = c("part_number", "labor_code"),
  part_pattern = NULL,
  keep = NULL,
  fleet_vin = vin,
  fleet_start = in_service,
  fleet_end = "observation_end",
  dedupe_days = 14,
  warranty_days = NULL,
  verbose = TRUE
)
```

## Arguments

- claims:

  Data frame of claims, one or more rows per claim (parts and labour
  lines are collapsed to one row per `claim_id`).

- fleet:

  Data frame with one row per vehicle: the id, the in-service date and
  any attributes. Strongly recommended; without it only vehicles with a
  claim and an in-service date on the claim rows appear.

- asof:

  The data pull date (the day the fleet was last observed). Defaults to
  the latest claim date, with a message.

- vin, in_service, claim_id, created, completed, wo_completed, status:

  Column names in `claims`. Missing optional columns are simply not
  used; without a `claim_id` column every row is one claim.

- cancel_values:

  Status values that mark a cancelled or rejected ticket.

- part_cols, part_pattern:

  Keep only claims whose `part_cols` match the regular expression
  `part_pattern` (e.g. `"^CAM-2000"`), when the claims table holds
  several parts.

- keep:

  Claim columns to carry onto the intervals (from the failing claim; a
  still-running replacement carries the claim that installed it).

- fleet_vin, fleet_start, fleet_end:

  Column names in `fleet`; `fleet_end` is an optional date the vehicle
  left the fleet.

- dedupe_days:

  Tickets created within this many days after the previous ticket's
  completion are merged into it.

- warranty_days:

  Optional warranty length in days: each vehicle is observed only until
  it expires.

- verbose:

  Print the QA block.

## Value

A data frame of class `fr_intervals` with `vin`, `event_number`,
`in_service`, `interval_start`, `interval_end`, `runtime_days`,
`failed`, `censor` (`1 - failed`), `claim_id`, `claim_created`,
`claim_completed`, `days_down`, `start_source`, the `keep` columns and
the roster columns. Attributes: `asof`, `qa` (see
[`summary.fr_intervals()`](https://nemirsky.github.io/fieldRel/reference/summary.fr_intervals.md)),
`warranty_days`.

## See also

[`as_intervals()`](https://nemirsky.github.io/fieldRel/reference/as_intervals.md)
for a table built elsewhere,
[`censor_at()`](https://nemirsky.github.io/fieldRel/reference/censor_at.md),
[`nevada_chart()`](https://nemirsky.github.io/fieldRel/reference/nevada_chart.md),
[`fit_weibull()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull.md),
[`at_risk()`](https://nemirsky.github.io/fieldRel/reference/at_risk.md)

## Examples

``` r
claims <- data.frame(vin = c("A", "A", "B"), claim_id = c("c1", "c2", "c3"),
                     created = c("2024-06-01", "2025-02-10", "2025-01-05"),
                     completed = c("2024-06-05", "2025-02-12", NA))
fleet <- data.frame(vin = c("A", "B", "C"),
                    in_service = c("2024-01-10", "2024-03-01", "2024-05-20"))
iv <- build_intervals(claims, fleet, asof = "2026-06-30")
#> intervals as of 2026-06-30
#>   claims: 3 rows -> 3 tickets; 0 cancelled, 0 not this part, 0 without vin/date, 0 completed before created, 0 duplicate tickets merged (median turnaround 3 d)
#>   fleet: 3 vehicles with an in-service date, 2 with tickets, 0 with tickets but no in-service date
#>   intervals: 6 (3 failures, 3 censored = 50%); events 1..6+: 3 / 2 / 1 / 0 / 0 / 0
#>   replacement starts imputed: 33.3%; dropped runtime <= 0: 0; starting after as-of: 0
#>   max runtime 771 days; overlapping intervals within a vehicle: 0
iv[, c("vin", "event_number", "interval_start", "interval_end", "runtime_days", "failed")]
#> Warning: argument is not numeric or logical: returning NA
#> <intervals> 6 rows, 3 vehicles, 3 failures, 0 censored (NA%), as of 2026-06-30
#>   vin event_number interval_start interval_end runtime_days failed
#> 1   A            1     2024-01-10   2024-06-01          143      1
#> 2   A            2     2024-06-05   2025-02-10          250      1
#> 3   A            3     2025-02-12   2026-06-30          503      0
#> 4   B            1     2024-03-01   2025-01-05          310      1
#> 5   B            2     2025-01-08   2026-06-30          538      0
#> 6   C            1     2024-05-20   2026-06-30          771      0
# the packaged raw pair
iv <- build_intervals(camera_claims, camera_fleet, asof = "2026-06-30",
                      keep = c("city", "state"))
#> intervals as of 2026-06-30
#>   claims: 1,156 rows -> 1,147 tickets; 9 cancelled, 0 not this part, 0 without vin/date, 0 completed before created, 25 duplicate tickets merged (median turnaround 6 d)
#>   fleet: 9,793 vehicles with an in-service date, 1,044 with tickets, 0 with tickets but no in-service date
#>   intervals: 10,899 (1,122 failures, 9,777 censored = 90%); events 1..6+: 9,793 / 1,029 / 70 / 5 / 2 / 0
#>   replacement starts imputed: 3.2%; dropped runtime <= 0: 5; starting after as-of: 11
#>   max runtime 1,276 days; overlapping intervals within a vehicle: 0
summary(iv)
#> intervals as of 2026-06-30
#>   claims: 1,156 rows -> 1,147 tickets; 9 cancelled, 0 not this part, 0 without vin/date, 0 completed before created, 25 duplicate tickets merged (median turnaround 6 d)
#>   fleet: 9,793 vehicles with an in-service date, 1,044 with tickets, 0 with tickets but no in-service date
#>   intervals: 10,899 (1,122 failures, 9,777 censored = 90%); events 1..6+: 9,793 / 1,029 / 70 / 5 / 2 / 0
#>   replacement starts imputed: 3.2%; dropped runtime <= 0: 5; starting after as-of: 11
#>   max runtime 1,276 days; overlapping intervals within a vehicle: 0
```
