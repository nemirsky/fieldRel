claims_h <- data.frame(vin = c("A", "A", "B", "D", "D"), claim_id = c("c1", "c2", "c3", "d1", "d2"),
                       created = c("2024-06-01", "2025-02-10", "2025-01-05", "2024-05-01", "2024-05-10"),
                       completed = c("2024-06-05", "2025-02-12", NA, "2024-05-03", "2024-05-12"),
                       city = c("Miami", "Miami", "Tampa", "Denver", "Denver"), stringsAsFactors = FALSE)
fleet_h <- data.frame(vin = c("A", "B", "C", "D"), in_service = c("2024-01-10", "2024-03-01", "2024-05-20", "2024-02-01"),
                      site = c("S01", "S02", "S03", "S04"), stringsAsFactors = FALSE)
asof_h <- as.Date("2026-06-30")

test_that("the cascade follows the rules on a hand-made example", {
  iv <- build_intervals(claims_h, fleet_h, asof = asof_h, keep = "city", verbose = FALSE)
  expect_s3_class(iv, "fr_intervals")
  expect_equal(attr(iv, "asof"), asof_h)
  a <- iv[iv$vin == "A", ]
  expect_equal(a$event_number, 1:3)
  expect_equal(as.character(a$interval_start), c("2024-01-10", "2024-06-05", "2025-02-12"))     # original: in-service; replacements: completed
  expect_equal(as.character(a$interval_end), c("2024-06-01", "2025-02-10", "2026-06-30"))       # ends: next created; last: as-of
  expect_equal(a$failed, c(1L, 1L, 0L)); expect_equal(a$censor, 1L - a$failed)
  expect_equal(a$runtime_days, as.integer(a$interval_end - a$interval_start))
  expect_equal(a$days_down, c(4L, 2L, NA))
  expect_equal(a$start_source, c("in-service", "completed", "completed"))
  expect_equal(a$city, c("Miami", "Miami", "Miami"))                                           # failing claim, then the installing claim
  # B: no completed date -> created + median turnaround; the tickets' turnarounds are 4, 2, 2, 2 days -> median 2
  b <- iv[iv$vin == "B", ]
  expect_equal(nrow(b), 2)
  expect_equal(b$start_source[2], "created + median turnaround (2 d)")
  expect_equal(as.character(b$interval_start[2]), as.character(as.Date("2025-01-05") + 2))
  # C: never claimed -> one censored row from the roster
  cc <- iv[iv$vin == "C", ]
  expect_equal(nrow(cc), 1); expect_equal(cc$failed, 0L); expect_equal(as.character(cc$interval_start), "2024-05-20"); expect_true(is.na(cc$city))
  # D: the second ticket 7 days after the first completed is the same failure
  d <- iv[iv$vin == "D", ]
  expect_equal(nrow(d), 2); expect_equal(d$claim_id[1], "d1+d2"); expect_equal(as.character(d$interval_start[2]), "2024-05-12")
  expect_equal(summary(iv)$merged_duplicates, 1L)
  expect_true("site" %in% names(iv))                                                            # roster columns ride along
  expect_equal(iv$site[iv$vin == "C"], "S03")
  expect_equal(summary(iv)$overlaps_within_vin, 0L)
  expect_output(print(iv), "<intervals>")
  expect_output(print(summary(iv)), "events 1..6")
})

test_that("cancelled tickets, part filters, missing ids and claim-only in-service dates are handled", {
  cl <- claims_h; cl$status <- c("Closed", "Cancelled", "Closed", "Closed", "Closed"); cl$part_number <- c("CAM-1", "CAM-1", "OTHER", "CAM-1", "CAM-1")
  iv <- build_intervals(cl, fleet_h, asof = asof_h, part_pattern = "^CAM", verbose = FALSE)
  expect_equal(nrow(iv[iv$vin == "A", ]), 2)                       # c2 cancelled
  expect_equal(nrow(iv[iv$vin == "B", ]), 1)                       # c3 is another part: B is censored
  expect_equal(summary(iv)$cancelled_rows, 1L); expect_equal(summary(iv)$rows_not_matching_part, 1L)
  no_id <- claims_h[, setdiff(names(claims_h), "claim_id")]
  expect_message(capture.output(iv2 <- build_intervals(no_id, fleet_h, asof = asof_h)), "treated as one claim")
  expect_equal(sum(iv2$failed), 4)                                  # d1 and d2 still merge by date
  # no roster: in-service from the claim rows
  cl3 <- claims_h; cl3$in_service <- c("2024-01-10", "2024-01-10", "2024-03-01", "2024-02-01", "2024-02-01")
  iv3 <- build_intervals(cl3, asof = asof_h, verbose = FALSE)
  expect_setequal(unique(iv3$vin), c("A", "B", "D"))
  expect_equal(nrow(iv3[iv3$vin == "A", ]), 3)
  expect_message(capture.output(build_intervals(claims_h, fleet_h)), "latest claim date")
})

