# Small helpers shared by the package: dates and periods, column checks,
# group keys, the Weibull transform. Nothing here is exported.

`%||%` <- function(a, b) if (is.null(a)) b else a

# print a message only when verbose
msg <- function(verbose, ...) if (isTRUE(verbose)) message(...)

# ---- dates ----------------------------------------------------------------------------

# Anything date-like to Date: Date, POSIXct/lt, character in the common formats, factor, or
# numeric days since 1970-01-01. Unparseable values become NA (no error).
as_date_safe <- function(x) {
  if (is.null(x)) return(x)
  if (inherits(x, "Date")) return(x)
  if (inherits(x, "POSIXt")) return(as.Date(x, tz = "UTC"))
  if (is.factor(x)) x <- as.character(x)
  if (is.numeric(x)) return(as.Date(x, origin = "1970-01-01"))
  if (is.logical(x) && all(is.na(x))) return(as.Date(rep(NA_real_, length(x)), origin = "1970-01-01"))
  s <- trimws(as.character(x))
  s[s %in% c("", "NA", "NaN", "NULL", "null", "nan", "NaT", "None")] <- NA_character_
  out <- rep(as.Date(NA), length(s))
  # the format is chosen from the shape of the string, so a US date is never read as year 3
  shapes <- list(c("^\\d{4}-\\d{1,2}-\\d{1,2}", "%Y-%m-%d"), c("^\\d{4}/\\d{1,2}/\\d{1,2}", "%Y/%m/%d"),
                 c("^\\d{1,2}/\\d{1,2}/\\d{4}", "%m/%d/%Y"), c("^\\d{1,2}\\.\\d{1,2}\\.\\d{4}", "%d.%m.%Y"),
                 c("^\\d{8}$", "%Y%m%d"), c("^\\d{1,2}-[A-Za-z]{3}-\\d{4}", "%d-%b-%Y"), c("^[A-Za-z]{3} \\d{1,2},? \\d{4}", "%b %d %Y"),
                 c("^\\d{1,2} [A-Za-z]{3} \\d{4}", "%d %b %Y"), c("^\\d{1,2}/\\d{1,2}/\\d{2}$", "%m/%d/%y"))
  for (sh in shapes) {
    hit <- which(!is.na(s) & is.na(out) & grepl(sh[1], s))
    if (!length(hit)) next
    cand <- sub(",", "", s[hit])
    if (sh[2] %in% c("%Y-%m-%d", "%Y/%m/%d")) cand <- substr(cand, 1, 10)       # drop a time part
    out[hit] <- suppressWarnings(as.Date(cand, format = sh[2]))
  }
  out
}

month_start <- function(d) {
  d <- as_date_safe(d)
  as.Date(ifelse(is.na(d), NA_real_, as.numeric(as.Date(format(d, "%Y-%m-01")))), origin = "1970-01-01")
}

days_in_month <- function(d) {
  s <- month_start(d)
  as.integer(add_months(s, 1L) - s)
}

month_end <- function(d) add_months(month_start(d), 1L) - 1L

add_months <- function(d, k) {
  d <- as_date_safe(d)
  n <- max(length(d), length(k))
  if (n == 0 || !length(d) || !length(k)) return(as.Date(character(0)))
  d <- rep_len(d, n); k <- rep_len(as.integer(k), n)
  out <- as.Date(rep(NA_real_, n), origin = "1970-01-01")
  ok <- !is.na(d) & !is.na(k)
  if (!any(ok)) return(out)
  y <- as.integer(format(d[ok], "%Y")); m <- as.integer(format(d[ok], "%m")); day <- as.integer(format(d[ok], "%d"))
  tot <- y * 12L + (m - 1L) + k[ok]
  ny <- tot %/% 12L; nm <- tot %% 12L + 1L
  first <- as.Date(sprintf("%04d-%02d-01", ny, nm))
  nxt <- as.Date(sprintf("%04d-%02d-01", ny + (nm == 12L), ifelse(nm == 12L, 1L, nm + 1L)))
  out[ok] <- first + pmin(day, as.integer(nxt - first)) - 1L      # keep the day of month, clipped to the target month
  out
}

month_seq <- function(from, to) {
  from <- month_start(from); to <- month_start(to)
  if (is.na(from) || is.na(to) || to < from) return(as.Date(character(0)))
  seq(from, to, by = "month")
}

# whole months between two dates' month starts (b - a)
months_between <- function(a, b) {
  a <- as.POSIXlt(month_start(a)); b <- as.POSIXlt(month_start(b))
  (b$year - a$year) * 12L + (b$mon - a$mon)
}

month_label <- function(d) format(as_date_safe(d), "%Y-%m")

