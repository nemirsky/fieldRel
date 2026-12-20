test_that("a flat prior with many failures reproduces the MLE", {
  flat <- fit_weibull_bayes(iv_small)
  expect_s3_class(flat, c("weibull_bayes", "weibull_fit"))
  expect_lt(abs(flat$beta - fit_small$beta) / fit_small$beta, 0.03)
  expect_lt(abs(log(flat$eta / fit_small$eta)), 0.03)
  expect_true(flat$beta_ci[1] < fit_small$beta && fit_small$beta < flat$beta_ci[2])
  expect_lt(abs(flat$se_log_beta - fit_small$se_log_beta) / fit_small$se_log_beta, 0.25)      # posterior sd ~ Fisher SE
  p <- predict(flat, c(365, 730))
  expect_true(all(p$lower <= p$estimate & p$estimate <= p$upper))
  expect_lt(abs(p$estimate[1] - predict(fit_small, 365)$estimate), 0.01)
  q <- quantile(flat, c(0.01, 0.10))
  expect_true(q$lower[2] < fit_small$b10 && fit_small$b10 < q$upper[2])
  expect_equal(b_life(flat, p = 10)$estimate, q$estimate[2])
  expect_output(print(flat), "credible"); expect_output(print(flat), "flat")
  expect_no_error(ggplot2::ggplot_build(weibull_plot(flat)))
  expect_no_error(ggplot2::ggplot_build(plot(flat)))
  expect_equal(sum(flat$grid$weight), 1, tolerance = 1e-8)
})

test_that("with few failures the prior carries the shape, and an impossible prior warns", {
  few <- iv_small[iv_small$vin %in% unique(iv_small$vin)[1:80], ]
  few <- few[few$event_number == 1, ]
  skip_if(sum(few$failed) < 2, "too few failures in the subset")
  b_lo <- fit_weibull_bayes(few, beta_prior = c(0.8, 0.15)); b_hi <- fit_weibull_bayes(few, beta_prior = c(3, 0.15))
  expect_lt(b_lo$beta, 1.2); expect_gt(b_hi$beta, 2.0)
  expect_lt(diff(b_hi$beta_ci), 1.6)
  expect_true(b_hi$beta_ci[1] < b_hi$beta && b_hi$beta < b_hi$beta_ci[2])
  expect_equal(b_hi$prior$beta, c(3, 0.15))
  with_eta <- fit_weibull_bayes(few, beta_prior = c(1.5, 0.3), eta_prior = c(2500, 0.2))
  expect_true(with_eta$eta_ci[1] < 2500 && 2500 < with_eta$eta_ci[2])
  expect_warning(fit_weibull_bayes(few, beta_prior = c(30, 0.05)), "edge")
  # interval data goes through the general likelihood
  fb <- fit_weibull_bayes(as_lifedata(camera_nevada), n_grid = 60)
  expect_lt(abs(log(fb$eta / fit_weibull(camera_nevada)$eta)), 0.05)
})
