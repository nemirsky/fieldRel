test_that("add_usage recovers the usage clock from readings and from a daily table", {
  sim <- simulate_fleet(800, beta = 2, eta = 60000, asof = ASOF, sites = one_site, usage_rate = list(mean = 50, sd_log = 0.5),
                        usage_driven = TRUE, seed = 7, dup_rate = 0, missing_completed_rate = 0, cancel_rate = 0)
  iv <- build_intervals(sim$claims, sim$fleet, asof = ASOF, verbose = FALSE)
  iv <- add_usage(iv, sim$readings, cols = "miles")
  expect_true(all(c("miles", "miles_cum", "miles_per_day") %in% names(iv)))
  expect_equal(attr(iv, "usage_cols"), "miles")
  expect_true(all(iv$miles >= 0, na.rm = TRUE))
  # the per-day rate matches the simulated rate (readings are exact multiples of it)
  expect_lt(median(abs(iv$miles_per_day / iv$miles_per_day_true - 1), na.rm = TRUE), 0.05)
  # the cumulative value at the end of a last interval that runs to the as-of date is the as-of reading
  # (a vehicle whose replacement would start after the as-of date ends on its claim date instead)
  last <- iv[!duplicated(iv$vin, fromLast = TRUE), ]
  last <- last[last$interval_end == ASOF, ]
  rd <- sim$readings[sim$readings$date == ASOF, ]
  expect_equal(last$miles_cum, rd$miles[match(last$vin, rd$vin)], tolerance = 1e-6)
  # on the mile clock the fit recovers the truth; on the day clock the mixture of drivers flattens the slope
  f_mi <- fit_weibull(iv, time = "miles", unit = "miles"); f_day <- fit_weibull(iv)
  expect_lt(abs(f_mi$beta - 2) / 2, 0.15); expect_lt(abs(log(f_mi$eta / 60000)), 0.1)
  expect_lt(f_day$beta, f_mi$beta)
  expect_equal(f_mi$unit, "miles")
  # a daily table gives the same clock
  daily <- do.call(rbind, lapply(split(sim$readings, sim$readings$vin), function(r) {
    r <- r[order(r$date), ]; data.frame(vin = r$vin[1], date = r$date[-1], miles = diff(r$miles))
  }))
  iv2 <- add_usage(build_intervals(sim$claims, sim$fleet, asof = ASOF, verbose = FALSE), daily, cols = "miles", source = "daily")
  last2 <- iv2[!duplicated(iv2$vin, fromLast = TRUE), ]; last2 <- last2[last2$interval_end == ASOF, ]
  expect_equal(last2$miles_cum, last$miles_cum, tolerance = 1e-6)
  # vehicles without readings get NA, with a message
  expect_message(add_usage(iv, sim$readings[sim$readings$vin != iv$vin[1], ], cols = "miles"), "no usage data")
  expect_error(add_usage(iv, sim$readings, cols = "km"), "km")
})
