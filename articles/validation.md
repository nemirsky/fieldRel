# Validation: the estimators checked against survival and against the truth

A reliability package that only agrees with itself has not been checked.
This vignette runs the estimators against the **survival** package (the
reference implementation most statisticians reach for), against the
textbook formulas, and against simulations where the truth is known. The
same comparisons run in the test suite on every build.

## 1. Weibull MLE on right-censored data

[`fit_weibull()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull.md)
maximises the Weibull likelihood directly; `survreg()` fits the same
model as an extreme-value regression on log time. The shape is
`1 / scale`, the characteristic life `exp(intercept)`.

``` r

d <- as.data.frame(camera_intervals)
f <- fit_weibull(camera_intervals)
sr <- survival::survreg(survival::Surv(runtime_days, failed) ~ 1, data = d, dist = "weibull")
rbind(fieldRel = c(beta = f$beta, eta = f$eta, loglik = f$loglik, se_log_eta = f$se_log_eta),
      survreg  = c(1 / sr$scale, exp(unname(coef(sr))), sr$loglik[2], sqrt(vcov(sr)[1, 1])))
#>              beta      eta    loglik se_log_eta
#> fieldRel 1.270296 3890.072 -10876.54 0.05110225
#> survreg  1.270296 3890.072 -10876.54 0.05110230
```

## 2. Interval-censored data: the Nevada chart

A chart knows a claim’s month, not its day, so the fit from a chart is
interval censored. `survreg()` takes interval data as
`Surv(lower, upper, type = "interval2")`.

``` r

nv <- nevada_chart(camera_intervals, from = min(camera_intervals$in_service))
ld <- as.data.frame(as_lifedata(nv))
lo <- ifelse(ld$lower <= 0, NA, ld$lower); hi <- ifelse(is.infinite(ld$upper), NA, ld$upper)
sr_i <- survival::survreg(survival::Surv(lo, hi, type = "interval2") ~ 1, weights = ld$weight, dist = "weibull")
f_i <- fit_weibull(nv)
rbind(fieldRel = c(beta = f_i$beta, eta = f_i$eta), survreg = c(1 / sr_i$scale, exp(unname(coef(sr_i)))))
#>             beta      eta
#> fieldRel 1.33919 3438.972
#> survreg  1.33919 3438.972
```

The like-for-like comparison with the vehicle table is a first-events
chart against the event-1 rows (the default chart counts repeat claims
on the vehicle clock, so its `eta` sits above the part-clock fit of the
whole table):

``` r

f1 <- fit_weibull(nevada_chart(camera_intervals, events = "first", from = min(camera_intervals$in_service)))
fx <- fit_weibull(camera_intervals[camera_intervals$event_number == 1, ])
rbind(first_events_chart = c(beta = f1$beta, eta = f1$eta), event_1_rows = c(fx$beta, fx$eta))
#>                        beta      eta
#> first_events_chart 1.288953 3871.348
#> event_1_rows       1.287336 3878.089
```

## 3. Kaplan-Meier, Nelson-Aalen and the MCF

``` r

sf <- survival::survfit(survival::Surv(runtime_days, failed) ~ 1, data = d, conf.type = "log-log", conf.int = 0.90)
km <- kaplan_meier(camera_intervals, conf_level = 0.90)
i <- match(km$time, sf$time)
na <- nelson_aalen(camera_intervals)
c(max_abs_diff_S = max(abs(km$S - sf$surv[i])), max_abs_diff_lower = max(abs((1 - km$upper) - sf$lower[i]), na.rm = TRUE),
  max_abs_diff_cumhaz = max(abs(na$H - sf$cumhaz[match(na$time, sf$time)])))
#>      max_abs_diff_S  max_abs_diff_lower max_abs_diff_cumhaz 
#>        7.771561e-16        7.771561e-16        1.665335e-16
```

The mean cumulative function is the Nelson-Aalen estimate of the
recurrent event counting process on the vehicle clock, which `survfit()`
computes from counting-process data:

``` r

d <- d[order(d$vin, d$event_number), ]
d$tstop <- as.numeric(as.Date(d$interval_end) - as.Date(d$in_service))
d$tstart <- ave(d$tstop, d$vin, FUN = function(v) c(0, v[-length(v)]))
d <- d[d$tstop > d$tstart, ]
sf_r <- survival::survfit(survival::Surv(tstart, tstop, failed) ~ 1, data = d, id = vin, ctype = 1)
m <- mcf(camera_intervals, unit = "days")
j <- match(m$time, sf_r$time)
c(max_abs_diff_mcf = max(abs(m$mcf - sf_r$cumhaz[j])), max_abs_diff_n_risk = max(abs(m$n_risk - sf_r$n.risk[j])))
#>    max_abs_diff_mcf max_abs_diff_n_risk 
#>        1.110223e-16        0.000000e+00
```

## 4. Median ranks and rank regression

Johnson’s adjusted ranks and Bernard’s positions, recomputed from the
textbook formulas on the bench test (twenty units, two withdrawals,
stopped at 650 h):

``` r

mr <- median_ranks(bench_test, time = "hours")
o <- order(bench_test$hours, -bench_test$failed); f <- bench_test$failed[o]; N <- 20; adj <- numeric(0); prev <- 0
for (k in seq_len(N)) if (f[k] == 1) { prev <- prev + (N + 1 - prev) / (N - k + 2); adj <- c(adj, prev) }
all.equal(mr$adjusted_rank[mr$event == 1], adj)
#> [1] TRUE
all.equal(mr$median_rank[mr$event == 1], (adj - 0.3) / (N + 0.4))
#> [1] TRUE
rank_regression(bench_test, time = "hours")          # the data are Weibull(2, 500) percentiles
#> Weibull rank regression (bernard positions, y on x): beta = 1.825, eta = 550, r^2 = 0.99; 14 failures, 6 suspensions
```

## 5. The forecast engine

**Closed form.** One group of 1,000 units aged 500 days, no renewals:
the expected claims next month are `n * (F(a + L) - F(a)) / (1 - F(a))`.

``` r

f <- fit_weibull(camera_intervals)
ar <- structure(data.frame(age = 500, n = 1000, population = "all", rate = 1, usage_rate = NA_real_), class = c("at_risk", "data.frame"),
                asof = as.Date("2026-06-30"), clock = "runtime_days", rate_default = 1, usage_rate_default = NA_real_)
fc <- forecast_returns(f, ar, horizon = 1, renewals = FALSE, n_sims = 0)
b <- f$beta; e <- f$eta
c(engine = fc$expected[1], closed_form = 1000 * (1 - exp(-((500 + 31) / e)^b + (500 / e)^b)))
#>      engine closed_form 
#>      5.8449      5.8449
```

**Brute force.** Simulate a fleet to mid-2027, rewind the table to
mid-2026, forecast twelve months with the *true* parameters, and count
what the same simulation actually produced.

``` r

later <- as.Date("2027-06-30"); rewind <- as.Date("2026-06-30")
one_site <- data.frame(site = "S1", city = "X", state = "XX", climate = "Cfa", weight = 1, eta_mult = 1)
sim <- simulate_fleet(data.frame(month = seq(as.Date("2023-07-01"), as.Date("2026-06-01"), by = "month"), units = 300),
                      beta = 1.5, eta = 2500, asof = later, sites = one_site, seed = 77, dup_rate = 0, missing_completed_rate = 0, cancel_rate = 0)
iv_all <- build_intervals(sim$claims, sim$fleet, asof = later, verbose = FALSE)
iv_now <- censor_at(iv_all, rewind)
truth <- fit_weibull(iv_now); truth$beta <- 1.5; truth$eta <- 2500
fc <- forecast_returns(truth, at_risk(iv_now), horizon = 12, n_sims = 0)
ev <- as.Date(iv_all$interval_end)[iv_all$failed == 1]
c(forecast = sum(fc$expected), actual = sum(ev > rewind & ev <= later))
#> forecast   actual 
#>  1141.41  1184.00
```

## 6. Recovering the truth from simulated fleets

The packaged datasets were generated with known parameters
(`scenario_truth`). The fits recover them within sampling error, with
the regional mixture flattening the pooled slope of the camera fleet as
it should:

``` r

truth <- scenario_truth
rbind(camera_pooled = c(beta_true = truth$camera$beta, beta_fit = fit_weibull(camera_intervals)$beta),
      wearout = c(truth$wearout$beta, fit_weibull(wearout_intervals)$beta),
      usage_miles = c(truth$usage$beta, fit_weibull(usage_intervals, time = "miles")$beta))
#>               beta_true beta_fit
#> camera_pooled       1.4 1.270296
#> wearout             3.0 3.027885
#> usage_miles         2.0 2.020138
s <- estimate_seasonality(fit_weibull(camera_intervals), camera_intervals)
round(rbind(planted = truth$camera$seasonality, estimated = s$multiplier), 2)
#>           [,1] [,2] [,3] [,4] [,5] [,6] [,7] [,8] [,9] [,10] [,11] [,12]
#> planted   0.34 0.30 0.30 0.39 0.69 1.08 1.87 2.16 2.16  1.57  0.69  0.44
#> estimated 0.37 0.29 0.31 0.52 0.94 1.18 1.68 2.38 2.26  1.71  0.78  0.50
```

## 7. What is pinned down, and what is not

The tests pin
[`fit_weibull()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull.md)
to `survreg()` (shape, scale, log-likelihood, standard error; right- and
interval-censored),
[`kaplan_meier()`](https://nemirsky.github.io/fieldRel/reference/kaplan_meier.md)
and
[`nelson_aalen()`](https://nemirsky.github.io/fieldRel/reference/nelson_aalen.md)
to `survfit()`,
[`mcf()`](https://nemirsky.github.io/fieldRel/reference/mcf.md) to
`survfit()` on counting-process data, median ranks and rank regression
to the textbook formulas, the forecast engine to the closed form and to
brute force,
[`forecast_by()`](https://nemirsky.github.io/fieldRel/reference/forecast_by.md)
to the pooled forecast, the two-dimensional warranty to the
one-dimensional one when the second limit never binds, the Bayesian fit
with a flat prior to the MLE, and
[`chart_signature()`](https://nemirsky.github.io/fieldRel/reference/chart_signature.md)
to the planted signatures. Not independently checked, because no
reference implementation is at hand: the exposure-based seasonality
multipliers and the Nelson variance of the MCF, which are checked
against their simulated truth only.
