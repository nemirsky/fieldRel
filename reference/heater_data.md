# A real-shaped fleet: the cabin heater of a van fleet, de-identified

The one dataset in the package that is not simulated. It is derived from
a real warranty population - a cabin heater on about 29,000 light
commercial vans delivered May 2022 to December 2026, observed to
2026-12-06 - and de-identified before it came anywhere near the package:
a random half of the vehicles was kept, every vehicle got a new id
(`VIN00001` ...) in random order, all of a vehicle's dates were shifted
earlier by the same random 0-14 days, ticket numbers and
delivery-station cities were dropped, and the `supplier` column (S1 / S2
/ S3) was assigned at random and carries no information. State and
climate zone are kept. The raw pair is reconstructed from the
de-identified intervals so
[`build_intervals()`](https://nemirsky.github.io/fieldRel/reference/build_intervals.md)
rebuilds the table with the package's own cascade (`dedupe_days = 0`,
the upstream table being already de-duplicated).

## Usage

``` r
heater_claims

heater_fleet

heater_intervals
```

## Format

`heater_claims`: a data frame with `vin`, `claim_id`, `created`,
`completed`, `status`, `part_number`, `labor_code` (one row per claim,
already de-duplicated). `heater_fleet`: `vin`, `in_service`,
`home_state`, `climate` (Koppen-Geiger code), `supplier`.
`heater_intervals`: an `fr_intervals` table built from the pair, as of
2026-12-06.

An object of class `data.frame` with 2253 rows and 7 columns.

An object of class `data.frame` with 29420 rows and 5 columns.

An object of class `fr_intervals` (inherits from `data.frame`) with
31669 rows and 16 columns.

## Source

A real warranty population, de-identified with
`data-raw/deidentify_heater.py`.

## Details

What it shows that the simulated fleets cannot: a real fleet ramp, a
real claim history with a sharp summer peak in the humid climates,
repeat claims, and a 2026 in which the summer came in far below what a
model frozen at the end of 2025 expected - a countermeasure in the
field, visible in
`plot(backtest_forecast(heater_intervals, asof = "2025-12-06"), per_1000 = TRUE)`.
There is no entry in
[scenario_truth](https://nemirsky.github.io/fieldRel/reference/scenario_truth.md)
for it: the truth is unknown.

## Examples

``` r
summary(heater_intervals)
#> intervals as of 2026-12-06
#>   claims: 2,253 rows -> 2,253 tickets; 0 cancelled, 0 not this part, 0 without vin/date, 0 completed before created, 4 duplicate tickets merged (median turnaround 10 d)
#>   fleet: 29,420 vehicles with an in-service date, 1,920 with tickets, 0 with tickets but no in-service date
#>   intervals: 31,669 (2,249 failures, 29,420 censored = 93%); events 1..6+: 29,420 / 1,920 / 273 / 46 / 9 / 1
#>   replacement starts imputed: 0.0%; dropped runtime <= 0: 0; starting after as-of: 0
#>   max runtime 1,689 days; overlapping intervals within a vehicle: 0
fit_weibull(heater_intervals, by = "climate")
#> fit_weibull: group BSh skipped (only 0 failure(s): at least 2 are needed for two parameters (or fix the shape with `beta_fixed`))
#> fit_weibull: group BWk skipped (only 1 failure(s): at least 2 are needed for two parameters (or fix the shape with `beta_fixed`))
#> <11 Weibull fits by climate>
#>  climate group     beta beta_lower beta_upper       eta eta_lower  eta_upper
#>       Aw    Aw 1.526935  1.4228613   1.638622  1376.087  1281.105   1478.111
#>      BSk   BSk 1.171758  0.8533132   1.609041 23333.286  8135.987  66917.783
#>      BWh   BWh 1.786534  1.4772314   2.160598  6052.342  4350.893   8419.155
#>      Cfa   Cfa 1.454776  1.4075520   1.503585  3583.546  3393.009   3784.783
#>      Cfb   Cfb 1.824905  1.4638563   2.275005  3527.439  2583.192   4816.842
#>      Csa   Csa 1.475269  0.9341033   2.329954 13101.230  3662.155  46869.195
#>      Csb   Csb 1.352783  1.1332485   1.614846 13306.785  8240.758  21487.165
#>      Dfa   Dfa 1.593698  1.4000111   1.814182  5643.578  4447.522   7161.286
#>      Dfb   Dfb 1.239744  1.0069270   1.526391 11142.144  6371.804  19483.867
#>      Dsb   Dsb 2.081159  0.7265857   5.961060 13270.362  1010.694 174239.145
#>      Dwa   Dwa 1.006129  0.5636209   1.796057 37139.846  3444.377 400469.531
#>        b10 n_fail n_susp
#>   315.2036    359    975
#>  3419.0922     19   1087
#>  1717.4107     54   1283
#>   762.9757   1549  17481
#>  1027.8100     30    538
#>  2849.9776      8    674
#>  2521.2750     63   2781
#>  1375.0326    110   2280
#>  1814.0231     48   1351
#>  4500.6779      2    353
#>  3967.0823      6    388
bt <- backtest_forecast(heater_intervals, asof = "2025-12-06", horizon = 12, n_sims = 0)
plot(bt, per_1000 = TRUE)
```
