# The QA block of an intervals table

The checks to read before trusting the table: event counts (event 1
should be about the fleet size and the rest fall fast; a fat event 2
means duplicate tickets were not merged), the censored share (low means
the claims were not joined to the whole roster), the share of imputed
replacement starts, rows dropped for a run time of zero or less,
overlapping intervals within a vehicle (should be zero) and, with a
warranty window or exit dates, how many claims fell outside the
observation.

## Usage

``` r
# S3 method for class 'fr_intervals'
summary(object, ...)
```

## Arguments

- object:

  An `fr_intervals` table.

- ...:

  Ignored.

## Value

The QA list (class `fr_qa`), printed as a block.
