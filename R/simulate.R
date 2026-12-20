# A fleet simulator: deployment schedule -> warranty claims + roster, with the
# mechanisms the example data (and a student's experiments) need.

#' Simulate a fleet and its warranty claims
#'
#' Generates a roster and a claims table the way a warranty system would hand
#' them over, from known parameters, so every method in the package can be
#' checked against the truth. Vehicles enter service on random days of their
#' deployment month; each part's life is Weibull(`beta`, `eta`) in days (or in
#' usage units with `usage_driven = TRUE`), multiplied per site and per factor
#' level; a monthly `seasonality` vector scales the hazard by calendar month; a
#' failed part is replaced (`renewals = TRUE`) after `turnaround_days` and the
#' replacement starts its own clock. Optional mechanisms: an early-life
#' `infant` defect mode on a share of parts, a `clean_point` (vehicles built
#' from a date carry a hazard multiplier), a `bad_lot` (original parts built in
#' given months live shorter), a `warranty_days` window (no claims after
#' expiry), vehicle `factors` with their own life multipliers assigned at
#' random (`levels`, `weights`) or by build date (`schedule`), and per-vehicle
#' usage rates. The ticket mess is simulated too: duplicate tickets, missing
#' completed dates, cancelled tickets.
#'
#' @param deployments Either a number of vehicles (spread over the 36 months
#'   before `asof`) or a data frame with `month` and `units`.
#' @param beta,eta Weibull shape and characteristic life (days, or usage units
#'   when `usage_driven`).
#' @param asof The pull date.
#' @param seasonality 12 hazard multipliers, January first (`NULL` = none).
#' @param sites Data frame with `site`, `weight`, `eta_mult` (and optionally
#'   `city`, `state`, `climate`); default: eight US sites where humid climates
#'   fail first.
#' @param infant `list(share, beta, eta)` for an early-life defect mode, or `NULL`.
#' @param clean_point `list(date, hazard_mult)` or `NULL`.
#' @param bad_lot `list(months, eta_mult)` (months as `"2024-02"`) or `NULL`.
#' @param warranty_days Warranty length in days, or `NULL`.
#' @param factors Named list; each element `list(levels, weights, eta_mult)` or
#'   `list(schedule = data.frame(from_build, level), eta_mult)`.
#' @param usage_rate `list(mean, sd_log)`: lognormal usage per day per vehicle, or `NULL`.
#' @param usage_driven Life is Weibull in usage units (needs `usage_rate`).
#' @param usage_name Name of the usage variable (`"miles"`).
#' @param renewals Replace failed parts.
#' @param build_lag_days Range of days between build and in-service.
#' @param turnaround_days Typical days from claim created to completed.
#' @param dup_rate,missing_completed_rate,cancel_rate Shares of claims that get
#'   a duplicate ticket, lose their completed date, or get a cancelled twin.
#' @param part_number Part number written on the claims.
#' @param seed Random seed.
#' @return A list: `claims`, `fleet` (roster), `sites`, `readings` (usage
#'   readings when `usage_rate` is set) and `truth` (the parameters).
#' @export
#' @examples
#' sim <- simulate_fleet(2000, beta = 1.5, eta = 3000, asof = "2026-06-30", seed = 1)
#' str(sim$claims)
#' iv <- build_intervals(sim$claims, sim$fleet, asof = "2026-06-30", verbose = FALSE)
#' fit_weibull(iv)          # near beta 1.5, eta 3000 (the regional mix flattens the slope)
simulate_fleet <- function(deployments = 5000, beta = 1.4, eta = 4000, asof = "2026-06-30", seasonality = NULL, sites = NULL,
                           infant = NULL, clean_point = NULL, bad_lot = NULL, warranty_days = NULL, factors = NULL,
                           usage_rate = NULL, usage_driven = FALSE, usage_name = "miles", renewals = TRUE,
                           build_lag_days = c(10, 90), turnaround_days = 6, dup_rate = 0.02, missing_completed_rate = 0.03,
                           cancel_rate = 0.01, part_number = "CAM-2000-A", seed = NULL) {
  if (!is.null(seed)) set.seed(seed)
  asof <- as_date_safe(asof)
  seas <- if (is.null(seasonality)) rep(1, 12) else as.numeric(seasonality)
  if (length(seas) != 12) stop("`seasonality` must have 12 values", call. = FALSE)
  if (is.numeric(deployments) && length(deployments) == 1) {
    ms <- add_months(month_start(asof), -(36:1))
    n <- rep(as.integer(deployments %/% 36), 36); rem <- as.integer(deployments - sum(n))
    if (rem > 0) n[seq_len(rem)] <- n[seq_len(rem)] + 1L
    deployments <- data.frame(month = ms, units = n)[n > 0, , drop = FALSE]
  }
  deployments <- as.data.frame(deployments)
  check_cols(deployments, c("month", "units"), "deployments")
  dm <- if (inherits(deployments$month, "Date")) month_start(deployments$month) else parse_month(as.character(deployments$month))
  sites <- as.data.frame(sites %||% default_sites(), stringsAsFactors = FALSE)
  check_cols(sites, c("site", "weight", "eta_mult"), "sites")
  for (cn in c("city", "state", "climate")) if (!cn %in% names(sites)) sites[[cn]] <- sites$site
  fill <- function(x, defaults) { if (is.null(x) || identical(x, FALSE)) return(NULL); if (isTRUE(x)) return(defaults)
    for (nm in names(defaults)) if (is.null(x[[nm]])) x[[nm]] <- defaults[[nm]]; x }
  infant <- fill(infant, list(share = 0.05, beta = 0.5, eta = 150))
  clean_point <- fill(clean_point, list(date = NA, hazard_mult = 0.2))
  bad_lot <- fill(bad_lot, list(months = character(0), eta_mult = 0.3))
  usage_rate <- fill(usage_rate, list(mean = 50, sd_log = 0.4))
  if (usage_driven && is.null(usage_rate)) stop("`usage_driven = TRUE` needs `usage_rate`", call. = FALSE)

  # ---- roster ------------------------------------------------------------------------
  in_service <- do.call(c, lapply(seq_len(nrow(deployments)), function(i) dm[i] + sample.int(days_in_month(dm[i]), deployments$units[i], replace = TRUE) - 1L))
  in_service <- in_service[in_service <= asof]
  n_tot <- length(in_service)
  if (n_tot == 0) stop("no units in service on or before `asof`", call. = FALSE)
  lag <- round(stats::runif(n_tot, min(build_lag_days), max(build_lag_days)))
  build_date <- in_service - lag
  st_idx <- sample.int(nrow(sites), n_tot, replace = TRUE, prob = sites$weight)
  vin <- sprintf("V%06d", seq_len(n_tot))
  fleet <- data.frame(vin = vin, in_service = in_service, build_date = build_date, site = sites$site[st_idx],
                      home_state = sites$state[st_idx], climate = sites$climate[st_idx], stringsAsFactors = FALSE)
  rate_u <- NULL
  if (!is.null(usage_rate)) {
    rate_u <- usage_rate$mean * exp(stats::rnorm(n_tot, -usage_rate$sd_log^2 / 2, usage_rate$sd_log))
    fleet[[paste0(usage_name, "_per_day_true")]] <- rate_u
  }
  fac_mult <- rep(1, n_tot)
  if (!is.null(factors)) {
    if (is.null(names(factors)) || any(names(factors) == "")) stop("`factors` must be a named list", call. = FALSE)
    for (nm in names(factors)) {
      fc <- factors[[nm]]
      if (!is.null(fc$schedule)) {
        sch <- as.data.frame(fc$schedule, stringsAsFactors = FALSE)
        check_cols(sch, c("from_build", "level"), sprintf("factor '%s' schedule", nm))
        starts <- as.numeric(as_date_safe(sch$from_build)); starts[is.na(starts)] <- -Inf
        li <- vapply(as.numeric(build_date), function(b) { k <- which(starts <= b); if (length(k)) k[which.max(starts[k])] else 1L }, integer(1))
        lv <- as.character(sch$level)
      } else {
        if (is.null(fc$levels)) stop(sprintf("factor '%s' needs `levels` or a `schedule`", nm), call. = FALSE)
        lv <- as.character(fc$levels)
        w <- fc$weights %||% rep(1, length(lv))
        li <- sample.int(length(lv), n_tot, replace = TRUE, prob = w)
      }
      em <- fc$eta_mult %||% rep(1, length(lv))
      if (length(em) != length(lv)) stop(sprintf("factor '%s': `eta_mult` needs one value per level", nm), call. = FALSE)
      fleet[[nm]] <- lv[li]
      fac_mult <- fac_mult * em[li]
    }
  }

  # ---- per-unit life parameters ---------------------------------------------------------
  eta_u <- eta * sites$eta_mult[st_idx] * fac_mult
  if (usage_driven) eta_u <- eta_u / rate_u                     # life in usage units -> days for this vehicle
  hm_u <- rep(1, n_tot)
  if (!is.null(clean_point) && !is.na(clean_point$date)) hm_u[build_date >= as_date_safe(clean_point$date)] <- clean_point$hazard_mult
  lot_u <- rep(1, n_tot)
  if (!is.null(bad_lot) && length(bad_lot$months)) lot_u[month_start(build_date) %in% parse_month(as.character(bad_lot$months))] <- bad_lot$eta_mult
  asof_n <- as.numeric(asof)
  obs_end <- if (!is.null(warranty_days)) pmin(asof_n, as.numeric(in_service) + warranty_days) else rep(asof_n, n_tot)
  has_infant <- !is.null(infant) && infant$share > 0
  defect <- if (has_infant) stats::runif(n_tot) < infant$share else rep(FALSE, n_tot)

  # ---- month-stepped lifetimes, vectorised over units -----------------------------------
  part_start <- as.numeric(in_service); orig <- rep(TRUE, n_tot); alive <- rep(TRUE, n_tot)
  f_vin <- integer(0); f_created <- numeric(0); f_completed <- numeric(0)
  for (ms in as.numeric(month_seq(min(in_service), asof))) {
    ms_date <- as.Date(ms, origin = "1970-01-01")
    me <- min(as.numeric(month_end(ms_date)), asof_n)
    mult <- seas[as.integer(format(ms_date, "%m"))]
    me_u <- pmin(me, obs_end)
    a1 <- pmax(0, ms - part_start); a2 <- (me_u + 1) - part_start
    on <- alive & part_start <= me_u & a2 > a1
    if (!any(on)) next
    eta_eff <- eta_u[on] * ifelse(orig[on], lot_u[on], 1)
    dH <- mult * hm_u[on] * ((a2[on] / eta_eff)^beta - (a1[on] / eta_eff)^beta)
    if (has_infant) dH <- dH + defect[on] * ((a2[on] / infant$eta)^infant$beta - (a1[on] / infant$eta)^infant$beta)
    fail <- stats::runif(sum(on)) < -expm1(-dH)
    if (!any(fail)) next
    idx <- which(on)[fail]
    lo <- pmax(ms, part_start[idx]); hi <- me_u[idx]
    fd <- lo + floor(stats::runif(length(idx)) * (hi - lo + 1))
    turn <- pmax(0, round(stats::rnorm(length(idx), turnaround_days, 2)))
    f_vin <- c(f_vin, idx); f_created <- c(f_created, fd); f_completed <- c(f_completed, fd + turn)
    if (renewals) {
      part_start[idx] <- fd + turn; orig[idx] <- FALSE
      if (has_infant) defect[idx] <- stats::runif(length(idx)) < infant$share
    } else alive[idx] <- FALSE
  }
  n_cl <- length(f_vin)
  if (n_cl == 0) stop("no failures were simulated; increase the fleet or lower eta", call. = FALSE)
  o <- order(f_vin, f_created); f_vin <- f_vin[o]; f_created <- f_created[o]; f_completed <- f_completed[o]

  # ---- claim rows, with the usual mess ----------------------------------------------------
  claims <- data.frame(vin = vin[f_vin], in_service = in_service[f_vin], claim_id = sprintf("C%06d", seq_len(n_cl)),
                       created = as.Date(f_created, origin = "1970-01-01"), completed = as.Date(f_completed, origin = "1970-01-01"),
                       status = "Closed", pay_type = "Warranty", part_number = part_number, labor_code = "L-CAM-REPLACE",
                       city = sites$city[st_idx[f_vin]], state = sites$state[st_idx[f_vin]], stringsAsFactors = FALSE)
  claims$wo_completed <- claims$completed
  claims$completed[claims$completed > asof] <- NA
  claims$wo_completed[!is.na(claims$wo_completed) & claims$wo_completed > asof] <- NA
  if (missing_completed_rate > 0) {
    miss <- stats::runif(n_cl) < missing_completed_rate
    claims$completed[miss] <- NA
    claims$wo_completed[miss & stats::runif(n_cl) < 0.5] <- NA
  }
  if (dup_rate > 0) {
    d <- which(stats::runif(n_cl) < dup_rate)
    if (length(d)) {
      dup <- claims[d, , drop = FALSE]
      dup$claim_id <- paste0(dup$claim_id, "D")
      dup$created <- pmin(dup$created + sample.int(5, length(d), replace = TRUE), asof)
      dup$completed <- pmax(dup$created, dup$completed, na.rm = TRUE); dup$wo_completed <- dup$completed
      claims <- rbind(claims, dup)
    }
  }
  if (cancel_rate > 0) {
    cc <- which(stats::runif(n_cl) < cancel_rate)
    if (length(cc)) {
      can <- claims[cc, , drop = FALSE]
      can$claim_id <- paste0(can$claim_id, "X"); can$status <- "Cancelled"
      can$created <- can$created - sample.int(60, length(cc), replace = TRUE)
      claims <- rbind(claims, can)
    }
  }
  claims <- claims[order(claims$vin, claims$created), , drop = FALSE]
  rownames(claims) <- NULL
  readings <- NULL
  if (!is.null(rate_u)) {                        # cumulative usage at delivery, at every real claim and at the pull date
    rd <- data.frame(vin = c(vin, vin[f_vin], vin), date = c(in_service, as.Date(f_created, origin = "1970-01-01"), rep(asof, n_tot)), stringsAsFactors = FALSE)
    r_rate <- c(rate_u, rate_u[f_vin], rate_u); r_ins <- as.numeric(c(in_service, in_service[f_vin], in_service))
    rd[[usage_name]] <- round(r_rate * pmax(0, as.numeric(rd$date) - r_ins))
    rd <- rd[order(rd$vin, rd$date), , drop = FALSE]
    rd <- rd[!duplicated(rd[, c("vin", "date")]), , drop = FALSE]
    rownames(rd) <- NULL
    readings <- rd
  }
  list(claims = claims, fleet = fleet, sites = sites, readings = readings,
       truth = list(beta = beta, eta = eta, seasonality = seas, sites = sites, infant = if (has_infant) infant else NULL,
                    clean_point = if (!is.null(clean_point) && !is.na(clean_point$date)) clean_point else NULL,
                    bad_lot = if (!is.null(bad_lot) && length(bad_lot$months)) bad_lot else NULL, warranty_days = warranty_days,
                    factors = factors, usage_rate = usage_rate, usage_driven = usage_driven, usage_name = usage_name,
                    renewals = renewals, asof = asof, n_vehicles = n_tot, n_failures = n_cl))
}

# Eight illustrative US sites with Koppen-Geiger climate codes; the humid sites have the shortest life.
default_sites <- function() {
  data.frame(site = sprintf("S%02d", 1:8),
             city = c("Miami", "Tampa", "Atlanta", "Houston", "Phoenix", "Seattle", "Chicago", "Denver"),
             state = c("FL", "FL", "GA", "TX", "AZ", "WA", "IL", "CO"),
             climate = c("Aw", "Cfa", "Cfa", "Cfa", "BWh", "Csb", "Dfa", "BSk"),
             weight = c(0.06, 0.06, 0.12, 0.14, 0.10, 0.12, 0.25, 0.15),
             eta_mult = c(0.35, 0.50, 0.80, 0.70, 2.4, 1.8, 1.3, 2.0), stringsAsFactors = FALSE)
}
