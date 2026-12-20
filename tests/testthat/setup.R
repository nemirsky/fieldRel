# Shared fixtures: a small simulated fleet, built once per test run.
ASOF <- as.Date("2026-09-16")
sim_small <- simulate_fleet(3000, beta = 1.5, eta = 2500, asof = ASOF, seed = 42, dup_rate = 0.03, missing_completed_rate = 0.05, cancel_rate = 0.02)
iv_small <- build_intervals(sim_small$claims, sim_small$fleet, asof = ASOF, keep = c("city", "state"), verbose = FALSE)
fit_small <- fit_weibull(iv_small)
one_site <- data.frame(site = "S1", city = "X", state = "XX", climate = "Cfa", weight = 1, eta_mult = 1, stringsAsFactors = FALSE)
