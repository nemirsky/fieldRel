# Independent checks of the estimators against the survival package.

test_that("fit_weibull() agrees with survival::survreg() on right-censored data", {
  skip_if_not_installed("survival")
  d <- as.data.frame(camera_intervals)
  sr <- survival::survreg(survival::Surv(runtime_days, failed) ~ 1, data = d, dist = "weibull")
  f <- fit_weibull(camera_intervals)
  expect_equal(f$beta, 1 / sr$scale, tolerance = 1e-3)
  expect_equal(f$eta, exp(unname(stats::coef(sr))), tolerance = 1e-3)
  expect_equal(f$loglik, sr$loglik[2], tolerance = 1e-6)                       # survreg's includes the log-time Jacobian
  expect_equal(f$se_log_eta, sqrt(stats::vcov(sr)[1, 1]), tolerance = 0.02)
  # a Weibull AFT on the supplier factor agrees with the per-supplier eta ratios in direction
  fs <- fit_weibull(camera_intervals, by = "supplier")
  expect_lt(fs[["S2"]]$eta, fs[["S1"]]$eta)
})

test_that("the interval-censored likelihood of a Nevada chart agrees with survreg on the same life data", {
  skip_if_not_installed("survival")
  nv <- nevada_chart(camera_intervals, from = min(camera_intervals$in_service))             # whole window: no truncation
  ld <- as.data.frame(as_lifedata(nv))
  expect_true(all(ld$trunc == 0))
  lo <- ifelse(ld$lower <= 0, NA, ld$lower); hi <- ifelse(is.infinite(ld$upper), NA, ld$upper)
  sr <- survival::survreg(survival::Surv(lo, hi, type = "interval2") ~ 1, weights = ld$weight, dist = "weibull")
  f <- fit_weibull(nv)
  expect_equal(f$beta, 1 / sr$scale, tolerance = 0.01)
  expect_equal(f$eta, exp(unname(stats::coef(sr))), tolerance = 0.01)
  # like for like: a first-events chart is the first-failure data on the vehicle clock, binned to the month
  nv1 <- nevada_chart(camera_intervals, events = "first", from = min(camera_intervals$in_service))
  f1 <- fit_weibull(nv1); fx <- fit_weibull(camera_intervals[camera_intervals$event_number == 1, ])
  expect_lt(abs(f1$beta - fx$beta) / fx$beta, 0.05); expect_lt(abs(log(f1$eta / fx$eta)), 0.05)
})

test_that("kaplan_meier() and nelson_aalen() agree with survival::survfit()", {
  skip_if_not_installed("survival")
  d <- as.data.frame(camera_intervals)
  sf <- survival::survfit(survival::Surv(runtime_days, failed) ~ 1, data = d, conf.type = "log-log", conf.int = 0.90)
  km <- kaplan_meier(camera_intervals, conf_level = 0.90)
  i <- match(km$time, sf$time)
  expect_true(all(!is.na(i)))
  expect_equal(km$S, sf$surv[i], tolerance = 1e-10)
  expect_equal(1 - km$upper, sf$lower[i], tolerance = 1e-6)                    # our bounds are on F = 1 - S
  expect_equal(1 - km$lower, sf$upper[i], tolerance = 1e-6)
  na <- nelson_aalen(camera_intervals)
  expect_equal(na$H, sf$cumhaz[match(na$time, sf$time)], tolerance = 1e-10)
})

test_that("median ranks and rank regression match the textbook formulas on the bench test", {
  mr <- median_ranks(bench_test, time = "hours", method = "bernard")
  d <- mr[mr$event == 1, ]
  # Johnson's adjusted rank, recomputed independently
  o <- order(bench_test$hours, -bench_test$failed); t <- bench_test$hours[o]; f <- bench_test$failed[o]
  N <- length(t); adj <- numeric(0); prev <- 0
  for (i in seq_len(N)) if (f[i] == 1) { prev <- prev + (N + 1 - prev) / (N - i + 2); adj <- c(adj, prev) }
  expect_equal(d$adjusted_rank, adj)
  expect_equal(d$median_rank, (adj - 0.3) / (N + 0.4))
  rr <- rank_regression(bench_test, time = "hours")
  m <- stats::lm(log(-log(1 - d$median_rank)) ~ log(d$time))
  expect_equal(rr$beta, unname(stats::coef(m)[2])); expect_equal(rr$eta, exp(-unname(stats::coef(m)[1]) / rr$beta))
})
