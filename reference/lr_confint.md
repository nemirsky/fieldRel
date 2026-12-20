# Likelihood-ratio bounds on B-lives

Fisher bounds lean on large-sample normality of the log parameters and
are too narrow with few failures; these profile the likelihood over the
quantile instead (the quantile is fixed, `beta` re-optimised) and keep
the asymmetry of the data. They need the fit's life data (stored in
`fit$data`).

## Usage

``` r
lr_confint(fit, p = c(1, 10), conf_level = fit$conf_level)
```

## Arguments

- fit:

  A `weibull_fit`.

- p:

  Percentages (B-lives).

- conf_level:

  Confidence level.

## Value

A data frame: `b_life`, `estimate`, `lower`, `upper`.

## Examples

``` r
small <- camera_intervals[camera_intervals$site == "S05", ]
b_life(fit_weibull(small), p = c(1, 10))        # Fisher
#>   b_life estimate     lower    upper
#> 1     B1  275.842  196.5693  387.084
#> 2    B10 1793.388 1310.2064 2454.758
lr_confint(fit_weibull(small), p = c(1, 10))    # likelihood ratio
#>   b_life estimate     lower     upper
#> 1     B1  275.842  185.6064  372.0288
#> 2    B10 1793.388 1374.7056 2623.3824
```
