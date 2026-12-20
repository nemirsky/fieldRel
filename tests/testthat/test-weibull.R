test_that("the MLE recovers simulated parameters on a homogeneous fleet", {
  sim <- simulate_fleet(4000, beta = 1.8, eta = 2000, asof = ASOF, sites = one_site, seed = 11, dup_rate = 0, missing_completed_rate = 0, cancel_rate = 0)
  iv <- build_intervals(sim$claims, sim$fleet, asof = ASOF, verbose = FALSE)
  f <- fit_weibull(iv)
  expect_s3_class(f, "weibull_fit"); expect_true(f$converged)
  expect_lt(abs(f$beta - 1.8) / 1.8, 0.08); expect_lt(abs(log(f$eta / 2000)), 0.08)
  ci <- confint(f)
  expect_true(ci["beta", 1] < 1.8 && 1.8 < ci["beta", 2]); expect_true(ci["eta", 1] < 2000 && 2000 < ci["eta", 2])
  expect_equal(unname(coef(f)), c(f$beta, f$eta)); expect_equal(dim(vcov(f)), c(2, 2))
  expect_equal(as.numeric(logLik(f)), f$loglik); expect_equal(attr(logLik(f), "df"), 2L)
  expect_equal(f$n, nrow(iv)); expect_equal(f$n_fail, sum(iv$failed))
  expect_output(print(f), "Weibull fit"); expect_output(print(f), "wear-out")
  s <- summary(f); expect_equal(s$parameter, c("beta", "eta", "mttf", "B1", "B10", "B50"))
})

test_that("predictions, quantiles and B-lives are consistent with each other", {
  f <- fit_small
  p <- predict(f, c(365, 730))
  expect_equal(p$estimate, 1 - exp(-(c(365, 730) / f$eta)^f$beta))
  expect_true(all(p$lower < p$estimate & p$estimate < p$upper))
  expect_equal(predict(f, 365, type = "S")$estimate, 1 - p$estimate[1])
  expect_equal(predict(f, 365, type = "R")$estimate, 1 - p$estimate[1])
  expect_equal(predict(f, 365, type = "H")$estimate, (365 / f$eta)^f$beta)
  h <- predict(f, c(100, 1000), type = "h"); expect_true(all(h$lower < h$estimate & h$estimate < h$upper))
  expect_equal(predict(f, 365, type = "f")$estimate, predict(f, 365, type = "h")$estimate * predict(f, 365, type = "S")$estimate)
  q <- quantile(f, c(0.1, 0.5))
  expect_equal(q$estimate[1], f$b10); expect_equal(q$estimate[2], f$b50)
  expect_equal(predict(f, q$estimate[1])$estimate, 0.1, tolerance = 1e-10)
  b <- b_life(f, p = c(1, 10)); expect_equal(b$b_life, c("B1", "B10")); expect_equal(b$estimate[2], f$b10)
  expect_true(all(b$lower < b$estimate & b$estimate < b$upper))
  expect_equal(f$mttf, f$eta * gamma(1 + 1 / f$beta))
  expect_equal(beta_class(c(0.5, 1, 1.5, 3, 5)), c("infant mortality (beta < 0.9)", "random (beta ~ 1)", "early wear-out (1.1 < beta < 2)", "wear-out (2 < beta < 4)", "strong wear-out (beta > 4)"))
  expect_null(predict(f, 365, conf_level = NULL)$lower)
})

test_that("fits by one or two factors, Weibayes and the zero-failure bound work", {
  fits <- fit_weibull(iv_small, by = "climate")
  expect_s3_class(fits, "weibull_fits"); expect_equal(attr(fits, "by"), "climate")
  expect_true(all(vapply(fits, inherits, logical(1), "weibull_fit")))
  expect_lt(fits[["Aw"]]$eta, fits[["BWh"]]$eta)                   # humid Miami fails first
  expect_equal(fits[["Aw"]]$group, "Aw"); expect_equal(fits[["Aw"]]$group_vars$climate, "Aw")
  d <- as.data.frame(fits); expect_true(all(c("climate", "beta", "eta", "b10", "n_fail") %in% names(d))); expect_equal(nrow(d), length(fits))
  expect_output(print(fits), "Weibull fits by climate")
  f2 <- fit_weibull(iv_small, by = c("climate", "home_state"))
  expect_true(all(c("climate", "home_state") %in% names(as.data.frame(f2))))
  pr <- predict(fits, c(365, 730)); expect_equal(nrow(pr), 2 * length(fits)); expect_true("climate" %in% names(pr))
  bl <- b_life(fits, p = 10); expect_equal(nrow(bl), length(fits)); expect_true("climate" %in% names(bl))
  # groups with too few failures are skipped with a message
  v0 <- iv_small$vin[iv_small$failed == 0 & iv_small$event_number == 1][1]            # a vehicle that never claimed
  tiny <- iv_small; tiny$g <- ifelse(tiny$vin == v0, "tiny", "rest")
  expect_message(ft <- fit_weibull(tiny, by = "g"), "skipped")
  expect_equal(names(ft), "rest")
  # Weibayes: beta fixed, closed-form eta on exact/right data
  wb <- fit_weibull(iv_small, beta_fixed = 1.5)
  expect_equal(wb$beta, 1.5); expect_equal(attr(logLik(wb), "df"), 1L)
  ld <- as.data.frame(as_lifedata(iv_small))
  expect_equal(wb$eta, (sum(ld$lower^1.5) / sum(ld$type == "exact"))^(1 / 1.5))
  expect_output(print(wb), "Weibayes")
  # zero failures: the one-sided lower bound
  none <- iv_small[iv_small$failed == 0, ][1:200, ]
  z <- fit_weibull(none, beta_fixed = 1.5, conf_level = 0.9)
  expect_true(z$zero_failure_bound)
  expect_equal(z$eta, (sum(none$runtime_days^1.5) / (-log(0.1)))^(1 / 1.5))
  expect_error(fit_weibull(none), "at least 2")
  expect_error(fit_weibull(iv_small, time = "nope"), "nope")
})

