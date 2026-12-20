# Claims and vehicles in service by calendar month

Claims and vehicles in service by calendar month

## Usage

``` r
claims_by_month(x, asof = attr(x, "asof"))
```

## Arguments

- x:

  An `fr_intervals` table.

- asof:

  As-of date.

## Value

A data frame: `month`, `label`, `claims`, `units_in_service`,
`claims_per_1000`.

## Examples

``` r
tail(claims_by_month(camera_intervals))
#>         month   label claims units_in_service claims_per_1000
#> 37 2026-01-01 2026-01     22             9793        2.246503
#> 38 2026-02-01 2026-02     17             9793        1.735934
#> 39 2026-03-01 2026-03     23             9793        2.348616
#> 40 2026-04-01 2026-04     27             9793        2.757071
#> 41 2026-05-01 2026-05     64             9793        6.535280
#> 42 2026-06-01 2026-06     76             9793        7.760645
```