# "2024-03" / "2024-3" / "2024-03-15" / Date -> first of the month
parse_month <- function(x) {
  if (inherits(x, "Date")) return(month_start(x))
  s <- trimws(as.character(x))
  short <- grepl("^\\d{4}-\\d{1,2}$", s)
  s[short] <- paste0(s[short], "-01")
  month_start(as_date_safe(s))
}

quarter_start <- function(d) {
  d <- as_date_safe(d)
  m <- as.integer(format(d, "%m")); q <- (m - 1L) %/% 3L * 3L + 1L
  as.Date(sprintf("%s-%02d-01", format(d, "%Y"), q))
}

quarter_label <- function(d) {
  d <- as_date_safe(d)
  sprintf("%s-Q%d", format(d, "%Y"), (as.integer(format(d, "%m")) - 1L) %/% 3L + 1L)
}

# ---- periods: week / month / quarter / year -------------------------------------------

period_floor <- function(d, by) {
  d <- as_date_safe(d)
  switch(by,
         week = d - ((as.POSIXlt(d)$wday + 6L) %% 7L),
         month = month_start(d),
         quarter = quarter_start(d),
         year = as.Date(sprintf("%s-01-01", format(d, "%Y"))),
         stop("unknown period: ", by, call. = FALSE))
}

period_end <- function(start, by) {
  start <- as_date_safe(start)
  switch(by,
         week = start + 6L,
         month = month_end(start),
         quarter = month_end(add_months(start, 2L)),
         year = as.Date(sprintf("%s-12-31", format(start, "%Y"))))
}

period_label <- function(start, by) {
  start <- as_date_safe(start)
  switch(by, week = format(start, "%G-W%V"), month = month_label(start), quarter = quarter_label(start), year = format(start, "%Y"))
}

period_seq <- function(from, to, by) {
  from <- period_floor(from, by); to <- period_floor(to, by)
  if (to < from) return(as.Date(character(0)))
  switch(by,
         week = seq(from, to, by = "7 days"),
         month = month_seq(from, to),
         quarter = seq(from, to, by = "3 months"),
         year = seq(from, to, by = "year"))
}

# ---- columns and groups ---------------------------------------------------------------

# stop with a readable message (and a "did you mean" hint) when columns are missing
check_cols <- function(x, cols, what = "data") {
  cols <- cols[!is.na(cols) & nzchar(cols)]
  miss <- setdiff(cols, names(x))
  if (!length(miss)) return(invisible(TRUE))
  hint <- vapply(miss, function(m) {
    cand <- names(x)[agrepl(m, names(x), ignore.case = TRUE, max.distance = 0.25)]
    if (length(cand)) sprintf(" (did you mean %s?)", paste(shQuote(utils::head(cand, 3)), collapse = ", ")) else ""
  }, character(1))
  avail <- names(x)
  if (length(avail) > 12) avail <- c(avail[1:12], sprintf("... %d more", length(avail) - 12))
  stop(sprintf("%s is missing column%s %s%s; available: %s", what, if (length(miss) > 1) "s" else "",
               paste(shQuote(miss), collapse = ", "), paste(hint, collapse = ""), paste(avail, collapse = ", ")), call. = FALSE)
}

# one character key per row from one or more grouping columns, joined by " / "
group_key <- function(x, by) {
  if (is.null(by)) return(rep("all", nrow(x)))
  check_cols(x, by, "data")
  parts <- lapply(by, function(b) { v <- x[[b]]; v <- if (is.factor(v)) as.character(v) else as.character(v); v })
  key <- do.call(paste, c(parts, sep = " / "))
  key[Reduce(`|`, lapply(parts, is.na))] <- NA_character_
  key
}

# split " / " keys back into one column per `by` variable, placed in front of `out`
add_group_columns <- function(out, by, key = "group") {
  if (is.null(by) || !nrow(out)) return(out)
  parts <- lapply(strsplit(as.character(out[[key]]), " / ", fixed = TRUE),
                  function(p) if (length(p) == length(by)) p else rep(NA_character_, length(by)))
  fac <- as.data.frame(do.call(rbind, parts), stringsAsFactors = FALSE)
  names(fac) <- by
  cbind(fac, out)
}

first_non_missing <- function(v) { v <- v[!is.na(v)]; if (length(v)) v[1] else v[NA_integer_] }

max_na <- function(v) if (all(is.na(v))) NA_real_ else max(v, na.rm = TRUE)

# ---- statistics -----------------------------------------------------------------------

z_two_sided <- function(conf_level) stats::qnorm(1 - (1 - conf_level) / 2)

# the Weibull probability-paper transform of a failure probability
weibull_y <- function(F) log(-log(1 - pmin(pmax(F, 1e-12), 1 - 1e-12)))

# Weibull cumulative hazard
H_w <- function(t, beta, eta) (pmax(t, 0) / eta)^beta

fmt_n <- function(x, digits = 0) format(round(x, digits), big.mark = ",", trim = TRUE, scientific = FALSE)
