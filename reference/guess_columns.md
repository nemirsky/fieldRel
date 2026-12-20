# Guess which column plays which role

Warranty extracts name the same things in a hundred ways. This looks at
the column names (and, for date roles, the values) and proposes a
mapping to the names
[`build_intervals()`](https://nemirsky.github.io/fieldRel/reference/build_intervals.md)
expects: `vin`, `in_service`, `claim_id`, `created`, `completed`,
`wo_completed`, `status`, `part_number`, `labor_code`, `build_date`,
`city`, `state`. Always read the proposal before using it; a name match
is a guess.

## Usage

``` r
guess_columns(x)
```

## Arguments

- x:

  A data frame (claims or roster).

## Value

A named character vector `role = column` of class `column_guess`, with
unmatched roles left out and unmatched columns listed in the print.

## See also

[`rename_columns()`](https://nemirsky.github.io/fieldRel/reference/rename_columns.md),
[`read_claims_file()`](https://nemirsky.github.io/fieldRel/reference/read_claims_file.md)

## Examples

``` r
odd <- data.frame(VehicleID = "A", SR_Number = "1", Open_Date = "2024-01-01",
                  Closed_Date = "2024-01-03", Pay = "W")
guess_columns(odd)
#> column guess (role = column):
#>   vin           = VehicleID
#>   claim_id      = SR_Number
#>   created       = Open_Date
#>   completed     = Closed_Date
#>   not mapped: Pay 
rename_columns(odd, guess_columns(odd))
#>   vin claim_id    created  completed Pay
#> 1   A        1 2024-01-01 2024-01-03   W
```
