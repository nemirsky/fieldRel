test_that("explain() speaks about fits, forecasts and charts", {
  expect_output(explain(fit_small), "characteristic life")
  expect_output(explain(fit_small), "B10")
  few <- fit_weibull(iv_small[iv_small$vin %in% unique(iv_small$vin)[1:150], ])
  if (few$n_fail < 10) expect_output(explain(few), "provisional")
  expect_output(explain(fit_weibull_bayes(iv_small[iv_small$site == "S05", ], beta_prior = c(1.5, 0.3))), "posterior medians")
  fc <- forecast_returns(fit_small, at_risk(iv_small), horizon = 6, n_sims = 10, seed = 1)
  expect_output(explain(fc), "band on the total")
  expect_output(explain(camera_nevada), "Nevada chart"); expect_output(explain(camera_nevada), "chart_signature")
  expect_error(explain(1), "explain")
  txt <- explain(fit_small); expect_type(txt, "character")
})

test_that("the glossary looks terms up", {
  g <- glossary()
  expect_s3_class(g, "data.frame"); expect_gt(nrow(g), 30); expect_true(all(nzchar(g$definition)))
  expect_output(glossary("censor"), "suspension")
  expect_equal(nrow(glossary("B10")), 1)
  expect_output(glossary("zzzz"), "no glossary entry")
})

test_that("the censoring picture draws", {
  expect_no_error(ggplot2::ggplot_build(censoring_plot(iv_small)))
  expect_no_error(ggplot2::ggplot_build(censoring_plot(iv_small, clock = "age", n = 8)))
  expect_no_error(ggplot2::ggplot_build(censoring_plot(iv_small, vins = unique(iv_small$vin)[1:3])))
  expect_error(censoring_plot(iv_small, vins = "nope"), "none of")
})
