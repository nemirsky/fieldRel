# One-call HTML report and the interactive explorer.

#' Render a field reliability report
#'
#' Knits the package's R Markdown template into a self-contained HTML report:
#' the QA block, the Nevada chart and its signature, the age view, the Weibull
#' fit with B-lives and the probability plot, the hazard plot, per-group fits
#' and the rate table when `by` is given, seasonality, the forecast and the
#' MCF. Every section is wrapped so one that cannot be computed on your data is
#' skipped with a note rather than failing the report. Needs the **rmarkdown**
#' package (and pandoc, which RStudio ships).
#'
#' @param x An `fr_intervals` table.
#' @param output_file Path of the HTML file to write.
#' @param title Report title.
#' @param by Optional grouping column for the per-group section.
#' @param horizon Forecast horizon in months.
#' @param warranty_days,cost_per_repair Passed to [forecast_returns()].
#' @param seasonality Estimate and use calendar seasonality.
#' @param conf_level Confidence level for the fits.
#' @param quiet Passed to `rmarkdown::render()`.
#' @return The path of the rendered file, invisibly.
#' @export
#' @examples
#' \dontrun{
#' field_report(camera_intervals, "camera_report.html", title = "Rear camera", by = "supplier")
#' }
field_report <- function(x, output_file = "field_report.html", title = "Field reliability report", by = NULL, horizon = 12, warranty_days = NULL,
                         cost_per_repair = NULL, seasonality = TRUE, conf_level = 0.90, quiet = TRUE) {
  if (!requireNamespace("rmarkdown", quietly = TRUE)) stop("field_report() needs the rmarkdown package", call. = FALSE)
  tpl <- report_template()
  out_dir <- normalizePath(dirname(output_file), mustWork = FALSE)
  if (!dir.exists(out_dir)) dir.create(out_dir, recursive = TRUE)
  work <- file.path(tempdir(), "fieldRel_report"); dir.create(work, showWarnings = FALSE, recursive = TRUE)
  src <- file.path(work, "field_report.Rmd"); file.copy(tpl, src, overwrite = TRUE)        # knit from a writable copy
  rmarkdown::render(src, output_file = basename(output_file), output_dir = out_dir, intermediates_dir = work, quiet = quiet,
                    params = list(x = x, title = title, by = by, horizon = horizon, warranty_days = warranty_days, cost_per_repair = cost_per_repair,
                                  seasonality = seasonality, conf_level = conf_level),
                    envir = new.env(parent = globalenv()))
  invisible(file.path(out_dir, basename(output_file)))
}

#' Path of the report template
#'
#' Copy it and edit it to make the report your own:
#' `file.copy(report_template(), "my_report.Rmd")`.
#'
#' @return The path of the installed `field_report.Rmd`.
#' @export
report_template <- function() {
  p <- system.file("report", "field_report.Rmd", package = "fieldRel")
  if (!nzchar(p)) stop("report template not found; reinstall the package", call. = FALSE)
  p
}

