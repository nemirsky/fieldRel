# What kind of signature does a Nevada chart carry?

A Nevada chart lights up along three directions: diagonals (age: every
cohort reaches the same age a period later than the one above it, the
ordinary Weibull picture), columns (calendar: a season, a software
release, a campaign that touched every cohort in the same period) and
rows (cohort: a bad build lot, a clean point). This reads the chart and
says how much of the cell-to-cell variation each direction explains, age
first because age is always expected: the share explained by age alone,
then what calendar adds on top of age, then what cohort adds on top of
age (weighted least squares on claims per 1,000 units, cells weighted by
their fleet). One limit is built into the geometry: a steady drift over
calendar time cannot be told apart from a steady drift across cohorts
(age = period - cohort), so both shares rise together then; stripes,
seasons and hot rows are told apart without trouble.

## Usage

``` r
chart_signature(x, min_units = 30)
```

## Arguments

- x:

  A `nevada_chart`.

- min_units:

  Cohorts with fewer units are left out.

## Value

A data frame of class `chart_signature` with `component`, `share` and
`df`, and a `verdict` attribute.

## Examples

``` r
chart_signature(camera_nevada)                                         # summer stripes: calendar
#> <chart signature> 30 cohorts x 37 periods, 810 cells with exposure
#>                             component share df
#>                       age (diagonals)    8% 41
#>      calendar on top of age (columns)   41% 36
#>           cohort on top of age (rows)    2% 29
#>  unexplained (noise and interactions)   48% NA
#> verdict: a calendar signature: columns light up across cohorts (season, release, campaign) 
chart_signature(nevada_chart(wearout_intervals))                       # the diagonals: age
#> <chart signature> 30 cohorts x 65 periods, 1697 cells with exposure
#>                             component share df
#>                       age (diagonals)   70% 71
#>      calendar on top of age (columns)    1% 64
#>           cohort on top of age (rows)    0% 29
#>  unexplained (noise and interactions)   29% NA
#> verdict: an age signature: the chart follows the diagonals, the ordinary Weibull picture 
chart_signature(nevada_chart(badlot_intervals, cohort_col = "build_date"))  # hot rows: cohort
#> <chart signature> 33 cohorts x 41 periods, 947 cells with exposure
#>                             component share df
#>                       age (diagonals)   14% 44
#>      calendar on top of age (columns)    2% 40
#>           cohort on top of age (rows)   39% 32
#>  unexplained (noise and interactions)   45% NA
#> verdict: a cohort signature: some rows are hot (a build lot, a clean point); try cohort_col = "build_date" 
```
