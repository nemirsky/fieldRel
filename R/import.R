# Getting a warranty extract into the shape build_intervals() expects:
# read a file, guess which column is which, rename, and check the data health.

role_aliases <- function() {
  list(
    vin = c("vin", "vehicleid", "vehicle", "unitid", "unit", "serial", "serialnumber", "assetid", "chassis", "vehicleidentificationnumber"),
    in_service = c("inservice", "inservicedate", "warrantystart", "warrantystartdate", "deliverydate", "delivered", "startdate",
                   "soldon", "saledate", "retaildate", "commissioned", "entryintoservice", "installdate", "firstuse"),
    claim_id = c("claimid", "claim", "claimnumber", "srnumber", "servicerequest", "servicerequestnumber", "ticket", "ticketid",
                 "workorder", "workordernumber", "ronumber", "repairorder", "casenumber", "id"),
    created = c("created", "createddate", "claimdate", "opendate", "opened", "reporteddate", "failuredate", "dateoffailure",
                "incidentdate", "eventdate", "dateopened", "repairdate", "claimcreated"),
    completed = c("completed", "completeddate", "closeddate", "closed", "repaircompleted", "fixeddate", "resolveddate",
                  "dateclosed", "completiondate", "finished"),
    wo_completed = c("wocompleted", "wocompleteddate", "workordercompleted", "workordercloseddate"),
    status = c("status", "claimstatus", "ticketstatus"),
    part_number = c("partnumber", "partno", "pn", "failedpart", "failedpartnumber", "causalpart", "material"),
    labor_code = c("laborcode", "labourcode", "operation", "opcode", "repaircode"),
    build_date = c("builddate", "productiondate", "manufacturedate", "mfgdate", "assemblydate"),
    city = c("city", "servicecity", "dealercity", "location"),
    state = c("state", "province", "region", "servicestate", "dealerstate", "stateprovince"))
}

norm_name <- function(x) gsub("[^a-z0-9]", "", tolower(x))

#' Guess which column plays which role
#'
#' Warranty extracts name the same things in a hundred ways. This looks at the
#' column names (and, for date roles, the values) and proposes a mapping to the
#' names [build_intervals()] expects: `vin`, `in_service`, `claim_id`,
#' `created`, `completed`, `wo_completed`, `status`, `part_number`,
#' `labor_code`, `build_date`, `city`, `state`. Always read the proposal before
#' using it; a name match is a guess.
#'
#' @param x A data frame (claims or roster).
#' @return A named character vector `role = column` of class `column_guess`,
#'   with unmatched roles left out and unmatched columns listed in the print.
#' @seealso [rename_columns()], [read_claims_file()]
#' @export
#' @examples
#' odd <- data.frame(VehicleID = "A", SR_Number = "1", Open_Date = "2024-01-01",
#'                   Closed_Date = "2024-01-03", Pay = "W")
#' guess_columns(odd)
#' rename_columns(odd, guess_columns(odd))
guess_columns <- function(x) {
  x <- as.data.frame(x)
  nm <- names(x); key <- norm_name(nm)
  al <- role_aliases()
  used <- character(0); out <- character(0)
  # exact alias matches first, then alias-as-substring, so "sr_created_date" still finds created
  for (pass in 1:2) {
    for (role in names(al)) {
      if (role %in% names(out)) next
      hits <- if (pass == 1) which(key %in% al[[role]] & !nm %in% used) else which(vapply(key, function(k) any(vapply(al[[role]], function(a) nchar(a) >= 4 && grepl(a, k, fixed = TRUE), logical(1))), logical(1)) & !nm %in% used)
      if (role %in% c("in_service", "created", "completed", "wo_completed", "build_date")) {        # a date role must hold dates
        hits <- hits[vapply(hits, function(i) { d <- as_date_safe(x[[i]]); any(!is.na(d)) }, logical(1))]
      }
      if (length(hits)) { out[role] <- nm[hits[1]]; used <- c(used, nm[hits[1]]) }
    }
  }
  structure(out, class = "column_guess", unmatched = setdiff(nm, used))
}

