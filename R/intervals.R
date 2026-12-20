# From raw claims and a fleet roster to one row per part interval: the cascade
# for interim replacements, the QA block, and the small methods of the table.

#' Build the one-row-per-part-interval table from warranty claims
#'
#' The first step of every analysis here. Each row is one part on one vehicle,
#' from the day it started running to the day it failed (a claim) or the as-of
#' date (still running: censored). The rules, applied per vehicle to its claims
#' sorted by created date:
#' \enumerate{
#'   \item The original part runs from the in-service date to the first claim's
#'     created date (`failed = 1`). A vehicle with no claim gets one censored row
#'     from in-service to the as-of date, which is why the roster is needed:
#'     the vehicles without claims are the denominator.
#'   \item Replacement k runs from claim k's completed date (when the new part
#'     was installed) to claim k+1's created date. Down time between created and
#'     completed is not run time; it is kept as `days_down`.
#'   \item The last part runs from its install to the as-of date, censored.
#'   \item A missing completed date falls back to the work-order completed date,
#'     then to created + the median turnaround of the tickets that have both
#'     dates; a completed date earlier than its created date is treated as
#'     missing. `start_source` records which rule set each start.
#'   \item A second ticket created before the previous one was completed, or
#'     within `dedupe_days` after it, is the same failure and is merged.
#'   \item Intervals starting after the as-of date are dropped; claims after it
#'     become censored at it. With `warranty_days`, each vehicle is observed
#'     only to its warranty expiry, and with a roster `fleet_end` column only to
#'     the day it left the fleet.
#'   \item Rows with a run time of zero or less are dropped and counted.
#' }
#' Any roster column besides the id and the dates (site, build date, supplier,
#' ...) is carried onto every row of the vehicle; `keep` names claim columns to
#' carry from the failing claim.
#'
#' @param claims Data frame of claims, one or more rows per claim (parts and
#'   labour lines are collapsed to one row per `claim_id`).
#' @param fleet Data frame with one row per vehicle: the id, the in-service date
#'   and any attributes. Strongly recommended; without it only vehicles with a
#'   claim and an in-service date on the claim rows appear.
#' @param asof The data pull date (the day the fleet was last observed). Defaults
#'   to the latest claim date, with a message.
#' @param vin,in_service,claim_id,created,completed,wo_completed,status Column
#'   names in `claims`. Missing optional columns are simply not used; without a
#'   `claim_id` column every row is one claim.
#' @param cancel_values Status values that mark a cancelled or rejected ticket.
#' @param part_cols,part_pattern Keep only claims whose `part_cols` match the
#'   regular expression `part_pattern` (e.g. `"^CAM-2000"`), when the claims
#'   table holds several parts.
#' @param keep Claim columns to carry onto the intervals (from the failing claim;
#'   a still-running replacement carries the claim that installed it).
#' @param fleet_vin,fleet_start,fleet_end Column names in `fleet`; `fleet_end`
#'   is an optional date the vehicle left the fleet.
#' @param dedupe_days Tickets created within this many days after the previous
#'   ticket's completion are merged into it.
#' @param warranty_days Optional warranty length in days: each vehicle is
#'   observed only until it expires.
#' @param verbose Print the QA block.
#' @return A data frame of class `fr_intervals` with `vin`, `event_number`,
#'   `in_service`, `interval_start`, `interval_end`, `runtime_days`, `failed`,
#'   `censor` (`1 - failed`), `claim_id`, `claim_created`, `claim_completed`,
#'   `days_down`, `start_source`, the `keep` columns and the roster columns.
#'   Attributes: `asof`, `qa` (see [summary.fr_intervals()]), `warranty_days`.
#' @seealso [as_intervals()] for a table built elsewhere, [censor_at()],
#'   [nevada_chart()], [fit_weibull()], [at_risk()]
#' @export
#' @examples
#' claims <- data.frame(vin = c("A", "A", "B"), claim_id = c("c1", "c2", "c3"),
#'                      created = c("2024-06-01", "2025-02-10", "2025-01-05"),
#'                      completed = c("2024-06-05", "2025-02-12", NA))
#' fleet <- data.frame(vin = c("A", "B", "C"),
#'                     in_service = c("2024-01-10", "2024-03-01", "2024-05-20"))
#' iv <- build_intervals(claims, fleet, asof = "2026-06-30")
#' iv[, c("vin", "event_number", "interval_start", "interval_end", "runtime_days", "failed")]
#' # the packaged raw pair
#' iv <- build_intervals(camera_claims, camera_fleet, asof = "2026-06-30",
#'                       keep = c("city", "state"))
#' summary(iv)
build_intervals <- function(claims, fleet = NULL, asof = NULL,
                            vin = "vin", in_service = "in_service", claim_id = "claim_id",
                            created = "created", completed = "completed", wo_completed = "wo_completed",
                            status = "status", cancel_values = c("Cancelled", "Canceled", "Rejected", "Duplicate"),
                            part_cols = c("part_number", "labor_code"), part_pattern = NULL, keep = NULL,
                            fleet_vin = vin, fleet_start = in_service, fleet_end = "observation_end",
                            dedupe_days = 14, warranty_days = NULL, verbose = TRUE) {
  claims <- as.data.frame(claims, stringsAsFactors = FALSE)
  check_cols(claims, c(vin, created), "`claims`")
  if (!is.null(warranty_days) && (!is.numeric(warranty_days) || length(warranty_days) != 1 || warranty_days <= 0))
    stop("`warranty_days` must be a single positive number", call. = FALSE)
  has <- function(col) !is.null(col) && length(col) == 1 && col %in% names(claims)
  keep <- keep %||% character(0)
  if (length(keep)) check_cols(claims, keep, "`claims` (keep)")
  if (!has(claim_id)) {
    claims[[claim_id]] <- sprintf("row%07d", seq_len(nrow(claims)))
    msg(verbose, "no `", claim_id, "` column: each claims row is treated as one claim")
  }
  qa <- list(input_rows = nrow(claims))

  # ---- 1. the part's claims only, cancelled tickets out ------------------------------
  if (has(status)) {
    drop <- tolower(trimws(as.character(claims[[status]]))) %in% tolower(cancel_values)
    qa$cancelled_rows <- sum(drop, na.rm = TRUE)
    claims <- claims[!(drop %in% TRUE), , drop = FALSE]
  } else qa$cancelled_rows <- 0L
  if (!is.null(part_pattern)) {
    pc <- intersect(part_cols, names(claims))
    if (!length(pc)) stop("`part_pattern` given but none of `part_cols` is in `claims`", call. = FALSE)
    is_part <- Reduce(`|`, lapply(pc, function(cn) grepl(part_pattern, as.character(claims[[cn]]), ignore.case = TRUE)))
    is_part[is.na(is_part)] <- FALSE
    qa$rows_not_matching_part <- sum(!is_part)
    claims <- claims[is_part, , drop = FALSE]
  } else qa$rows_not_matching_part <- 0L

  # ---- 2. one row per (vin, claim) -------------------------------------------------------
  cvin <- trimws(as.character(claims[[vin]])); cid <- trimws(as.character(claims[[claim_id]]))
  ccreated <- as_date_safe(claims[[created]])
  ok <- !is.na(cvin) & cvin != "" & !is.na(ccreated)
  qa$rows_without_vin_or_date <- sum(!ok)
  claims <- claims[ok, , drop = FALSE]; cvin <- cvin[ok]; cid <- cid[ok]; ccreated <- ccreated[ok]
  if (is.null(asof)) {
    asof <- max(ccreated)
    msg(verbose, "`asof` not given: using the latest claim date, ", format(asof), " (pass asof = the data pull date)")
  }
  asof <- as_date_safe(asof)
  if (length(asof) != 1 || is.na(asof)) stop("`asof` must be a single valid date", call. = FALSE)
  na_dates <- rep(as.Date(NA), nrow(claims))
  ccompleted <- if (has(completed)) as_date_safe(claims[[completed]]) else na_dates
  cwo <- if (has(wo_completed)) as_date_safe(claims[[wo_completed]]) else na_dates
  cinserv <- if (has(in_service)) as_date_safe(claims[[in_service]]) else na_dates
  key <- paste(cvin, cid, sep = "\r")
  first_idx <- !duplicated(key)
  grp <- match(key, key[first_idx])
  agg <- function(v, fun) as.numeric(tapply(as.numeric(v), grp, function(z) if (all(is.na(z))) NA_real_ else fun(z, na.rm = TRUE)))
  tick <- data.frame(vin = cvin[first_idx], id = cid[first_idx], stringsAsFactors = FALSE)
  tick$created <- agg(ccreated, min); tick$completed <- agg(ccompleted, max)
  tick$wo <- agg(cwo, max); tick$inserv <- agg(cinserv, min)
  keep_class <- list()
  for (cn in keep) {
    v <- claims[[cn]]
    if (is.factor(v)) v <- as.character(v)
    if (inherits(v, "POSIXt")) v <- as.Date(v, tz = "UTC")
    keep_class[[cn]] <- class(v)[1]
    if (inherits(v, "Date")) v <- as.numeric(v)
    tick[[cn]] <- unname(unlist(lapply(split(v, grp), first_non_missing)))
  }
  bad <- !is.na(tick$completed) & tick$completed < tick$created
  qa$completed_before_created <- sum(bad)
  tick$completed[bad] <- NA_real_
  tick$wo[!is.na(tick$wo) & tick$wo < tick$created] <- NA_real_
  qa$tickets <- nrow(tick)

  # ---- 3. in-service dates: the roster wins over the claim rows -------------------------
  inserv <- stats::setNames(tick$inserv, tick$vin)
  inserv <- inserv[!is.na(inserv) & !duplicated(names(inserv))]
  roster_extra <- NULL; roster_end <- NULL
  if (!is.null(fleet)) {
    fleet <- as.data.frame(fleet, stringsAsFactors = FALSE)
    check_cols(fleet, c(fleet_vin, fleet_start), "`fleet`")
    fv <- trimws(as.character(fleet[[fleet_vin]])); fd <- as_date_safe(fleet[[fleet_start]])
    okf <- !is.na(fv) & fv != "" & !is.na(fd)
    qa$roster_rows_without_date <- sum(!okf)
    dup <- duplicated(fv[okf])
    qa$roster_duplicate_vins <- sum(dup)
    fleet <- fleet[okf, , drop = FALSE][!dup, , drop = FALSE]; fv <- fv[okf][!dup]; fd <- fd[okf][!dup]
    inserv[fv] <- as.numeric(fd)
    if (!is.null(fleet_end) && fleet_end %in% names(fleet)) roster_end <- stats::setNames(as.numeric(as_date_safe(fleet[[fleet_end]])), fv)
    extra <- setdiff(names(fleet), c(fleet_vin, fleet_start, fleet_end))
    if (length(extra)) { roster_extra <- fleet[, extra, drop = FALSE]; rownames(roster_extra) <- fv }
  } else { qa$roster_rows_without_date <- 0L; qa$roster_duplicate_vins <- 0L }
  turns <- tick$completed - tick$created
  med_turn <- if (any(!is.na(turns))) as.integer(round(stats::median(turns, na.rm = TRUE))) else 0L
  turn_label <- sprintf("created + median turnaround (%d d)", med_turn)

  # ---- 4. per vehicle with claims: merge duplicates, resolve installs, cascade ------------
  tick <- tick[order(tick$vin, tick$created), , drop = FALSE]
  vins_t <- unique(tick$vin)
  parts <- split(tick, factor(tick$vin, levels = vins_t))
  asof_n <- as.numeric(asof)
  cnt <- c(merged = 0L, after_asof = 0L, le0 = 0L, no_inserv = 0L, beyond_warranty = 0L, left_fleet = 0L)
  acc <- vector("list", length(vins_t))
  for (ii in seq_along(vins_t)) {
    v <- vins_t[ii]; tk <- parts[[ii]]; n <- nrow(tk)
    cr <- tk$created; co <- tk$completed; wo <- tk$wo; ids <- tk$id
    keep_i <- rep(TRUE, n); last <- 1L
    if (n > 1) for (j in 2:n) {
      p_done <- if (!is.na(co[last])) co[last] else if (!is.na(wo[last])) wo[last] else cr[last]
      if (cr[j] <= p_done || (cr[j] - p_done) <= dedupe_days) {
        co[last] <- max_na(c(co[last], co[j])); wo[last] <- max_na(c(wo[last], wo[j]))
        ids[last] <- paste(ids[last], ids[j], sep = "+")
        keep_i[j] <- FALSE; cnt[["merged"]] <- cnt[["merged"]] + 1L
      } else last <- j
    }
    tk <- tk[keep_i, , drop = FALSE]; cr <- cr[keep_i]; co <- co[keep_i]; wo <- wo[keep_i]; ids <- ids[keep_i]
    m <- length(cr)
    inst <- ifelse(!is.na(co), co, ifelse(!is.na(wo), wo, cr + med_turn))
    src <- ifelse(!is.na(co), "completed", ifelse(!is.na(wo), "wo_completed", turn_label))
    days_down <- inst - cr
    start0 <- unname(inserv[v]); has_start <- length(start0) == 1 && !is.na(start0)
    if (!has_start) cnt[["no_inserv"]] <- cnt[["no_inserv"]] + 1L
    obs_end <- if (!is.null(warranty_days) && has_start) min(asof_n, start0 + warranty_days) else asof_n
    if (!is.null(roster_end) && !is.na(roster_end[v]) && roster_end[[v]] <= obs_end) { obs_end <- roster_end[[v]]; cnt[["left_fleet"]] <- cnt[["left_fleet"]] + 1L }
    if (!is.null(warranty_days)) cnt[["beyond_warranty"]] <- cnt[["beyond_warranty"]] + sum(cr > obs_end)
    b_start <- c(if (has_start) start0, inst)
    b_end <- c(if (has_start) cr[1], if (m > 1) cr[2:m], NA_real_)
    b_fail <- c(if (has_start) 1L, if (m > 1) 2:m, NA_integer_)
    b_src <- c(if (has_start) "in-service", src)
    ev <- seq_along(b_start)
    skip <- b_start > obs_end
    cnt[["after_asof"]] <- cnt[["after_asof"]] + sum(skip)
    failed <- !is.na(b_end) & b_end <= obs_end
    end <- ifelse(failed, b_end, obs_end)
    rt <- end - b_start
    le0 <- !skip & rt <= 0
    cnt[["le0"]] <- cnt[["le0"]] + sum(le0)
    okb <- !skip & !le0
    if (!any(okb)) next
    fi <- ifelse(failed, b_fail, NA_integer_)
    installer <- if (has_start) ev - 1L else ev
    src_row <- ifelse(failed, fi, ifelse(installer >= 1L, installer, NA_integer_))
    rec <- list(vin = rep(v, sum(okb)), event_number = ev[okb],
                in_service = rep(if (has_start) start0 else NA_real_, sum(okb)),
                interval_start = b_start[okb], interval_end = end[okb], runtime_days = rt[okb],
                failed = as.integer(failed[okb]), censor = as.integer(!failed[okb]),
                claim_id = ifelse(failed[okb], ids[fi[okb]], NA_character_),
                claim_created = ifelse(failed[okb], cr[fi[okb]], NA_real_),
                claim_completed = ifelse(failed[okb], inst[fi[okb]], NA_real_),
                days_down = ifelse(failed[okb], days_down[fi[okb]], NA_real_),
                start_source = b_src[okb])
    for (cn in keep) rec[[cn]] <- tk[[cn]][src_row[okb]]
    acc[[ii]] <- rec
  }
  acc <- acc[!vapply(acc, is.null, logical(1))]
  cols <- c("vin", "event_number", "in_service", "interval_start", "interval_end", "runtime_days",
            "failed", "censor", "claim_id", "claim_created", "claim_completed", "days_down", "start_source", keep)
  out_t <- if (length(acc)) as.data.frame(lapply(stats::setNames(cols, cols), function(cn) unlist(lapply(acc, `[[`, cn), use.names = FALSE)),
                                         stringsAsFactors = FALSE) else NULL

  # ---- 5. vehicles without a claim: one censored row each ----------------------------------
  quiet <- setdiff(names(inserv), vins_t)
  out_q <- NULL
  if (length(quiet)) {
    st <- unname(inserv[quiet])
    oe <- if (!is.null(warranty_days)) pmin(asof_n, st + warranty_days) else rep(asof_n, length(st))
    if (!is.null(roster_end)) { re <- unname(roster_end[quiet]); use <- !is.na(re) & re <= oe; cnt[["left_fleet"]] <- cnt[["left_fleet"]] + sum(use); oe[use] <- re[use] }
    skip <- st > asof_n
    cnt[["after_asof"]] <- cnt[["after_asof"]] + sum(skip)
    rt <- oe - st
    le0 <- !skip & rt <= 0
    cnt[["le0"]] <- cnt[["le0"]] + sum(le0)
    okq <- !skip & !le0
    if (any(okq)) {
      out_q <- data.frame(vin = quiet[okq], event_number = 1L, in_service = st[okq], interval_start = st[okq], interval_end = oe[okq],
                          runtime_days = rt[okq], failed = 0L, censor = 1L, claim_id = NA_character_, claim_created = NA_real_,
                          claim_completed = NA_real_, days_down = NA_real_, start_source = "in-service", stringsAsFactors = FALSE)
      for (cn in keep) out_q[[cn]] <- if (is.null(out_t)) NA else out_t[[cn]][NA_integer_]
    }
  }
  out <- rbind(out_t, out_q)
  if (is.null(out) || !nrow(out)) stop("no intervals could be built: check `asof` and the date columns", call. = FALSE)
  for (cn in c("in_service", "interval_start", "interval_end", "claim_created", "claim_completed")) out[[cn]] <- as.Date(as.numeric(out[[cn]]), origin = "1970-01-01")
  for (cn in names(keep_class)) if (keep_class[[cn]] == "Date") out[[cn]] <- as.Date(as.numeric(out[[cn]]), origin = "1970-01-01")
  out$runtime_days <- as.integer(round(out$runtime_days)); out$days_down <- as.integer(round(out$days_down))
  out$event_number <- as.integer(out$event_number)
  if (!is.null(roster_extra)) for (cn in names(roster_extra)) {
    nm <- if (cn %in% names(out)) paste0(cn, "_fleet") else cn
    out[[nm]] <- roster_extra[[cn]][match(out$vin, rownames(roster_extra))]
  }
  out <- out[order(out$vin, out$event_number), , drop = FALSE]
  rownames(out) <- NULL

  # ---- 6. QA ------------------------------------------------------------------------------
  ev_tab <- as.integer(table(factor(pmin(out$event_number, 6L), levels = 1:6)))
  repl <- out$event_number > 1
  qa <- c(qa, list(
    asof = asof, warranty_days = warranty_days, merged_duplicates = unname(cnt[["merged"]]), median_turnaround_days = med_turn,
    vins_with_tickets = length(vins_t), fleet_vins_with_in_service = length(inserv),
    vins_without_in_service_date = unname(cnt[["no_inserv"]]), intervals = nrow(out), failures = sum(out$failed), censored = sum(out$censor),
    censored_share = sum(out$censor) / nrow(out), event_counts = ev_tab,
    imputed_start_share = if (any(repl)) mean(out$start_source[repl] != "completed") else 0,
    dropped_runtime_le_0 = unname(cnt[["le0"]]), intervals_starting_after_asof = unname(cnt[["after_asof"]]),
    claims_beyond_warranty = unname(cnt[["beyond_warranty"]]), vehicles_left_fleet = unname(cnt[["left_fleet"]]),
    max_runtime_days = max(out$runtime_days), overlaps_within_vin = count_overlaps(out)))
  attr(out, "asof") <- asof; attr(out, "qa") <- qa; attr(out, "warranty_days") <- warranty_days
  class(out) <- c("fr_intervals", "data.frame")
  if (verbose) print(summary(out))
  out
}