test_that("the warranty window and roster exit dates end the observation early", {
  iv <- build_intervals(claims_h, fleet_h, asof = asof_h, warranty_days = 365, verbose = FALSE)
  expect_true(all(as.numeric(iv$interval_end - iv$in_service) <= 365))
  a <- iv[iv$vin == "A", ]
  expect_equal(nrow(a), 2)                                          # c2 (day 397) is beyond the warranty
  expect_equal(a$failed, c(1L, 0L))
  expect_equal(attr(iv, "warranty_days"), 365); expect_equal(summary(iv)$claims_beyond_warranty, 1L)
  fl <- fleet_h; fl$observation_end <- c(NA, NA, "2025-01-01", NA)
  iv2 <- build_intervals(claims_h, fl, asof = asof_h, verbose = FALSE)
  expect_equal(as.character(iv2$interval_end[iv2$vin == "C"]), "2025-01-01")
  expect_equal(summary(iv2)$vehicles_left_fleet, 1L)
})

test_that("the simulated fleet rebuilds cleanly and the QA block reads right", {
  qa <- summary(iv_small)
  expect_equal(qa$overlaps_within_vin, 0L)
  expect_true(all(iv_small$runtime_days > 0))
  expect_true(all(iv_small$failed + iv_small$censor == 1))
  expect_equal(qa$fleet_vins_with_in_service, nrow(sim_small$fleet))
  expect_equal(length(unique(iv_small$vin)), nrow(sim_small$fleet))          # every roster vehicle has a row
  expect_gt(qa$censored_share, 0.5)
  expect_true(qa$event_counts[1] == nrow(sim_small$fleet))
  expect_true(all(diff(qa$event_counts) <= 0))
  expect_gt(qa$merged_duplicates, 0); expect_gt(qa$cancelled_rows, 0)
  # replacements start at the completed date except where it was missing
  repl <- iv_small[iv_small$event_number > 1, ]
  expect_true(all(repl$start_source %in% c("completed", "wo_completed") | grepl("median turnaround", repl$start_source)))
  expect_lt(qa$imputed_start_share, 0.1)
  expect_true(all(c("city", "state", "site", "climate", "build_date") %in% names(iv_small)))
  # tibbles and factors work
  skip_if_not_installed("tibble")
  tb <- tibble::as_tibble(sim_small$claims); tb$status <- factor(tb$status)
  iv_t <- build_intervals(tb, tibble::as_tibble(sim_small$fleet), asof = ASOF, verbose = FALSE)
  expect_equal(nrow(iv_t), nrow(iv_small))
})

test_that("as_intervals adopts a table, censor_at rewinds it and subsetting keeps the attributes", {
  raw <- as.data.frame(iv_small)[, c("vin", "in_service", "interval_start", "interval_end", "failed")]
  iv <- as_intervals(raw, asof = ASOF)
  expect_s3_class(iv, "fr_intervals")
  expect_equal(nrow(iv), nrow(iv_small)); expect_equal(sum(iv$failed), sum(iv_small$failed))
  expect_equal(iv$event_number, iv_small$event_number)
  expect_equal(attr(iv, "asof"), ASOF)
  bad <- raw; bad$interval_end[1:3] <- bad$interval_start[1:3] - 5; bad$interval_start[4] <- NA
  expect_message(iv_b <- as_intervals(bad, asof = ASOF), "dropped 1 row")
  expect_equal(nrow(iv_b), nrow(raw) - 4); expect_equal(summary(iv_b)$dropped_runtime_le_0, 3L)
  early <- censor_at(iv_small, ASOF - 365)
  expect_equal(attr(early, "asof"), ASOF - 365)
  expect_true(all(early$interval_end <= ASOF - 365)); expect_true(all(early$runtime_days > 0))
  expect_lt(sum(early$failed), sum(iv_small$failed))
  expect_true(all(is.na(early$claim_id[early$failed == 0])))
  expect_error(censor_at(iv_small, ASOF + 1), "later")
  sub <- iv_small[iv_small$site == "S01", ]
  expect_s3_class(sub, "fr_intervals"); expect_equal(attr(sub, "asof"), ASOF)
  expect_true(is.character(iv_small[, "vin"]))
  expect_equal(attr(head(iv_small), "asof"), ASOF)
  expect_equal(nrow(subset(iv_small, failed == 1)), sum(iv_small$failed))
})
