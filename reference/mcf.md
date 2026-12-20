# Mean cumulative function: claims per vehicle by age, repeat claims included

The repairable-system counterpart of `F(t)`: the expected number of
claims a vehicle has produced by each age, counting every claim, with
vehicles leaving the risk set when their observation ends (Nelson's
estimator and variance). Where the MCF bends upward the fleet is getting
worse with age; a straight line through the origin is a constant claim
rate. Split by a factor to compare suppliers or sites with their repeats
counted.

## Usage

``` r
mcf(x, by = NULL, conf_level = 0.9, unit = c("months", "days"))
```

## Arguments

- x:

  An `fr_intervals` table.

- by:

  Optional grouping column(s).

- conf_level:

  Confidence level for the bounds.

- unit:

  `"months"` or `"days"` for the age axis.

## Value

A data frame of class `mcf_estimate`: `group`, `time`, `n_risk`,
`events`, `mcf`, `se`, `lower`, `upper`; `print`, `plot`,
[`mcf_at()`](https://nemirsky.github.io/fieldRel/reference/mcf_at.md),
[`mcf_compare()`](https://nemirsky.github.io/fieldRel/reference/mcf_compare.md).

## Examples

``` r
m <- mcf(camera_intervals, by = "supplier")
m
#> <MCF> claims per vehicle by age in months, by supplier; 90% bounds
#>  group at        mcf      lower      upper n_risk
#>     S1  6 0.01597660 0.01314378 0.01941996   4444
#>     S1 12 0.04117912 0.03646527 0.04650232   4444
#>     S1 24 0.10893330 0.09985518 0.11883673   1837
#>     S1 36 0.15970635 0.14488921 0.17603877    469
#>     S2  6 0.02260274 0.01846100 0.02767368   2920
#>     S2 12 0.06267123 0.05549782 0.07077186   2920
#>     S2 24 0.15492615 0.14183421 0.16922654   1230
#>     S2 36 0.23958714 0.21638852 0.26527284    267
#>     S3  6 0.01687937 0.01305632 0.02182186   2429
#>     S3 12 0.03869905 0.03266187 0.04585215   2429
#>     S3 24 0.11379937 0.10133580 0.12779588   1019
#>     S3 36 0.16255055 0.14162332 0.18657014    209
plot(m)

mcf_at(m, c(12, 24))
#>   group at        mcf      lower      upper n_risk
#> 1    S1 12 0.04117912 0.03646527 0.04650232   4444
#> 2    S1 24 0.10893330 0.09985518 0.11883673   1837
#> 3    S2 12 0.06267123 0.05549782 0.07077186   2920
#> 4    S2 24 0.15492615 0.14183421 0.16922654   1230
#> 5    S3 12 0.03869905 0.03266187 0.04585215   2429
#> 6    S3 24 0.11379937 0.10133580 0.12779588   1019
mcf_compare(m, groups = c("S1", "S2"), at = c(12, 24))
#>   at     mcf_S1     mcf_S2  difference       lower       upper     ratio
#> 1 12 0.04117912 0.06267123 -0.02149211 -0.03060801 -0.01237622 0.6570657
#> 2 24 0.10893330 0.15492615 -0.04599286 -0.06263455 -0.02935116 0.7031305
#>           z            p
#> 1 -3.877994 1.053215e-04
#> 2 -4.545901 5.470078e-06
```