count_overlaps <- function(out) {
  if (nrow(out) < 2) return(0L)
  same <- out$vin[-1] == out$vin[-nrow(out)]
  sum(same & as.numeric(out$interval_start[-1]) < as.numeric(out$interval_end[-nrow(out)]))
}

#' Adopt an intervals table built elsewhere
#'
#' When the cascade has already been run (in SQL, or by another tool), this
#' attaches the class and attributes the rest of the package expects. The
#' table needs the vehicle id, the in-service date, the interval start and end
#' dates and the failure flag; `runtime_days`, `censor` and `event_number` are
#' filled in when missing.
#'
#' @param x A data frame, one row per part interval.
#' @param asof The as-of date; defaults to the latest interval end.
#' @param vin,in_service,start,end,failed Column names.
#' @param warranty_days Optional warranty length, stored as an attribute.
#' @return An `fr_intervals` table.
#' @export
#' @examples
#' raw <- as.data.frame(camera_intervals)[, c("vin", "in_service", "interval_start",
#'                                             "interval_end", "failed")]
#' iv <- as_intervals(raw, asof = "2026-06-30")
#' summary(iv)
as_intervals <- function(x, asof = NULL, vin = "vin", in_service = "in_service", start = "interval_start", end = "interval_end",
                         failed = "failed", warranty_days = NULL) {
  x <- as.data.frame(x, stringsAsFactors = FALSE)
  check_cols(x, c(vin, in_service, start, end, failed), "`x`")
  out <- x
  names(out)[match(c(vin, in_service, start, end, failed), names(out))] <- c("vin", "in_service", "interval_start", "interval_end", "failed")
  out$vin <- as.character(out$vin)
  for (cn in c("in_service", "interval_start", "interval_end")) out[[cn]] <- as_date_safe(out[[cn]])
  out$failed <- as.integer(out$failed %in% c(1, TRUE, "1", "TRUE", "yes", "Y"))
  n_in <- nrow(out)
  out <- out[!is.na(out$interval_start) & !is.na(out$interval_end), , drop = FALSE]
  n_nodate <- n_in - nrow(out)
  out$runtime_days <- as.integer(out$interval_end - out$interval_start)
  n_le0 <- sum(out$runtime_days <= 0)
  out <- out[out$runtime_days > 0, , drop = FALSE]
  if (n_nodate + n_le0 > 0) message(sprintf("as_intervals: dropped %s row(s) without dates and %s with a run time of zero or less", fmt_n(n_nodate), fmt_n(n_le0)))
  out$censor <- 1L - out$failed
  out <- out[order(out$vin, out$interval_start), , drop = FALSE]
  if (!"event_number" %in% names(out)) out$event_number <- as.integer(stats::ave(seq_len(nrow(out)), out$vin, FUN = seq_along))
  if (!"start_source" %in% names(out)) out$start_source <- ifelse(out$event_number == 1L, "in-service", "completed")
  asof <- as_date_safe(asof %||% max(out$interval_end))
  rownames(out) <- NULL
  ev_tab <- as.integer(table(factor(pmin(out$event_number, 6L), levels = 1:6)))
  attr(out, "asof") <- asof; attr(out, "warranty_days") <- warranty_days
  attr(out, "qa") <- list(asof = asof, warranty_days = warranty_days, intervals = nrow(out), failures = sum(out$failed),
                          censored = sum(out$censor), censored_share = mean(out$censor), event_counts = ev_tab,
                          fleet_vins_with_in_service = length(unique(out$vin)), max_runtime_days = max(out$runtime_days),
                          dropped_runtime_le_0 = n_le0, dropped_without_dates = n_nodate,
                          overlaps_within_vin = count_overlaps(out), source = "as_intervals")
  class(out) <- c("fr_intervals", "data.frame")
  out
}

