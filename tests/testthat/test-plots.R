test_that("the probability plot builds in all its variants", {
  f <- fit_small; fits <- fit_weibull(iv_small, by = "climate")
  expect_s3_class(weibull_plot(f), "ggplot")
  expect_no_error(ggplot2::ggplot_build(weibull_plot(f)))
  expect_no_error(ggplot2::ggplot_build(weibull_plot(f, points = "ranks", point_bounds = TRUE)))
  expect_no_error(ggplot2::ggplot_build(weibull_plot(f, points = FALSE, censored = FALSE, conf_level = NULL)))
  expect_no_error(ggplot2::ggplot_build(weibull_plot(fits, point_bounds = TRUE)))
  f2 <- fit_weibull(iv_small, by = c("climate", "home_state"))
  expect_no_error(ggplot2::ggplot_build(weibull_plot(f2, colour = "climate", facet = "home_state")))
  expect_error(weibull_plot(fits, facet = "site"), "grouping factors")
  expect_no_error(ggplot2::ggplot_build(plot(f))); expect_no_error(ggplot2::ggplot_build(plot(fits)))
  expect_no_error(ggplot2::ggplot_build(weibull_plot(fit_weibull(camera_nevada))))              # interval data: KM points
  expect_no_error(ggplot2::ggplot_build(weibull_plot(fit_weibull(bench_test, time = "hours", unit = "hours"), points = "ranks")))
  # no NaN / infinite-transform warnings from the still-running strip
  expect_no_warning(ggplot2::ggplot_build(weibull_plot(f)))
})

test_that("reliability curves build", {
  expect_no_error(ggplot2::ggplot_build(reliability_plot(fit_small)))
  expect_no_error(ggplot2::ggplot_build(reliability_plot(fit_weibull(iv_small, by = "climate"), type = "S", facet = TRUE)))
  expect_no_error(ggplot2::ggplot_build(reliability_plot(fit_small, conf_level = NULL, t_max = 2000)))
})
