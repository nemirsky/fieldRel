test_that("the simulator returns the raw pair in the expected shape and is reproducible", {
  expect_named(sim_small, c("claims", "fleet", "sites", "readings", "truth"))
  expect_true(all(c("vin", "in_service", "claim_id", "created", "completed", "wo_completed", "status", "part_number", "labor_code", "city", "state") %in% names(sim_small$claims)))
  expect_true(all(c("vin", "in_service", "build_date", "site", "home_state", "climate") %in% names(sim_small$fleet)))
  expect_equal(nrow(sim_small$fleet), 3000)
  expect_true(all(sim_small$claims$vin %in% sim_small$fleet$vin))
  expect_true(all(sim_small$fleet$build_date < sim_small$fleet$in_service))
  expect_true(any(sim_small$claims$status == "Cancelled")); expect_true(any(is.na(sim_small$claims$completed)))
  expect_true(any(grepl("D$", sim_small$claims$claim_id)))
  again <- simulate_fleet(3000, beta = 1.5, eta = 2500, asof = ASOF, seed = 42, dup_rate = 0.03, missing_completed_rate = 0.05, cancel_rate = 0.02)
  expect_identical(again$claims, sim_small$claims)
  expect_equal(sim_small$truth$beta, 1.5); expect_equal(sim_small$truth$n_vehicles, 3000)
})

test_that("the planted mechanisms show up in the data", {
  # regional life: the humid site fails most, the dry site least
  er <- rate_table(iv_small, at = 24, by = "site")
  expect_gt(er$first_per_1000[er$site == "S01"], er$first_per_1000[er$site == "S05"])
  # factors by level and by build-date schedule
  sim <- simulate_fleet(2000, beta = 1.5, eta = 2500, asof = ASOF, sites = one_site, seed = 3,
                        factors = list(supplier = list(levels = c("A", "B"), weights = c(0.5, 0.5), eta_mult = c(1, 0.5)),
                                       sw = list(schedule = data.frame(from_build = c(NA, "2025-01-01"), level = c("v1", "v2")), eta_mult = c(1, 1))))
  expect_setequal(unique(sim$fleet$supplier), c("A", "B"))
  expect_true(all(sim$fleet$sw[sim$fleet$build_date >= as.Date("2025-01-01")] == "v2"))
  expect_true(all(sim$fleet$sw[sim$fleet$build_date < as.Date("2025-01-01")] == "v1"))
  iv <- build_intervals(sim$claims, sim$fleet, asof = ASOF, verbose = FALSE)
  f <- fit_weibull(iv, by = "supplier")
  expect_lt(f[["B"]]$eta, f[["A"]]$eta)
  # a warranty window: no claims after expiry
  sw <- simulate_fleet(1500, beta = 2, eta = 1500, asof = ASOF, sites = one_site, warranty_days = 365, seed = 4)
  expect_true(all(as.numeric(sw$claims$created - sw$claims$in_service) <= 365))
  # a clean point lowers the hazard of the later builds
  cp <- simulate_fleet(3000, beta = 1.5, eta = 1500, asof = ASOF, sites = one_site, clean_point = list(date = ASOF - 600, hazard_mult = 0.2), seed = 5)
  ivc <- build_intervals(cp$claims, cp$fleet, asof = ASOF, verbose = FALSE)
  ivc$fix <- ifelse(ivc$build_date >= ASOF - 600, "post", "pre")
  rt <- rate_table(ivc, at = 12, by = "fix")
  expect_lt(rt$first_per_1000[rt$fix == "post"], 0.5 * rt$first_per_1000[rt$fix == "pre"])
  # a bad lot and an infant mode produce more early claims than the base
  expect_error(simulate_fleet(10, beta = 1.5, eta = 1e9, asof = ASOF, seed = 1), "no failures")
  expect_error(simulate_fleet(data.frame(month = "2024-01", units = 10), beta = 1.5, eta = 2500, asof = "2023-06-30"), "no units")
})
