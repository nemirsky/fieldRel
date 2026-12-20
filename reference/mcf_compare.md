# Compare two groups' MCFs

The difference of two MCFs at given ages with a normal-approximation
bound and the ratio.

## Usage

``` r
mcf_compare(m, groups = NULL, at)
```

## Arguments

- m:

  An `mcf_estimate` with groups.

- groups:

  Two group names (default: the first two).

- at:

  Ages.

## Value

A data frame: `at`, `mcf_1`, `mcf_2`, `difference`, `lower`, `upper`,
`ratio`, `z`, `p`.
