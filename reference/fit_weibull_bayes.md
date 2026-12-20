# Bayesian Weibull with a prior on the shape

The new-programme problem: three failures, two years of warranty to
forecast, and a shape the data alone cannot pin down. Engineers know the
mechanism, and the mechanism has a shape: wear-out lives at `beta`
1.5-3, infant defects below 1. This fit puts a lognormal prior on `beta`
(and optionally on `eta`), evaluates the exact posterior on an adaptive
grid of `(log beta, log eta)` - no sampler - and returns posterior
medians, credible intervals, and B-lives and `F(t)` with credible bands.
The object behaves like a `weibull_fit`:
[`weibull_plot()`](https://nemirsky.github.io/fieldRel/reference/weibull_plot.md)
draws the posterior band,
[`forecast_returns()`](https://nemirsky.github.io/fieldRel/reference/forecast_returns.md)
uses the posterior medians,
[`explain()`](https://nemirsky.github.io/fieldRel/reference/explain.md)
reads it out. With a flat prior and plenty of failures it reproduces the
maximum-likelihood fit.

## Usage

``` r
fit_weibull_bayes(
  x,
  beta_prior = NULL,
  eta_prior = NULL,
  time = "runtime_days",
  event = "failed",
  event_value = 1,
  conf_level = 0.9,
  n_grid = 120,
  unit = if (time == "runtime_days") "days" else time
)
```

## Arguments

- x:

  An intervals table / data frame (exact and right-censored times) or
  `fr_lifedata` (any censoring; a coarser grid is used).

- beta_prior:

  `c(median, sd_log)` of a lognormal prior on `beta`, e.g.
  `c(1.8, 0.25)` (90 % of the prior between about 1.2 and 2.7); `NULL`
  for flat on `log beta`.

- eta_prior:

  `c(median, sd_log)` of a lognormal prior on `eta`, or `NULL`.

- time, event, event_value:

  Columns for data frames.

- conf_level:

  Credible level for the intervals and bands.

- n_grid:

  Grid points per parameter.

- unit:

  Time unit label.

## Value

An object of class `c("weibull_bayes", "weibull_fit")` with `beta`,
`eta` (posterior medians), `beta_ci`, `eta_ci`, `beta_mean`, `eta_mean`,
`map`, `cov` (posterior covariance of the log parameters), `grid`,
`prior`, `b10` (posterior median) and the data.

## Examples

``` r
few <- camera_intervals[camera_intervals$site == "S05" &
                         camera_intervals$in_service >= as.Date("2024-07-01"), ]
fit_weibull(few)                                   # wide bounds, shape anywhere
#> Weibull fit (MLE)
#>   beta = 1.732  (90%: 1.189 to 2.523)   early wear-out (1.1 < beta < 2)
#>   eta  = 4,455 days  (90%: 1982 to 10015)
#>   MTTF = 3,970, B10 = 1,215, B50 = 3,605 days
#>   17 failures, 637 suspensions; log-likelihood -183.37701
fb <- fit_weibull_bayes(few, beta_prior = c(1.5, 0.25))
fb
#> Bayesian Weibull fit (grid posterior)
#>   prior: beta lognormal, median 1.5, sd(log) 0.25; eta flat on log(eta)
#>   beta: posterior median 1.552 (90% credible 1.156 to 2.049), mean 1.558, mode 1.635   early wear-out (1.1 < beta < 2)
#>   eta:  posterior median 5,546 days (90% credible 3,053 to 13,057)
#>   B1 = 300 (210 to 401), B10 = 1,336 (990 to 2,064) days; 17 failures, 637 suspensions
quantile(fb, c(0.01, 0.10))
#>      p  estimate    lower     upper
#> 1 0.01  300.4667 210.3321  401.2505
#> 2 0.10 1335.7760 990.0461 2063.6529
weibull_plot(fb)
#> Warning: NaNs produced
```