#' Interactive explorer
#'
#' A Shiny app on an intervals table: pick the chart axis (calendar, age or
#' usage), the cohort granularity and date, the cell value, a grouping factor,
#' the event filter and the age bin, and watch the cohort chart, the Weibull
#' probability plot with its still-running strip, the fit table with B-lives,
#' the forecast and the claims-per-1,000 table update together. Needs the
#' **shiny** package; runs until the window is closed.
#'
#' @param x An `fr_intervals` table.
#' @param factors Candidate grouping columns (default: every character or factor
#'   column with 2 to 30 levels, apart from identifiers).
#' @param ... Passed to `shiny::runApp()` (e.g. `launch.browser = TRUE`).
#' @return What `shiny::runApp()` returns.
#' @export
#' @examples
#' \dontrun{
#' field_app(camera_intervals)
#' }
field_app <- function(x, factors = NULL, ...) {
  if (!requireNamespace("shiny", quietly = TRUE)) stop("field_app() needs the shiny package: install.packages(\"shiny\")", call. = FALSE)
  d <- as.data.frame(x)
  if (is.null(factors)) {
    skip <- c("vin", "claim_id", "interval_start", "interval_end", "in_service", "city", "start_source")
    factors <- names(d)[vapply(names(d), function(nm) { v <- d[[nm]]; !nm %in% skip && (is.character(v) || is.factor(v)) && { k <- length(unique(v[!is.na(v)])); k >= 2 && k <= 30 } }, logical(1))]
  }
  usage_cols <- grep("_cum$", names(d), value = TRUE)
  ui <- shiny::fluidPage(
    shiny::titlePanel("fieldRel explorer"),
    shiny::sidebarLayout(
      shiny::sidebarPanel(width = 3,
        shiny::selectInput("axis", "Chart axis", c(calendar = "calendar", age = "age", if (length(usage_cols)) c(usage = "usage"))),
        if (length(usage_cols)) shiny::conditionalPanel("input.axis == 'usage'", shiny::selectInput("usage_col", "Usage column", usage_cols),
                                                        shiny::numericInput("usage_bin", "Usage bin (blank = auto)", NA)),
        shiny::selectInput("period", "Cohorts by", c(month = "month", quarter = "quarter", week = "week", year = "year")),
        shiny::selectInput("cohort_col", "Cohort date", c("in_service", if ("build_date" %in% names(d)) "build_date")),
        shiny::selectInput("value", "Cell value", c(`claims per 1,000` = "rate", `claim count` = "count", `cumulative per 1,000` = "cumulative")),
        shiny::selectInput("by", "Group by", c("(none)", factors)),
        shiny::selectInput("events", "Events", c(all = "all", `first only` = "first")),
        shiny::numericInput("bin", "Age bin (months)", 3, min = 1),
        shiny::sliderInput("conf", "Confidence level", 0.5, 0.99, 0.90, 0.01),
        shiny::numericInput("horizon", "Forecast horizon (months)", 12, min = 1, max = 60),
        shiny::checkboxInput("season", "Seasonal forecast", TRUE),
        shiny::checkboxInput("margins", "Chart margins", TRUE)
      ),
      shiny::mainPanel(width = 9,
        shiny::tabsetPanel(
          shiny::tabPanel("Chart", shiny::plotOutput("chart", height = "650px"), shiny::verbatimTextOutput("signature")),
          shiny::tabPanel("Weibull", shiny::plotOutput("weibull", height = "600px"), shiny::verbatimTextOutput("fit_print")),
          shiny::tabPanel("Fit table", shiny::tableOutput("fits"), shiny::tableOutput("blife")),
          shiny::tabPanel("Forecast", shiny::plotOutput("forecast", height = "500px"), shiny::verbatimTextOutput("forecast_print")),
          shiny::tabPanel("Rates", shiny::plotOutput("rates", height = "500px"), shiny::tableOutput("rate_table")),
          shiny::tabPanel("Data", shiny::verbatimTextOutput("qa"), shiny::tableOutput("head"))
        )
      )
    )
  )
  server <- function(input, output, session) {
    by <- shiny::reactive(if (input$by == "(none)") NULL else input$by)
    sub <- shiny::reactive(if (input$events == "first") x[x$event_number == 1, , drop = FALSE] else x)
    chart <- shiny::reactive({
      args <- list(x, axis = input$axis, by = input$period, events = input$events, cohort_col = input$cohort_col)
      if (input$axis == "age") args$bin <- input$bin
      if (input$axis == "usage") { args$usage_col <- input$usage_col; if (isTRUE(is.finite(input$usage_bin)) && input$usage_bin > 0) args$bin <- input$usage_bin }
      do.call(cohort_chart, args)
    })
    fits <- shiny::reactive(if (is.null(by())) fit_weibull(sub(), conf_level = input$conf) else fit_weibull(sub(), by = by(), conf_level = input$conf))
    output$chart <- shiny::renderPlot(print(plot(chart(), value = input$value, margins = input$margins)))
    output$signature <- shiny::renderPrint({ ch <- chart(); if (inherits(ch, "nevada_chart")) print(tryCatch(chart_signature(ch), error = function(e) conditionMessage(e))) else cat("signature: calendar axis only\n") })
    output$weibull <- shiny::renderPlot(print(weibull_plot(fits(), conf_level = input$conf)))
    output$fit_print <- shiny::renderPrint(print(fits()))
    output$fits <- shiny::renderTable({ f <- fits(); if (inherits(f, "weibull_fits")) as.data.frame(f) else data.frame(beta = f$beta, eta = f$eta, n_fail = f$n_fail, n_susp = f$n_susp, b10 = f$b10, mttf = f$mttf) }, digits = 2)
    output$blife <- shiny::renderTable(as.data.frame(b_life(fits(), p = c(1, 5, 10, 50))), digits = 1)
    fc <- shiny::reactive({
      f <- fits(); if (inherits(f, "weibull_fits")) f <- fit_weibull(sub(), conf_level = input$conf)
      seas <- if (isTRUE(input$season)) tryCatch(estimate_seasonality(f, x), error = function(e) NULL) else NULL
      forecast_returns(f, at_risk(x), horizon = input$horizon, seasonality = seas, n_sims = 200)
    })
    output$forecast <- shiny::renderPlot(print(plot(fc(), history = claims_by_month(x))))
    output$forecast_print <- shiny::renderPrint(print(fc()))
    rt <- shiny::reactive(rate_table(x, at = c(12, 24), by = by(), conf_level = input$conf))
    output$rates <- shiny::renderPlot(print(plot(rt())))
    output$rate_table <- shiny::renderTable(as.data.frame(rt()), digits = 1)
    output$qa <- shiny::renderPrint(print(summary(x)))
    output$head <- shiny::renderTable(utils::head(as.data.frame(x), 25))
  }
  shiny::runApp(shiny::shinyApp(ui, server), ...)
}