#' Rewind an intervals table to an earlier as-of date
#'
#' What the table looked like on an earlier day: intervals that started after
#' `asof` are dropped, and intervals that ended after it (by failure or
#' censoring) are censored at it. Used by [backtest_forecast()] and for "what
#' did we know in August" questions.
#'
#' @param x An `fr_intervals` table.
#' @param asof The earlier date.
#' @return An `fr_intervals` table with `asof` updated.
#' @export
#' @examples
#' early <- censor_at(camera_intervals, "2025-06-30")
#' c(now = sum(camera_intervals$failed), then = sum(early$failed))
censor_at <- function(x, asof) {
  asof <- as_date_safe(asof)
  cur <- attr(x, "asof")
  if (!is.null(cur) && asof > cur) stop("`asof` is later than the table's as-of date (", format(cur), ")", call. = FALSE)
  at <- attributes(x)
  d <- as.data.frame(x)
  d <- d[as.numeric(d$interval_start) < as.numeric(asof), , drop = FALSE]
  late <- as.numeric(d$interval_end) > as.numeric(asof)
  d$interval_end[late] <- asof
  d$failed[late] <- 0L; d$censor[late] <- 1L
  for (cn in c("claim_id", "claim_created", "claim_completed", "days_down")) if (cn %in% names(d)) d[[cn]][late] <- NA
  d$runtime_days <- as.integer(d$interval_end - d$interval_start)
  d <- d[d$runtime_days > 0, , drop = FALSE]
  rownames(d) <- NULL
  qa <- at$qa %||% list()
  qa$asof <- asof; qa$intervals <- nrow(d); qa$failures <- sum(d$failed); qa$censored <- sum(d$censor)
  qa$censored_share <- mean(d$censor); qa$event_counts <- as.integer(table(factor(pmin(d$event_number, 6L), levels = 1:6)))
  qa$max_runtime_days <- max(d$runtime_days); qa$overlaps_within_vin <- count_overlaps(d)
  attr(d, "asof") <- asof; attr(d, "qa") <- qa; attr(d, "warranty_days") <- at$warranty_days
  for (nm in setdiff(names(at), c("names", "row.names", "class", "asof", "qa", "warranty_days"))) attr(d, nm) <- at[[nm]]
  class(d) <- c("fr_intervals", "data.frame")
  d
}

