# Kaplan-Meier estimate of the fraction failed

The nonparametric curve the Weibull fit is checked against: the fraction
failed by age, with suspensions in the denominator until the day they
leave. Log-log (Greenwood) bounds.

## Usage

``` r
kaplan_meier(
  x,
  time = "runtime_days",
  event = "failed",
  event_value = 1,
  conf_level = 0.9,
  at_censor = FALSE
)
```

## Arguments

- x:

  An `fr_intervals` table / data frame, or `fr_lifedata`.

- time, event, event_value:

  Columns for data frames.

- conf_level:

  Confidence level.

- at_censor:

  Keep rows at censoring-only times (`FALSE`: event times only).

## Value

A data frame of class `km_estimate`: `time`, `n_risk`, `n_event`,
`n_censor`, `S`, `F`, `se`, `lower`, `upper` (bounds on `F`).

## See also

[`km_at()`](https://nemirsky.github.io/fieldRel/reference/km_at.md),
[`nelson_aalen()`](https://nemirsky.github.io/fieldRel/reference/nelson_aalen.md),
[`weibull_plot()`](https://nemirsky.github.io/fieldRel/reference/weibull_plot.md)

## Examples

``` r
km <- kaplan_meier(camera_intervals)
km_at(km, c(365, 730))
#>     t          F      lower      upper
#> 1 365 0.04755303 0.04426427 0.05107954
#> 2 730 0.11820382 0.11223831 0.12446362
```
