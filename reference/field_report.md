# Render a field reliability report

Knits the package's R Markdown template into a self-contained HTML
report: the QA block, the Nevada chart and its signature, the age view,
the Weibull fit with B-lives and the probability plot, the hazard plot,
per-group fits and the rate table when `by` is given, seasonality, the
forecast and the MCF. Every section is wrapped so one that cannot be
computed on your data is skipped with a note rather than failing the
report. Needs the **rmarkdown** package (and pandoc, which RStudio
ships).

## Usage

``` r
field_report(
  x,
  output_file = "field_report.html",
  title = "Field reliability report",
  by = NULL,
  horizon = 12,
  warranty_days = NULL,
  cost_per_repair = NULL,
  seasonality = TRUE,
  conf_level = 0.9,
  quiet = TRUE
)
```

## Arguments

- x:

  An `fr_intervals` table.

- output_file:

  Path of the HTML file to write.

- title:

  Report title.

- by:

  Optional grouping column for the per-group section.

- horizon:

  Forecast horizon in months.

- warranty_days, cost_per_repair:

  Passed to
  [`forecast_returns()`](https://nemirsky.github.io/fieldRel/reference/forecast_returns.md).

- seasonality:

  Estimate and use calendar seasonality.

- conf_level:

  Confidence level for the fits.

- quiet:

  Passed to
  [`rmarkdown::render()`](https://pkgs.rstudio.com/rmarkdown/reference/render.html).

## Value

The path of the rendered file, invisibly.

## Examples

``` r
if (FALSE) { # \dontrun{
field_report(camera_intervals, "camera_report.html", title = "Rear camera", by = "supplier")
} # }
```
