test_that("the MCF counts repeat claims per vehicle by age and compares groups", {
  m <- mcf(iv_small, by = "climate")
  expect_s3_class(m, "mcf_estimate")
  expect_true(all(c("group", "time", "n_risk", "events", "mcf", "se", "lower", "upper") %in% names(m)))
  expect_setequal(unique(m$group), unique(iv_small$climate))
  for (g in unique(m$group)) expect_true(all(diff(m$mcf[m$group == g]) >= 0))
  expect_true(all(m$lower <= m$mcf + 1e-12 & m$mcf <= m$upper + 1e-12))
  at <- mcf_at(m, c(12, 24))
  expect_equal(nrow(at), 2 * length(unique(m$group)))
  expect_gt(at$mcf[at$group == "Aw" & at$at == 24], at$mcf[at$group == "BWh" & at$at == 24])
  cmp <- mcf_compare(m, groups = c("Aw", "BWh"), at = c(12, 24))
  expect_equal(names(cmp)[2:3], c("mcf_Aw", "mcf_BWh")); expect_true(all(cmp$difference > 0)); expect_lt(cmp$p[2], 0.05)
  expect_error(mcf_compare(m, groups = c("Aw", "nope"), at = 12), "two groups")
  # the fleet MCF at an age is at least the first-claim share (counts every claim), and equals it when no vehicle repeats
  all_m <- mcf(iv_small, unit = "days")
  one <- iv_small[iv_small$event_number == 1, ]
  m1 <- mcf(one, unit = "days")
  km <- kaplan_meier(one)
  expect_true(all(m1$mcf >= km_at(km, m1$time)$F - 1e-9))                       # Nelson-Aalen H >= Kaplan-Meier F
  expect_gt(mcf_at(all_m, 730)$mcf, 0); expect_gt(sum(all_m$events), sum(m1$events))
  expect_output(print(m), "MCF"); expect_no_error(ggplot2::ggplot_build(plot(m))); expect_no_error(ggplot2::ggplot_build(plot(all_m)))
})

test_that("mcf() is the Nelson-Aalen estimate of the recurrent-event counting process (survival::survfit)", {
  skip_if_not_installed("survival")
  d <- as.data.frame(camera_intervals); d <- d[order(d$vin, d$event_number), ]
  d$tstop <- as.numeric(as.Date(d$interval_end) - as.Date(d$in_service))
  d$tstart <- stats::ave(d$tstop, d$vin, FUN = function(v) c(0, v[-length(v)]))       # continuous at-risk time on the vehicle clock
  d <- d[d$tstop > d$tstart, ]
  sf <- survival::survfit(survival::Surv(tstart, tstop, failed) ~ 1, data = d, id = vin, ctype = 1)
  m <- mcf(camera_intervals, unit = "days")
  i <- match(m$time, sf$time)
  expect_true(all(!is.na(i)))
  expect_equal(m$mcf, sf$cumhaz[i], tolerance = 1e-8)
  expect_equal(m$n_risk, sf$n.risk[i], tolerance = 0)
})
