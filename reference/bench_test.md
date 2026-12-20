# A bench test to analyse by hand

Twenty units on test: fourteen failed, two were withdrawn for another
test (150 and 420 hours) and four were still running when the test
stopped at 650 hours. The failure times are the exact percentiles of a
Weibull with `beta = 2`, `eta = 500` hours, shuffled, so
[`median_ranks()`](https://nemirsky.github.io/fieldRel/reference/median_ranks.md),
[`rank_regression()`](https://nemirsky.github.io/fieldRel/reference/rank_regression.md)
and
[`fit_weibull()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull.md)
can be checked against a known answer.

## Usage

``` r
bench_test
```

## Format

A data frame with `unit`, `hours`, `failed` (1 / 0) and `note`.

## Source

`data-raw/make_datasets.R`; parameters in
[scenario_truth](https://nemirsky.github.io/fieldRel/reference/scenario_truth.md)`$bench`.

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
rank_regression(bench_test, time = "hours")
#> Weibull rank regression (bernard positions, y on x): beta = 1.825, eta = 550, r^2 = 0.99; 14 failures, 6 suspensions
fit_weibull(bench_test, time = "hours", unit = "hours")
#> Weibull fit (MLE)
#>   beta = 2.03  (90%: 1.396 to 2.953)   wear-out (2 < beta < 4)
#>   eta  = 536.2 hours  (90%: 431.7 to 666.1)
#>   MTTF = 475, B10 = 177, B50 = 448 hours
#>   14 failures, 6 suspensions; log-likelihood -99.586282
```
