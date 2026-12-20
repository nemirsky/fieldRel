# A field-reliability glossary

Short definitions of the terms the package uses. Call it with no
argument for the whole list, or with a term (or part of one) to look
something up.

## Usage

``` r
glossary(term = NULL)
```

## Arguments

- term:

  Optional term to look up (case-insensitive, partial match).

## Value

A data frame with `term` and `definition`, invisibly; it is printed.

## Examples

``` r
glossary("censor")
#> Censored / suspension: A part that was still running when observation ended; its row
#>     carries the age it reached without failing, which is evidence, not missing data.
#> Failed: The interval ended in a claim; failed = 1 and censor = 0 (the two flags are
#>     always opposite).
#> As-of date: The date the data were pulled; every part still running is censored there and
#>     nothing after it is used.
#> Warranty window: The age after which failures are no longer reported because the warranty
#>     has run out; survivors are censored at expiry.
#> Fleet exit: A vehicle that stops being observed before the as-of date (sold, scrapped);
#>     it is censored at its exit date.
#> Kaplan-Meier: The nonparametric estimate of the share failed by each age, built from the
#>     units at risk at each failure time; it uses the censored rows correctly.
#> Maximum likelihood: Choosing beta and eta so the observed failures and survivals are as
#>     probable as possible; works with any censoring.
glossary("B10")
#> B10 life: The age by which 10% of units have failed (B1, B5, B50 likewise): the life
#>     figure that targets are usually written in.
```
