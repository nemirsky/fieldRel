# Nevada chart of the camera example

`nevada_chart(camera_intervals)`: monthly in-service cohorts by calendar
month of claim, with the cars per cohort. Kept so the aggregate-only
path
([`fit_weibull()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull.md)
on a chart,
[`chart_signature()`](https://nemirsky.github.io/fieldRel/reference/chart_signature.md))
can be shown without the vehicle table. The same chart is shipped as a
wide CSV in `inst/extdata/camera_nevada.csv` for
[`read_nevada()`](https://nemirsky.github.io/fieldRel/reference/read_nevada.md).

## Usage

``` r
camera_nevada
```

## Format

A `nevada_chart` (see
[`cohort_chart()`](https://nemirsky.github.io/fieldRel/reference/cohort_chart.md)).
