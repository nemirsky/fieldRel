# B-lives with bounds

The age by which `p` percent of the population has failed (B1, B10,
...), with Fisher-matrix bounds, for one fit or a list of fits by group.

## Usage

``` r
b_life(fit, p = c(1, 5, 10, 50), conf_level = NULL, ...)
```

## Arguments

- fit:

  A `weibull_fit` or `weibull_fits`.

- p:

  Percentages.

- conf_level:

  Confidence level (default: the fit's).

- ...:

  Ignored.

## Value

A data frame: `b_life`, `estimate`, `lower`, `upper` (and `group` for
lists).

## Examples

``` r
b_life(fit_weibull(camera_intervals))
#>   b_life  estimate      lower     upper
#> 1     B1  104.0491   94.66742  114.3604
#> 2     B5  375.3998  357.64131  394.0402
#> 3    B10  661.5948  636.37275  687.8165
#> 4    B50 2915.0943 2710.10834 3135.5849
b_life(fit_weibull(camera_intervals, by = "climate"), p = 10)
#>   climate group b_life  estimate     lower     upper
#> 1      Aw    Aw    B10  242.0471  214.8494  272.6878
#> 2     BSk   BSk    B10 1519.8369 1222.1460 1890.0395
#> 3     BWh   BWh    B10 1793.3878 1310.2064 2454.7581
#> 4     Cfa   Cfa    B10  461.7622  436.3078  488.7018
#> 5     Csb   Csb    B10 1465.5582 1152.5753 1863.5317
#> 6     Dfa   Dfa    B10 1012.8417  909.8548 1127.4859
```
