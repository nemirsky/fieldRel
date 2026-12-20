# Check a claims table before building intervals

The data-health report: unparsed or missing dates, completed before
created, claims in the future, duplicate claim ids, vehicles not on the
roster and roster vehicles without an in-service date, the share of
claims without a completed date, and the turnaround distribution.

## Usage

``` r
check_claims(claims, fleet = NULL, asof = NULL, verbose = TRUE)
```

## Arguments

- claims:

  A claims data frame with the standard column names (see
  [`guess_columns()`](https://nemirsky.github.io/fieldRel/reference/guess_columns.md)).

- fleet:

  Optional roster.

- asof:

  The as-of date (claims after it are flagged).

- verbose:

  Print the report.

## Value

A list of class `claims_check` with the counts and the offending rows
(`problems`).

## Examples

``` r
ck <- check_claims(camera_claims, camera_fleet, asof = "2026-06-30")
#> <claims check> 1,156 rows, as of 2026-06-30
#>     created date missing                   0
#>     created date not parseable             0
#>     claims after the as-of date            0
#>     completed date missing                 4.2%
#>     completed before created               0
#>     turnaround (median / p90 / p99)        6 / 9 / 12 days
#>     duplicate claim ids                    0
#>     roster vehicles                        9,793
#>     roster rows without in-service date    0
#>     duplicate vins on the roster           0
#>     claims whose vehicle is not on the roster 0
#>     claims before the in-service date      0
#>     status: Cancelled = 9, Closed = 1147 
names(ck)
#>  [1] "rows"                      "asof"                     
#>  [3] "created_missing"           "created_unparsed"         
#>  [5] "future_claims"             "completed_missing_share"  
#>  [7] "completed_before_created"  "turnaround_quantiles"     
#>  [9] "duplicate_claim_ids"       "status_counts"            
#> [11] "roster_vehicles"           "roster_without_in_service"
#> [13] "roster_duplicate_vins"     "claims_not_on_roster"     
#> [15] "claims_before_in_service"  "problems"                 
```