#' @export
print.column_guess <- function(x, ...) {
  cat("column guess (role = column):\n")
  if (length(x)) for (r in names(x)) cat(sprintf("  %-13s = %s\n", r, x[[r]])) else cat("  nothing recognised\n")
  um <- attr(x, "unmatched")
  if (length(um)) cat("  not mapped:", paste(um, collapse = ", "), "\n")
  miss <- setdiff(c("vin", "created"), names(x))
  if (length(miss)) cat("  still needed for build_intervals():", paste(miss, collapse = ", "), "\n")
  invisible(x)
}

#' Rename columns to the standard roles
#'
#' @param x A data frame.
#' @param map A named vector `role = column` ([guess_columns()] output, or
#'   written by hand: `c(vin = "VehicleID", created = "Open_Date")`).
#' @return `x` with the mapped columns renamed; other columns untouched.
#' @export
rename_columns <- function(x, map) {
  x <- as.data.frame(x)
  map <- unclass(map)
  map <- map[map %in% names(x)]
  names(x)[match(map, names(x))] <- names(map)
  x
}

#' Read a claims or roster file
#'
#' Reads a CSV, TSV or Excel file (Excel needs the **openxlsx** package),
#' trims the column names, guesses the roles with [guess_columns()] and renames
#' the columns to them, and parses the date roles. Says what it did.
#'
#' @param path File path (`.csv`, `.tsv`, `.txt`, `.xlsx`).
#' @param map Optional mapping `role = column` to use instead of the guess.
#' @param sheet Excel sheet (name or number).
#' @param guess Guess and rename the columns (`TRUE`) or return the raw table.
#' @param verbose Print the mapping.
#' @param ... Passed to `utils::read.csv()` / `utils::read.delim()`.
#' @return A data frame ready for [build_intervals()] or [check_claims()].
#' @export
#' @examples
#' f <- tempfile(fileext = ".csv")
#' write.csv(camera_claims, f, row.names = FALSE)
#' cl <- read_claims_file(f)
#' str(cl[, 1:5])
read_claims_file <- function(path, map = NULL, sheet = 1, guess = TRUE, verbose = TRUE, ...) {
  if (!file.exists(path)) stop("file not found: ", path, call. = FALSE)
  ext <- tolower(tools::file_ext(path))
  x <- if (ext %in% c("xlsx", "xlsm", "xls")) {
    if (!requireNamespace("openxlsx", quietly = TRUE)) stop("reading Excel needs the openxlsx package: install.packages(\"openxlsx\")", call. = FALSE)
    openxlsx::read.xlsx(path, sheet = sheet, detectDates = TRUE)
  } else if (ext %in% c("tsv", "txt", "tab")) {
    utils::read.delim(path, stringsAsFactors = FALSE, check.names = FALSE, ...)
  } else {
    utils::read.csv(path, stringsAsFactors = FALSE, check.names = FALSE, ...)
  }
  names(x) <- trimws(names(x))
  for (cn in names(x)) if (is.character(x[[cn]])) x[[cn]] <- trimws(x[[cn]])
  if (!guess) return(x)
  map <- map %||% guess_columns(x)
  x <- rename_columns(x, map)
  for (role in intersect(c("in_service", "created", "completed", "wo_completed", "build_date"), names(x))) x[[role]] <- as_date_safe(x[[role]])
  if (verbose) {
    cat(sprintf("read %s rows x %s columns from %s\n", fmt_n(nrow(x)), ncol(x), basename(path)))
    print(structure(unclass(map), class = "column_guess", unmatched = attr(map, "unmatched")))
  }
  x
}

