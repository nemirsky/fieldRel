# Calendar-month hazard multipliers

Pools the observed and expected claims of
[`exposure_table()`](https://nemirsky.github.io/fieldRel/reference/exposure_table.md)
by calendar month across years and returns twelve multipliers, shrunk
towards 1 for months with little exposure and normalised so the
exposure-weighted mean is 1 (the Weibull keeps the level; the
multipliers carry only the shape of the year). A camera whose
water-ingress failures peak in the humid months is the classic case.

## Usage

``` r
estimate_seasonality(fit, x, asof = attr(x, "asof"), shrink = 2)
```

## Arguments

- fit:

  A `weibull_fit`.

- x:

  An `fr_intervals` table.

- asof:

  As-of date.

- shrink:

  Pseudo-count added to observed and expected before the ratio.

## Value

An object of class `seasonality`: `multiplier` (12, January first),
`table` and `exposure`; `print` and `plot` methods.

## Examples

``` r
s <- estimate_seasonality(fit_weibull(camera_intervals), camera_intervals)
s
#> <seasonality> calendar-month hazard multipliers (exposure-weighted mean 1)
#>  month name observed expected multiplier
#>      1  Jan       34     96.5       0.37
#>      2  Feb       25     92.2       0.29
#>      3  Mar       32    107.2       0.31
#>      4  Apr       56    109.3       0.52
#>      5  May      111    118.6       0.94
#>      6  Jun      141    118.6       1.18
#>      7  Jul      119     69.8       1.68
#>      8  Aug      179     73.9       2.38
#>      9  Sep      173     75.5       2.26
#>     10  Oct      142     82.2       1.71
#>     11  Nov       65     83.9       0.78
#>     12  Dec       45     91.4       0.50
plot(s)
```