#' @export
`[.fr_intervals` <- function(x, ...) {
  at <- attributes(x)
  keep <- at[setdiff(names(at), c("names", "row.names", "class", "dim", "dimnames"))]
  out <- NextMethod()
  if (is.data.frame(out)) {
    for (nm in names(keep)) attr(out, nm) <- keep[[nm]]
    class(out) <- unique(c("fr_intervals", class(out)))
  }
  out
}

#' @export
print.fr_intervals <- function(x, n = 6, ...) {
  qa <- attr(x, "qa")
  cat(sprintf("<intervals> %s rows, %s vehicles, %s failures, %s censored (%.0f%%), as of %s%s\n",
              fmt_n(nrow(x)), fmt_n(length(unique(x$vin))), fmt_n(sum(x$failed)), fmt_n(sum(x$censor)), 100 * mean(x$censor),
              format(attr(x, "asof")), if (!is.null(attr(x, "warranty_days"))) sprintf(", %s-day warranty", fmt_n(attr(x, "warranty_days"))) else ""))
  print(utils::head(as.data.frame(x), n), ...)
  if (nrow(x) > n) cat("# ...", fmt_n(nrow(x) - n), "more rows; summary() prints the QA block\n")
  invisible(x)
}

#' The QA block of an intervals table
#'
#' The checks to read before trusting the table: event counts (event 1 should
#' be about the fleet size and the rest fall fast; a fat event 2 means
#' duplicate tickets were not merged), the censored share (low means the claims
#' were not joined to the whole roster), the share of imputed replacement
#' starts, rows dropped for a run time of zero or less, overlapping intervals
#' within a vehicle (should be zero) and, with a warranty window or exit dates,
#' how many claims fell outside the observation.
#'
#' @param object An `fr_intervals` table.
#' @param ... Ignored.
#' @return The QA list (class `fr_qa`), printed as a block.
#' @export
summary.fr_intervals <- function(object, ...) {
  qa <- attr(object, "qa") %||% list()
  structure(qa, class = "fr_qa")
}