#' Check a claims table before building intervals
#'
#' The data-health report: unparsed or missing dates, completed before created,
#' claims in the future, duplicate claim ids, vehicles not on the roster and
#' roster vehicles without an in-service date, the share of claims without a
#' completed date, and the turnaround distribution.
#'
#' @param claims A claims data frame with the standard column names (see
#'   [guess_columns()]).
#' @param fleet Optional roster.
#' @param asof The as-of date (claims after it are flagged).
#' @param verbose Print the report.
#' @return A list of class `claims_check` with the counts and the offending rows
#'   (`problems`).
#' @export
#' @examples
#' ck <- check_claims(camera_claims, camera_fleet, asof = "2026-06-30")
#' names(ck)
check_claims <- function(claims, fleet = NULL, asof = NULL, verbose = TRUE) {
  claims <- as.data.frame(claims)
  check_cols(claims, c("vin", "created"), "`claims`")
  cr <- as_date_safe(claims$created); cr_chr <- trimws(as.character(claims$created))
  asof <- as_date_safe(asof %||% max(cr, na.rm = TRUE))
  out <- list(rows = nrow(claims), asof = asof)
  out$created_missing <- sum(is.na(cr_chr) | cr_chr == "")
  out$created_unparsed <- sum(is.na(cr) & !(is.na(cr_chr) | cr_chr == ""))
  out$future_claims <- sum(cr > asof, na.rm = TRUE)
  if ("completed" %in% names(claims)) {
    co <- as_date_safe(claims$completed)
    out$completed_missing_share <- mean(is.na(co))
    out$completed_before_created <- sum(co < cr, na.rm = TRUE)
    turn <- as.numeric(co - cr); turn <- turn[!is.na(turn) & turn >= 0]
    out$turnaround_quantiles <- if (length(turn)) stats::quantile(turn, c(0.5, 0.9, 0.99), names = TRUE) else NULL
  }
  if ("claim_id" %in% names(claims)) out$duplicate_claim_ids <- sum(duplicated(claims$claim_id[!is.na(claims$claim_id)]))
  if ("status" %in% names(claims)) out$status_counts <- table(claims$status, useNA = "ifany")
  if (!is.null(fleet)) {
    fleet <- as.data.frame(fleet)
    check_cols(fleet, c("vin", "in_service"), "`fleet`")
    fi <- as_date_safe(fleet$in_service)
    out$roster_vehicles <- nrow(fleet)
    out$roster_without_in_service <- sum(is.na(fi))
    out$roster_duplicate_vins <- sum(duplicated(fleet$vin))
    out$claims_not_on_roster <- sum(!claims$vin %in% fleet$vin)
    out$claims_before_in_service <- sum(cr < fi[match(claims$vin, fleet$vin)], na.rm = TRUE)
  }
  out$problems <- claims[(is.na(cr) & !(is.na(cr_chr) | cr_chr == "")) | (cr > asof) %in% TRUE |
                           (if ("completed" %in% names(claims)) (as_date_safe(claims$completed) < cr) %in% TRUE else FALSE), , drop = FALSE]
  class(out) <- "claims_check"
  if (verbose) print(out)
  invisible(out)
}

#' @export
print.claims_check <- function(x, ...) {
  cat(sprintf("<claims check> %s rows, as of %s\n", fmt_n(x$rows), format(x$asof)))
  flag <- function(n, text) cat(sprintf("  %s %-38s %s\n", if (isTRUE(n > 0)) "!" else " ", text, fmt_n(n)))
  flag(x$created_missing, "created date missing"); flag(x$created_unparsed, "created date not parseable")
  flag(x$future_claims, "claims after the as-of date")
  if (!is.null(x$completed_missing_share)) {
    cat(sprintf("    %-38s %.1f%%\n", "completed date missing", 100 * x$completed_missing_share))
    flag(x$completed_before_created, "completed before created")
    if (!is.null(x$turnaround_quantiles)) cat(sprintf("    %-38s %s days\n", "turnaround (median / p90 / p99)", paste(round(x$turnaround_quantiles), collapse = " / ")))
  }
  if (!is.null(x$duplicate_claim_ids)) flag(x$duplicate_claim_ids, "duplicate claim ids")
  if (!is.null(x$roster_vehicles)) {
    cat(sprintf("    %-38s %s\n", "roster vehicles", fmt_n(x$roster_vehicles)))
    flag(x$roster_without_in_service, "roster rows without in-service date"); flag(x$roster_duplicate_vins, "duplicate vins on the roster")
    flag(x$claims_not_on_roster, "claims whose vehicle is not on the roster"); flag(x$claims_before_in_service, "claims before the in-service date")
  }
  if (!is.null(x$status_counts)) cat("    status:", paste(sprintf("%s = %s", names(x$status_counts), as.integer(x$status_counts)), collapse = ", "), "\n")
  if (nrow(x$problems)) cat(sprintf("  %s problem rows in $problems\n", fmt_n(nrow(x$problems))))
  invisible(x)
}
