# Nelson-Aalen cumulative hazard

Nelson-Aalen cumulative hazard

## Usage

``` r
nelson_aalen(
  x,
  time = "runtime_days",
  event = "failed",
  event_value = 1,
  conf_level = 0.9
)
```

## Arguments

- x:

  An `fr_intervals` table / data frame, or `fr_lifedata`.

- time, event, event_value:

  Columns for data frames.

- conf_level:

  Confidence level.

## Value

A data frame: `time`, `n_risk`, `n_event`, `H`, `se`, `lower`, `upper`.

## Examples

``` r
head(nelson_aalen(camera_intervals))
#>    time n_risk n_event            H           se        lower        upper
#> 5     5  10889       1 0.0000918358 0.0000918358 1.772806e-05 0.0004757325
#> 7     7  10877       1 0.0001837729 0.0001299471 5.743268e-05 0.0005880360
#> 8     8  10875       1 0.0002757269 0.0001591910 1.066715e-04 0.0007127052
#> 14   15  10858       1 0.0003678249 0.0001839126 1.616090e-04 0.0008371760
#> 15   17  10855       1 0.0004599484 0.0002056953 2.204152e-04 0.0009597911
#> 16   18  10851       1 0.0005521058 0.0002253964 2.820912e-04 0.0010805753
```
