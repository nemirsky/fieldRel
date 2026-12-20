# Simulate a fleet and its warranty claims

Generates a roster and a claims table the way a warranty system would
hand them over, from known parameters, so every method in the package
can be checked against the truth. Vehicles enter service on random days
of their deployment month; each part's life is Weibull(`beta`, `eta`) in
days (or in usage units with `usage_driven = TRUE`), multiplied per site
and per factor level; a monthly `seasonality` vector scales the hazard
by calendar month; a failed part is replaced (`renewals = TRUE`) after
`turnaround_days` and the replacement starts its own clock. Optional
mechanisms: an early-life `infant` defect mode on a share of parts, a
`clean_point` (vehicles built from a date carry a hazard multiplier), a
`bad_lot` (original parts built in given months live shorter), a
`warranty_days` window (no claims after expiry), vehicle `factors` with
their own life multipliers assigned at random (`levels`, `weights`) or
by build date (`schedule`), and per-vehicle usage rates. The ticket mess
is simulated too: duplicate tickets, missing completed dates, cancelled
tickets.

## Usage

``` r
simulate_fleet(
  deployments = 5000,
  beta = 1.4,
  eta = 4000,
  asof = "2026-06-30",
  seasonality = NULL,
  sites = NULL,
  infant = NULL,
  clean_point = NULL,
  bad_lot = NULL,
  warranty_days = NULL,
  factors = NULL,
  usage_rate = NULL,
  usage_driven = FALSE,
  usage_name = "miles",
  renewals = TRUE,
  build_lag_days = c(10, 90),
  turnaround_days = 6,
  dup_rate = 0.02,
  missing_completed_rate = 0.03,
  cancel_rate = 0.01,
  part_number = "CAM-2000-A",
  seed = NULL
)
```

## Arguments

- deployments:

  Either a number of vehicles (spread over the 36 months before `asof`)
  or a data frame with `month` and `units`.

- beta, eta:

  Weibull shape and characteristic life (days, or usage units when
  `usage_driven`).

- asof:

  The pull date.

- seasonality:

  12 hazard multipliers, January first (`NULL` = none).

- sites:

  Data frame with `site`, `weight`, `eta_mult` (and optionally `city`,
  `state`, `climate`); default: eight US sites where humid climates fail
  first.

- infant:

  `list(share, beta, eta)` for an early-life defect mode, or `NULL`.

- clean_point:

  `list(date, hazard_mult)` or `NULL`.

- bad_lot:

  `list(months, eta_mult)` (months as `"2024-02"`) or `NULL`.

- warranty_days:

  Warranty length in days, or `NULL`.

- factors:

  Named list; each element `list(levels, weights, eta_mult)` or
  `list(schedule = data.frame(from_build, level), eta_mult)`.

- usage_rate:

  `list(mean, sd_log)`: lognormal usage per day per vehicle, or `NULL`.

- usage_driven:

  Life is Weibull in usage units (needs `usage_rate`).

- usage_name:

  Name of the usage variable (`"miles"`).

- renewals:

  Replace failed parts.

- build_lag_days:

  Range of days between build and in-service.

- turnaround_days:

  Typical days from claim created to completed.

- dup_rate, missing_completed_rate, cancel_rate:

  Shares of claims that get a duplicate ticket, lose their completed
  date, or get a cancelled twin.

- part_number:

  Part number written on the claims.

- seed:

  Random seed.

## Value

A list: `claims`, `fleet` (roster), `sites`, `readings` (usage readings
when `usage_rate` is set) and `truth` (the parameters).

## Examples

``` r
sim <- simulate_fleet(2000, beta = 1.5, eta = 3000, asof = "2026-06-30", seed = 1)
str(sim$claims)
#> 'data.frame':    209 obs. of  12 variables:
#>  $ vin         : chr  "V000007" "V000009" "V000013" "V000019" ...
#>  $ in_service  : Date, format: "2023-06-23" "2023-06-14" ...
#>  $ claim_id    : chr  "C000001" "C000002" "C000003" "C000004" ...
#>  $ created     : Date, format: "2024-11-30" "2025-04-16" ...
#>  $ completed   : Date, format: "2024-12-08" "2025-04-22" ...
#>  $ status      : chr  "Closed" "Closed" "Closed" "Closed" ...
#>  $ pay_type    : chr  "Warranty" "Warranty" "Warranty" "Warranty" ...
#>  $ part_number : chr  "CAM-2000-A" "CAM-2000-A" "CAM-2000-A" "CAM-2000-A" ...
#>  $ labor_code  : chr  "L-CAM-REPLACE" "L-CAM-REPLACE" "L-CAM-REPLACE" "L-CAM-REPLACE" ...
#>  $ city        : chr  "Chicago" "Tampa" "Houston" "Atlanta" ...
#>  $ state       : chr  "IL" "FL" "TX" "GA" ...
#>  $ wo_completed: Date, format: "2024-12-08" "2025-04-22" ...
iv <- build_intervals(sim$claims, sim$fleet, asof = "2026-06-30", verbose = FALSE)
fit_weibull(iv)          # near beta 1.5, eta 3000 (the regional mix flattens the slope)
#> Weibull fit (MLE)
#>   beta = 1.344  (90%: 1.218 to 1.484)   early wear-out (1.1 < beta < 2)
#>   eta  = 3,307 days  (90%: 2772 to 3944)
#>   MTTF = 3,034, B10 = 620, B50 = 2,517 days
#>   202 failures, 1,994 suspensions; log-likelihood -1939.267
```
