# Predict from a Weibull fit

`F` (fraction failed by `t`), `S`/`R` (survival), `h` (hazard), `H`
(cumulative hazard) or `f` (density) with Fisher-matrix bounds.

## Usage

``` r
# S3 method for class 'weibull_fit'
predict(
  object,
  t,
  type = c("F", "S", "R", "h", "H", "f"),
  conf_level = object$conf_level,
  ...
)
```

## Arguments

- object:

  A `weibull_fit`.

- t:

  Ages.

- type:

  One of `"F"`, `"S"`, `"R"`, `"h"`, `"H"`, `"f"`.

- conf_level:

  Confidence level; `NULL` for no bounds.

- ...:

  Ignored.

## Value

A data frame with `t`, `estimate`, `lower`, `upper`.
