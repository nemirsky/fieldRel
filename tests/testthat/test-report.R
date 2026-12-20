test_that("the report template is installed and renders when rmarkdown and pandoc are available", {
  tpl <- report_template()
  expect_true(file.exists(tpl))
  expect_true(any(grepl("chart_signature", readLines(tpl))))
  skip_if_not_installed("rmarkdown")
  skip_if_not(rmarkdown::pandoc_available(), "pandoc not available")
  skip_on_cran()
  out <- file.path(tempdir(), "fieldRel_test_report.html")
  small <- iv_small[iv_small$site %in% c("S01", "S03", "S07"), ]
  res <- field_report(small, out, title = "Test report", by = "climate", horizon = 6, quiet = TRUE)
  expect_true(file.exists(res))
  html <- readLines(res, warn = FALSE)
  expect_true(any(grepl("Nevada chart", html))); expect_true(any(grepl("Forecast", html))); expect_true(any(grepl("Repeat claims", html)))
  expect_false(any(grepl("Not available", html)))
})

test_that("the explorer asks for shiny and is otherwise a function of the table", {
  expect_true(is.function(field_app))
  if (!requireNamespace("shiny", quietly = TRUE)) expect_error(field_app(iv_small), "shiny")
})
