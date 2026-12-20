test_that("rate_table counts claims per 1,000 vehicles at ages, by group", {
  rt <- rate_table(iv_small, at = c(12, 24), by = "climate")
  expect_s3_class(rt, "rate_table")
  expect_true(all(c("climate", "at", "units", "exposed", "claims_first", "claims_all", "first_per_1000", "lower", "upper", "all_per_1000") %in% names(rt)))
  expect_equal(nrow(rt), 2 * length(unique(iv_small$climate)))
  expect_equal(sum(rt$units[rt$at == 12]), length(unique(iv_small$vin)))
  expect_true(all(rt$exposed <= rt$units)); expect_true(all(rt$claims_first <= rt$claims_all))
  expect_true(all(rt$lower <= rt$first_per_1000 & rt$first_per_1000 <= rt$upper, na.rm = TRUE))
  # the all-claims rate is a Nelson estimate (every observed vehicle stays in the denominator), the first-claim
  # rate is Kaplan-Meier (vehicles leave once they have failed): the counts are ordered, the two estimates need not be
  expect_true(all(rt$all_per_1000[rt$claims_all > 0] > 0))
  r24 <- rt[rt$at == 24, ]; r12 <- rt[rt$at == 12, ]
  expect_true(all(r24$first_per_1000 >= r12$first_per_1000))
  expect_gt(r24$first_per_1000[r24$climate == "Aw"], r24$first_per_1000[r24$climate == "BWh"])
  # the fleet-wide first-claim rate equals the Kaplan-Meier value on the event-1 rows
  all1 <- rate_table(iv_small, at = 12)
  km <- kaplan_meier(iv_small[iv_small$event_number == 1, ])
  expect_equal(all1$first_per_1000, 1000 * km_at(km, 12 * 30.4375)$F, tolerance = 1e-8)
  expect_output(print(rt), "rate table")
  expect_no_error(ggplot2::ggplot_build(plot(rt)))
})
