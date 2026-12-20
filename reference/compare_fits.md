# Compare Weibull fits: part A vs part B, supplier vs supplier

For a list of fits by group: the ratio of each group's `eta` and B10 to
a reference group with bounds (independent fits, delta method on the log
ratio), the likelihood-ratio test of "all groups share beta and eta" and
the test of "the groups share beta" (parallel lines on Weibull paper:
one mechanism, different lives).

## Usage

``` r
compare_fits(fits, ref = NULL, conf_level = 0.9)
```

## Arguments

- fits:

  A `weibull_fits` object from `fit_weibull(x, by = )`.

- ref:

  The reference group (default: the first).

- conf_level:

  Confidence level for the ratio bounds.

## Value

A list of class `fit_comparison` with `ratios` (data frame) and `tests`
(data frame: `test`, `chisq`, `df`, `p`).

## Examples

``` r
compare_fits(fit_weibull(camera_intervals, by = "supplier"), ref = "S1")
#> <fit comparison> by supplier, reference S1; 90% bounds on the ratios
#>  group beta  eta eta_ratio eta_lower eta_upper b10 b10_ratio b10_lower
#>     S1 1.30 4160     1.000     0.824     1.210 734     1.000     0.918
#>     S2 1.26 3220     0.772     0.642     0.929 542     0.739     0.676
#>     S3 1.24 4470     1.070     0.847     1.360 732     0.997     0.899
#>  b10_upper n_fail
#>      1.090    445
#>      0.807    431
#>      1.110    246
#>                                       test chisq df        p
#>         same beta and eta (one population) 37.80  4 1.23e-07
#>  same beta, different eta (parallel lines)  0.36  2 8.36e-01
#> pooled fit: beta 1.27, eta 3,890
```
