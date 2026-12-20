test_that("guess_columns recognises the usual names and checks that date roles hold dates", {
  odd <- data.frame(VehicleID = c("A", "B"), SR_Number = c("1", "2"), Open_Date = c("2024-01-01", "2024-02-01"), Closed_Date = c("2024-01-03", NA),
                    Claim_Status = c("Closed", "Closed"), Dealer_City = c("Miami", "Tampa"), Notes = c("x", "y"), stringsAsFactors = FALSE)
  g <- guess_columns(odd)
  expect_s3_class(g, "column_guess")
  expect_equal(g[["vin"]], "VehicleID"); expect_equal(g[["claim_id"]], "SR_Number")
  expect_equal(g[["created"]], "Open_Date"); expect_equal(g[["completed"]], "Closed_Date")
  expect_equal(g[["status"]], "Claim_Status"); expect_equal(g[["city"]], "Dealer_City")
  expect_true("Notes" %in% attr(g, "unmatched"))
  expect_output(print(g), "vin")
  r <- rename_columns(odd, g)
  expect_true(all(c("vin", "claim_id", "created", "completed", "status", "city", "Notes") %in% names(r)))
  # a column called "created" that holds no dates is not taken as the created date
  bad <- data.frame(vin = "A", created = "pending", Claim_Date = "2024-01-01", stringsAsFactors = FALSE)
  expect_equal(guess_columns(bad)[["created"]], "Claim_Date")
  # the simulator's names map to themselves
  expect_equal(unname(guess_columns(camera_claims)[c("vin", "claim_id", "created", "completed")]), c("vin", "claim_id", "created", "completed"))
})

test_that("read_claims_file reads CSV and TSV, renames and parses dates", {
  f <- tempfile(fileext = ".csv")
  cl <- camera_claims[1:200, ]
  names(cl)[names(cl) == "vin"] <- "Vehicle ID"; names(cl)[names(cl) == "created"] <- "SR Created Date"
  write.csv(cl, f, row.names = FALSE)
  expect_output(x <- read_claims_file(f), "column guess")
  expect_true(all(c("vin", "created", "completed", "claim_id") %in% names(x)))
  expect_s3_class(x$created, "Date")
  expect_equal(nrow(x), 200)
  iv <- build_intervals(x, camera_fleet, asof = "2026-06-30", verbose = FALSE)
  expect_s3_class(iv, "fr_intervals")
  f2 <- tempfile(fileext = ".tsv"); write.table(cl, f2, sep = "\t", row.names = FALSE, quote = FALSE)
  expect_equal(nrow(read_claims_file(f2, verbose = FALSE)), 200)
  raw <- read_claims_file(f, guess = FALSE)
  expect_true("Vehicle ID" %in% names(raw))
  expect_error(read_claims_file("no/such/file.csv"), "not found")
})

test_that("check_claims counts the problems", {
  cl <- camera_claims[1:500, ]
  cl$created[1] <- as.Date("2030-01-01"); cl$completed[1] <- NA; cl$completed[2] <- cl$created[2] - 3
  cl <- rbind(cl, cl[3, ])
  ck <- check_claims(cl, camera_fleet, asof = "2026-06-30", verbose = FALSE)
  expect_s3_class(ck, "claims_check")
  expect_equal(ck$future_claims, 1); expect_equal(ck$completed_before_created, 1); expect_equal(ck$duplicate_claim_ids, 1)
  expect_equal(ck$claims_not_on_roster, 0); expect_equal(ck$roster_vehicles, nrow(camera_fleet))
  expect_gte(nrow(ck$problems), 2)
  expect_output(print(ck), "claims check")
  expect_output(check_claims(camera_claims, asof = "2026-06-30"), "turnaround")
})
