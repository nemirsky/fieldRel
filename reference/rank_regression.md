# Rank regression on Weibull paper

The least-squares line through the median-rank points (Weibull transform
of the rank against log time), the way the fit was done before computers
and still the first thing a class does. Regression of `y` on `x`
(`"yx"`, the textbook default) or of `x` on `y` (`"xy"`, favoured when
the x-error is larger). With many failures it tracks the MLE; with few,
the two differ and the MLE has the better statistical footing.

## Usage

``` r
rank_regression(
  x,
  time = "runtime_days",
  event = "failed",
  method = c("bernard", "exact", "hazen"),
  on = c("yx", "xy")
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

- on:

  `"yx"` or `"xy"`.

## Value

A list of class `weibull_rr` with `beta`, `eta`, `r_squared`, `n_fail`,
`n_susp`, `ranks`.

## Examples

``` r
rank_regression(bench_test, time = "hours")
#> Weibull rank regression (bernard positions, y on x): beta = 1.825, eta = 550, r^2 = 0.99; 14 failures, 6 suspensions
fit_weibull(bench_test, time = "hours", unit = "hours")
#> Weibull fit (MLE)
#>   beta = 2.03  (90%: 1.396 to 2.953)   wear-out (2 < beta < 4)
#>   eta  = 536.2 hours  (90%: 431.7 to 666.1)
#>   MTTF = 475, B10 = 177, B50 = 448 hours
#>   14 failures, 6 suspensions; log-likelihood -99.586282
```
