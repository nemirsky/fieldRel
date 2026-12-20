# Read a claims or roster file

Reads a CSV, TSV or Excel file (Excel needs the **openxlsx** package),
trims the column names, guesses the roles with
[`guess_columns()`](https://nemirsky.github.io/fieldRel/reference/guess_columns.md)
and renames the columns to them, and parses the date roles. Says what it
did.

## Usage

``` r
read_claims_file(
  path,
  map = NULL,
  sheet = 1,
  guess = TRUE,
  verbose = TRUE,
  ...
)
```

## Arguments

- path:

  File path (`.csv`, `.tsv`, `.txt`, `.xlsx`).

- map:

  Optional mapping `role = column` to use instead of the guess.

- sheet:

  Excel sheet (name or number).

- guess:

  Guess and rename the columns (`TRUE`) or return the raw table.

- verbose:

  Print the mapping.

- ...:

  Passed to
  [`utils::read.csv()`](https://rdrr.io/r/utils/read.table.html) /
  [`utils::read.delim()`](https://rdrr.io/r/utils/read.table.html).

## Value

A data frame ready for
[`build_intervals()`](https://nemirsky.github.io/fieldRel/reference/build_intervals.md)
or
[`check_claims()`](https://nemirsky.github.io/fieldRel/reference/check_claims.md).

## Examples

``` r
f <- tempfile(fileext = ".csv")
write.csv(camera_claims, f, row.names = FALSE)
cl <- read_claims_file(f)
#> read 1,156 rows x 12 columns from file18dd6d78ae8a.csv
#> column guess (role = column):
#>   vin           = vin
#>   in_service    = in_service
#>   claim_id      = claim_id
#>   created       = created
#>   completed     = completed
#>   wo_completed  = wo_completed
#>   status        = status
#>   part_number   = part_number
#>   labor_code    = labor_code
#>   city          = city
#>   state         = state
#>   not mapped: pay_type 
str(cl[, 1:5])
#> 'data.frame':    1156 obs. of  5 variables:
#>  $ vin       : chr  "V000001" "V000011" "V000014" "V000014" ...
#>  $ in_service: Date, format: "2023-01-09" "2023-01-27" ...
#>  $ claim_id  : chr  "C000001" "C000002" "C000003" "C000004" ...
#>  $ created   : Date, format: "2024-10-24" "2025-08-27" ...
#>  $ completed : Date, format: "2024-10-31" "2025-09-07" ...
```
