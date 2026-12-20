# Name a Weibull shape

Name a Weibull shape

## Usage

``` r
beta_class(beta)
```

## Arguments

- beta:

  Shape value(s).

## Value

Labels: infant mortality (\< 0.9), random (0.9-1.1), early wear-out
(1.1-2), wear-out (2-4), strong wear-out (\> 4).

## Examples

``` r
beta_class(c(0.6, 1, 1.5, 3, 6))
#> [1] "infant mortality (beta < 0.9)"   "random (beta ~ 1)"              
#> [3] "early wear-out (1.1 < beta < 2)" "wear-out (2 < beta < 4)"        
#> [5] "strong wear-out (beta > 4)"     
```
