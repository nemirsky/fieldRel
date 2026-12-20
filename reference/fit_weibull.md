# Fit a two-parameter Weibull by maximum likelihood

Shape `beta` and characteristic life `eta` for life data that can mix
exact failure times, right-censored suspensions, interval-censored
failures (a Nevada chart) and left truncation, each row with a count
weight. The parameters are estimated on the log scale (BFGS with
analytic gradients), the covariance comes from the observed information,
and bounds on `F(t)`, quantiles and B-lives use the Fisher-matrix
(delta) method on the Weibull transform, as the commercial tools do.
`beta_fixed` gives the Weibayes fit (with zero failures, the one-sided
lower bound on `eta`). `by` fits one Weibull per level of one or more
factors and returns a `weibull_fits` list.

## Usage

``` r
fit_weibull(x, ...)

# S3 method for class 'data.frame'
fit_weibull(
  x,
  time = "runtime_days",
  event = "failed",
  event_value = 1,
  by = NULL,
  beta_fixed = NULL,
  conf_level = 0.9,
  unit = if (time == "runtime_days") "days" else time,
  min_failures = 2,
  ...
)

# S3 method for class 'cohort_chart'
fit_weibull(x, beta_fixed = NULL, conf_level = 0.9, min_failures = 2, ...)

# S3 method for class 'fr_lifedata'
fit_weibull(
  x,
  beta_fixed = NULL,
  conf_level = 0.9,
  unit = attr(x, "unit") %||% "days",
  min_failures = 2,
  ...
)
```

## Arguments

- x:

  An `fr_intervals` table or data frame, an `fr_lifedata` object, or a
  `nevada_chart`.

- ...:

  Passed to methods.

- time, event, event_value:

  Columns for the time and the failure flag.

- by:

  Grouping column(s): one fit per level.

- beta_fixed:

  Fix the shape (Weibayes).

- conf_level:

  Confidence level for the bounds.

- unit:

  Label of the time unit.

- min_failures:

  Fewer failures than this is an error (use `beta_fixed`).

## Value

A `weibull_fit`: `beta`, `eta`, `theta` (log parameters), `cov`,
`se_log_beta`, `se_log_eta`, `loglik`, `n_fail`, `n_susp`, `n`, `mttf`,
`b10`, `b50`, `conf_level`, `unit`, `data` (the life data), `converged`.
Methods: `print`, `summary`, `coef`, `vcov`, `confint`, `logLik`,
`predict`, `quantile`,
[`b_life()`](https://nemirsky.github.io/fieldRel/reference/b_life.md),
`plot`
([`weibull_plot()`](https://nemirsky.github.io/fieldRel/reference/weibull_plot.md)).
With `by`, a `weibull_fits` list with `print`, `as.data.frame`,
`predict`, `b_life` and `plot`.

## See also

[`lr_confint()`](https://nemirsky.github.io/fieldRel/reference/lr_confint.md),
[`compare_fits()`](https://nemirsky.github.io/fieldRel/reference/compare_fits.md),
[`fit_weibull_bayes()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull_bayes.md),
[`weibull_plot()`](https://nemirsky.github.io/fieldRel/reference/weibull_plot.md)

## Examples

``` r
fit <- fit_weibull(camera_intervals)
fit
#> Weibull fit (MLE)
#>   beta = 1.27  (90%: 1.215 to 1.328)   early wear-out (1.1 < beta < 2)
#>   eta  = 3,890 days  (90%: 3576 to 4231)
#>   MTTF = 3,610, B10 = 662, B50 = 2,915 days
#>   1,122 failures, 9,777 suspensions; log-likelihood -10876.539
summary(fit)
#>   parameter    estimate       lower       upper
#> 1      beta    1.270296    1.215103    1.327996
#> 2       eta 3890.072346 3576.454805 4231.190853
#> 3      mttf 3610.194045          NA          NA
#> 4        B1  104.049060   94.667424  114.360425
#> 5       B10  661.594776  636.372746  687.816459
#> 6       B50 2915.094295 2710.108336 3135.584891
predict(fit, c(365, 730))
#>     t   estimate      lower     upper
#> 1 365 0.04829009 0.04543059 0.0513247
#> 2 730 0.11253611 0.10744423 0.1178530
quantile(fit, c(0.01, 0.10))
#>      p estimate     lower    upper
#> 1 0.01 104.0491  94.66742 114.3604
#> 2 0.10 661.5948 636.37275 687.8165
fit_weibull(camera_intervals, by = "supplier")
#> <3 Weibull fits by supplier>
#>  supplier group     beta beta_lower beta_upper      eta eta_lower eta_upper
#>        S1    S1 1.295899   1.207554   1.390706 4164.797  3631.544  4776.352
#>        S2    S2 1.263597   1.176882   1.356701 3215.325  2841.202  3638.712
#>        S3    S3 1.244060   1.130738   1.368741 4466.069  3683.308  5415.179
#>       b10 n_fail n_susp
#>  733.5476    445   4435
#>  541.7269    431   2917
#>  731.7031    246   2425
fit_weibull(camera_nevada)                                # from the chart alone
#> Weibull fit (MLE) from a Nevada chart
#>   beta = 1.327  (90%: 1.268 to 1.389)   early wear-out (1.1 < beta < 2)
#>   eta  = 3,477 days  (90%: 3213 to 3762)
#>   MTTF = 3,198, B10 = 638, B50 = 2,638 days
#>   1,122 failures, 8,671 suspensions; log-likelihood -6996.098
fit_weibull(camera_intervals, beta_fixed = 1.5)            # Weibayes
#> Weibull fit (MLE, Weibayes: beta fixed)
#>   beta = 1.5  (90%: 1.5 to 1.5)   early wear-out (1.1 < beta < 2)
#>   eta  = 3,015 days  (90%: 2918 to 3115)
#>   MTTF = 2,721, B10 = 672, B50 = 2,361 days
#>   1,122 failures, 9,777 suspensions; log-likelihood -10896.908
```