test_that("interval-censored, weighted and left-truncated life data fit the same truth", {
  ld <- as_lifedata(iv_small)
  f_exact <- fit_weibull(ld)
  expect_equal(f_exact$beta, fit_small$beta); expect_equal(f_exact$eta, fit_small$eta)
  # bin the exact times to 30-day intervals: the fit barely moves
  d <- as.data.frame(ld)
  binned <- d; w <- 30
  binned$upper <- ifelse(d$type == "exact", (floor(d$lower / w) + 1) * w, Inf)
  binned$lower <- ifelse(d$type == "exact", floor(d$lower / w) * w, d$lower)
  binned$type <- ifelse(d$type == "exact", "interval", "right")
  binned$type[binned$type == "interval" & binned$lower <= 0] <- "left"
  f_int <- fit_weibull(new_lifedata(binned))
  expect_lt(abs(f_int$beta - f_exact$beta) / f_exact$beta, 0.05); expect_lt(abs(log(f_int$eta / f_exact$eta)), 0.05)
  # weights: duplicating rows equals weighting them
  dup <- new_lifedata(rbind(d, d)); wt <- d; wt$weight <- 2
  expect_equal(fit_weibull(dup)$beta, fit_weibull(new_lifedata(wt))$beta, tolerance = 1e-6)
  expect_equal(fit_weibull(dup)$loglik, fit_weibull(new_lifedata(wt))$loglik, tolerance = 1e-6)
  # left truncation: condition every unit on surviving to 100 days and drop what failed before; the truth is unchanged
  tr <- d[d$lower > 100, ]; tr$trunc <- 100
  f_tr <- fit_weibull(new_lifedata(tr))
  expect_lt(abs(log(f_tr$eta / f_exact$eta)), 0.1); expect_lt(abs(f_tr$beta - f_exact$beta) / f_exact$beta, 0.15)
  # the analytic gradient matches a numerical one
  code <- type_to_code(binned$type); th <- c(log(1.3), log(2400))
  num <- vapply(1:2, function(k) { e <- c(0, 0); e[k] <- 1e-6
    (weibull_nll(th + e, binned$lower, binned$upper, binned$weight, binned$trunc, code) - weibull_nll(th - e, binned$lower, binned$upper, binned$weight, binned$trunc, code)) / 2e-6 }, numeric(1))
  expect_equal(weibull_nll_grad(th, binned$lower, binned$upper, binned$weight, binned$trunc, code), num, tolerance = 1e-4)
})

test_that("likelihood-ratio bounds bracket the estimate and widen with fewer failures", {
  lr <- lr_confint(fit_small, p = c(1, 10))
  expect_equal(lr$b_life, c("B1", "B10"))
  expect_true(all(lr$lower < lr$estimate & lr$estimate < lr$upper))
  fb <- b_life(fit_small, p = c(1, 10))
  expect_lt(abs(log(lr$lower[2] / fb$lower[2])), 0.1)                 # close to Fisher on a large sample
  small <- fit_weibull(iv_small[iv_small$site == "S01", ])
  lr_s <- lr_confint(small, p = 10)
  expect_gt(lr_s$upper / lr_s$lower, lr$upper[2] / lr$lower[2])
})

test_that("compare_fits gives ratios with bounds and the two likelihood-ratio tests", {
  fits <- fit_weibull(iv_small, by = "climate")
  cmp <- compare_fits(fits, ref = "Cfa")
  expect_s3_class(cmp, "fit_comparison")
  expect_equal(cmp$ratios$eta_ratio[cmp$ratios$group == "Cfa"], 1)
  expect_true(all(cmp$ratios$eta_lower < cmp$ratios$eta_ratio & cmp$ratios$eta_ratio < cmp$ratios$eta_upper))
  expect_gt(cmp$ratios$eta_ratio[cmp$ratios$group == "BWh"], 1)
  expect_equal(cmp$tests$df, c(2 * (length(fits) - 1), length(fits) - 1))
  expect_lt(cmp$tests$p[1], 0.01)                                     # the sites differ
  expect_gt(cmp$tests$p[2], cmp$tests$p[1])                           # one mechanism: parallel lines fit much better than one line
  expect_output(print(cmp), "fit comparison")
  expect_error(compare_fits(fits, ref = "nope"), "ref")
})
