# Rename columns to the standard roles

Rename columns to the standard roles

## Usage

``` r
rename_columns(x, map)
```

## Arguments

- x:

  A data frame.

- map:

  A named vector `role = column`
  ([`guess_columns()`](https://nemirsky.github.io/fieldRel/reference/guess_columns.md)
  output, or written by hand:
  `c(vin = "VehicleID", created = "Open_Date")`).

## Value

`x` with the mapped columns renamed; other columns untouched.
