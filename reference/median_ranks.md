# Median ranks: the plotting positions of the hand calculation

Sort the times, give every failure its rank (Johnson's adjusted rank
when suspensions sit between failures) and turn the rank into a plotting
position with Bernard's approximation (default), the exact beta median
rank, or Hazen's formula. The 5 % and 95 % ranks give the usual rank
bounds. The points are what a Weibull plot "by hand" is drawn from, and
[`rank_regression()`](https://nemirsky.github.io/fieldRel/reference/rank_regression.md)
fits them.

## Usage

``` r
median_ranks(
  x,
  time = "runtime_days",
  event = "failed",
  method = c("bernard", "exact", "hazen")
)
```

## Arguments

- x:

  A data frame (or `fr_intervals`), or a numeric vector of times.

- time, event:

  Column names (vector input: `event` is a 0/1 vector or `NULL` for all
  failures).

- method:

  `"bernard"`, `"exact"` or `"hazen"`.

## Value

A data frame of class `median_ranks` with `time`, `event`, `order`,
`adjusted_rank`, `median_rank`, `rank_5`, `rank_95`, `ln_t`,
`weibull_y`.

## Examples

``` r
median_ranks(bench_test, time = "hours")
#> <median ranks> 20 units, 14 failures, 6 suspensions; bernard positions, Johnson's adjusted ranks
#>  time event order adjusted_rank median_rank rank_5 rank_95   ln_t weibull_y
#>    80     1     1        1.0000      0.0343 0.0026  0.1391 4.3820   -3.3548
#>   140     1     2        2.0000      0.0833 0.0181  0.2161 4.9416   -2.4417
#>   150     0     3            NA          NA     NA      NA 5.0106        NA
#>   219     1     4        3.0556      0.1351 0.0437  0.2861 5.3891   -1.9302
#>   252     1     5        4.1111      0.1868 0.0748  0.3502 5.5294   -1.5760
#>   284     1     6        5.1667      0.2386 0.1098  0.4103 5.6490   -1.2999
#>   313     1     7        6.2222      0.2903 0.1478  0.4674 5.7462   -1.0703
#>   343     1     8        7.2778      0.3420 0.1882  0.5220 5.8377   -0.8708
#>   372     1     9        8.3333      0.3938 0.2307  0.5744 5.9189   -0.6921
#>   401     1    10        9.3889      0.4455 0.2753  0.6248 5.9940   -0.5281
#>   420     0    11            NA          NA     NA      NA 6.0403        NA
#>   431     1    12       10.5500      0.5025 0.3265  0.6780 6.0661   -0.3594
#>   495     1    13       11.7111      0.5594 0.3799  0.7290 6.2046   -0.1990
#>   530     1    14       12.8722      0.6163 0.4357  0.7777 6.2729   -0.0431
#>   568     1    15       14.0333      0.6732 0.4939  0.8240 6.3421    0.1119
#>   611     1    16       15.1944      0.7301 0.5548  0.8675 6.4151    0.2699
#>   650     0    17            NA          NA     NA      NA 6.4770        NA
#>   650     0    18            NA          NA     NA      NA 6.4770        NA
#>   650     0    19            NA          NA     NA      NA 6.4770        NA
#>   650     0    20            NA          NA     NA      NA 6.4770        NA
plot(median_ranks(bench_test, time = "hours"))
```