#' @export
print.fr_qa <- function(x, ...) {
  g <- function(nm, default = NA) x[[nm]] %||% default
  cat(sprintf("intervals as of %s%s\n", format(g("asof")), if (!is.null(x$warranty_days)) sprintf(" (warranty %s days)", fmt_n(x$warranty_days)) else ""))
  if (!is.null(x$tickets)) {
    cat(sprintf("  claims: %s rows -> %s tickets; %s cancelled, %s not this part, %s without vin/date, %s completed before created, %s duplicate tickets merged (median turnaround %s d)\n",
                fmt_n(g("input_rows")), fmt_n(g("tickets")), fmt_n(g("cancelled_rows")), fmt_n(g("rows_not_matching_part")),
                fmt_n(g("rows_without_vin_or_date")), fmt_n(g("completed_before_created")), fmt_n(g("merged_duplicates")), fmt_n(g("median_turnaround_days"))))
    cat(sprintf("  fleet: %s vehicles with an in-service date, %s with tickets, %s with tickets but no in-service date\n",
                fmt_n(g("fleet_vins_with_in_service")), fmt_n(g("vins_with_tickets")), fmt_n(g("vins_without_in_service_date"))))
  }
  cat(sprintf("  intervals: %s (%s failures, %s censored = %.0f%%); events 1..6+: %s\n",
              fmt_n(g("intervals")), fmt_n(g("failures")), fmt_n(g("censored")), 100 * g("censored_share", 0),
              paste(fmt_n(g("event_counts", integer(6))), collapse = " / ")))
  if (!is.null(x$imputed_start_share))
    cat(sprintf("  replacement starts imputed: %.1f%%; dropped runtime <= 0: %s; starting after as-of: %s%s%s\n",
                100 * x$imputed_start_share, fmt_n(g("dropped_runtime_le_0")), fmt_n(g("intervals_starting_after_asof")),
                if (!is.null(x$warranty_days)) sprintf("; claims beyond warranty: %s", fmt_n(g("claims_beyond_warranty"))) else "",
                if (isTRUE(g("vehicles_left_fleet", 0) > 0)) sprintf("; vehicles that left the fleet: %s", fmt_n(x$vehicles_left_fleet)) else ""))
  cat(sprintf("  max runtime %s days; overlapping intervals within a vehicle: %s%s\n", fmt_n(g("max_runtime_days")), fmt_n(g("overlaps_within_vin")),
              if (isTRUE(g("overlaps_within_vin", 0) > 0)) "  <-- should be 0" else ""))
  invisible(x)
}
