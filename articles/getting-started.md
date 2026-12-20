# Getting started: from raw claims to a forecast in fifteen minutes

Field reliability starts with two files a warranty system hands over: a
**claims** table (one row per ticket) and a **roster** (one row per
vehicle with its in-service date). Everything else is derived from them.
The package ships a synthetic pair for a rear camera module on a
fictional fleet of about 9,800 compact SUVs; nothing in it is real.

``` r

str(camera_claims)
#> 'data.frame':    1156 obs. of  12 variables:
#>  $ vin         : chr  "V000001" "V000011" "V000014" "V000014" ...
#>  $ in_service  : Date, format: "2023-01-09" "2023-01-27" ...
#>  $ claim_id    : chr  "C000001" "C000002" "C000003" "C000004" ...
#>  $ created     : Date, format: "2024-10-24" "2025-08-27" ...
#>  $ completed   : Date, format: "2024-10-31" "2025-09-07" ...
#>  $ status      : chr  "Closed" "Closed" "Closed" "Closed" ...
#>  $ pay_type    : chr  "Warranty" "Warranty" "Warranty" "Warranty" ...
#>  $ part_number : chr  "CAM-2000-A" "CAM-2000-A" "CAM-2000-A" "CAM-2000-A" ...
#>  $ labor_code  : chr  "L-CAM-REPLACE" "L-CAM-REPLACE" "L-CAM-REPLACE" "L-CAM-REPLACE" ...
#>  $ city        : chr  "Miami" "Houston" "Houston" "Houston" ...
#>  $ state       : chr  "FL" "TX" "TX" "TX" ...
#>  $ wo_completed: Date, format: "2024-10-31" "2025-09-07" ...
str(camera_fleet)
#> 'data.frame':    9793 obs. of  8 variables:
#>  $ vin       : chr  "V000001" "V000002" "V000003" "V000004" ...
#>  $ in_service: Date, format: "2023-01-09" "2023-01-25" ...
#>  $ build_date: Date, format: "2022-12-24" "2023-01-09" ...
#>  $ site      : chr  "S01" "S08" "S04" "S08" ...
#>  $ home_state: chr  "FL" "CO" "TX" "CO" ...
#>  $ climate   : chr  "Aw" "BSk" "Cfa" "BSk" ...
#>  $ supplier  : chr  "S1" "S1" "S1" "S3" ...
#>  $ software  : chr  "1.0" "1.0" "1.0" "1.0" ...
```

## 1. Check the files, then build the intervals table

[`check_claims()`](https://nemirsky.github.io/fieldRel/reference/check_claims.md)
reports unparsed dates, claims after the pull date, completed dates
before created dates, duplicate ids and vehicles missing from the
roster.
[`build_intervals()`](https://nemirsky.github.io/fieldRel/reference/build_intervals.md)
then turns the pair into **one row per part**: the original camera from
in-service to its first claim, each replacement from the previous
claim’s completed date to the next claim, and the last part running to
the as-of date. A row that ends without a claim is *censored*: the part
had survived that long, which is evidence, not missing data.

``` r

check_claims(camera_claims, camera_fleet, asof = "2026-06-30")
#> <claims check> 1,156 rows, as of 2026-06-30
#>     created date missing                   0
#>     created date not parseable             0
#>     claims after the as-of date            0
#>     completed date missing                 4.2%
#>     completed before created               0
#>     turnaround (median / p90 / p99)        6 / 9 / 12 days
#>     duplicate claim ids                    0
#>     roster vehicles                        9,793
#>     roster rows without in-service date    0
#>     duplicate vins on the roster           0
#>     claims whose vehicle is not on the roster 0
#>     claims before the in-service date      0
#>     status: Cancelled = 9, Closed = 1147
iv <- build_intervals(camera_claims, camera_fleet, asof = "2026-06-30", keep = c("city", "state"))
#> intervals as of 2026-06-30
#>   claims: 1,156 rows -> 1,147 tickets; 9 cancelled, 0 not this part, 0 without vin/date, 0 completed before created, 25 duplicate tickets merged (median turnaround 6 d)
#>   fleet: 9,793 vehicles with an in-service date, 1,044 with tickets, 0 with tickets but no in-service date
#>   intervals: 10,899 (1,122 failures, 9,777 censored = 90%); events 1..6+: 9,793 / 1,029 / 70 / 5 / 2 / 0
#>   replacement starts imputed: 3.2%; dropped runtime <= 0: 5; starting after as-of: 11
#>   max runtime 1,276 days; overlapping intervals within a vehicle: 0
head(iv[, c("vin", "event_number", "interval_start", "interval_end", "runtime_days", "failed", "start_source", "supplier")])
#> Warning in mean.default(x$censor): argument is not numeric or logical:
#> returning NA
#> <intervals> 6 rows, 5 vehicles, 1 failures, 0 censored (NA%), as of 2026-06-30
#>       vin event_number interval_start interval_end runtime_days failed
#> 1 V000001            1     2023-01-09   2024-10-24          654      1
#> 2 V000001            2     2024-10-31   2026-06-30          607      0
#> 3 V000002            1     2023-01-25   2026-06-30         1252      0
#> 4 V000003            1     2023-01-14   2026-06-30         1263      0
#> 5 V000004            1     2023-01-31   2026-06-30         1246      0
#> 6 V000005            1     2023-01-23   2026-06-30         1254      0
#>   start_source supplier
#> 1   in-service       S1
#> 2    completed       S1
#> 3   in-service       S1
#> 4   in-service       S1
#> 5   in-service       S3
#> 6   in-service       S1
```

Read the QA block before anything else: event 1 should be about the
fleet size and the later events fall fast (a fat event 2 means duplicate
tickets were not merged), the censored share should be high (a low one
means the claims were not joined to the whole roster), and overlaps
within a vehicle should be zero.
[`censoring_plot()`](https://nemirsky.github.io/fieldRel/reference/censoring_plot.md)
is the picture of what the table holds.

``` r

censoring_plot(iv, n = 8)
```

![](getting-started_files/figure-html/censoring-1.png)

## 2. Look before you model: the Nevada chart

Rows are in-service cohorts, columns are calendar months of claims. Age
runs along the diagonals; a season or a software release runs straight
down a column; a bad build lot is a hot row.
[`chart_signature()`](https://nemirsky.github.io/fieldRel/reference/chart_signature.md)
says which of the three the chart is mostly showing.

``` r

nv <- nevada_chart(iv)
plot(nv, value = "rate", margins = TRUE)
```

![](getting-started_files/figure-html/nevada-1.png)

``` r

chart_signature(nv)
#> <chart signature> 30 cohorts x 37 periods, 810 cells with exposure
#>                             component share df
#>                       age (diagonals)    8% 41
#>      calendar on top of age (columns)   41% 36
#>           cohort on top of age (rows)    2% 29
#>  unexplained (noise and interactions)   48% NA
#> verdict: a calendar signature: columns light up across cohorts (season, release, campaign)
```

## 3. Fit the Weibull

[`fit_weibull()`](https://nemirsky.github.io/fieldRel/reference/fit_weibull.md)
is maximum likelihood with the censored rows counted properly. The
probability plot puts age on a log axis and percent failed on the
Weibull scale, so one population is a straight line with slope `beta`;
the strip above it shows the parts still running today.

``` r

fit <- fit_weibull(iv)
fit
#> Weibull fit (MLE)
#>   beta = 1.27  (90%: 1.215 to 1.328)   early wear-out (1.1 < beta < 2)
#>   eta  = 3,890 days  (90%: 3576 to 4231)
#>   MTTF = 3,610, B10 = 662, B50 = 2,915 days
#>   1,122 failures, 9,777 suspensions; log-likelihood -10876.539
weibull_plot(fit)
#> Warning in log(x, base): NaNs produced
```

![](getting-started_files/figure-html/fit-1.png)

``` r

b_life(fit)
#>   b_life  estimate      lower     upper
#> 1     B1  104.0491   94.66742  114.3604
#> 2     B5  375.3998  357.64131  394.0402
#> 3    B10  661.5948  636.37275  687.8165
#> 4    B50 2915.0943 2710.10834 3135.5849
explain(fit)
#> The fitted Weibull has shape beta = 1.27 (early wear-out) and characteristic life eta =
#> 3,890 days, the age by which 63.2% of a population like this one would have failed if
#> nothing else intervened. Beta above one means the chance of failing rises slowly with
#> age: a mild wear or degradation mechanism. Expected cumulative failures: 4.8% by 1 year,
#> 11.3% by 2 years, 18.1% by 3 years. The B10 life, the age by which one unit in ten has
#> failed, is 662 days. There are enough failures that the bounds are tight; the question is
#> whether one Weibull is the right model (weibull_plot(), hazard_plot()). Based on 1,122
#> failures and 9,777 units still running.
```

The same table carries the columns every warranty analysis ends up
splitting by. Three suppliers built the camera and the factory software
version is stamped by build date; `by` fits one line per level and
[`rate_table()`](https://nemirsky.github.io/fieldRel/reference/rate_table.md)
reads claims per 1,000 vehicles at chosen ages.

``` r

fit_weibull(iv, by = "supplier")
#> <3 Weibull fits by supplier>
#>  supplier group     beta beta_lower beta_upper      eta eta_lower eta_upper
#>        S1    S1 1.295899   1.207554   1.390706 4164.797  3631.544  4776.352
#>        S2    S2 1.263597   1.176882   1.356701 3215.325  2841.202  3638.712
#>        S3    S3 1.244060   1.130738   1.368741 4466.069  3683.308  5415.179
#>       b10 n_fail n_susp
#>  733.5476    445   4435
#>  541.7269    431   2917
#>  731.7031    246   2425
weibull_plot(fit_weibull(iv, by = "software"))
#> Warning in log(x, base): NaNs produced
```

![](getting-started_files/figure-html/by-1.png)

``` r

rate_table(iv, at = c(12, 24), by = "supplier")
#> <rate table> claims per 1,000 vehicles at 12, 24 months by supplier, as of 2026-06-30; 90% bounds on the first-claim rate
#>  supplier at units exposed claims_first claims_all first_per_1000 lower upper
#>        S1 12  4444    4439          179        183           40.3  35.7  45.4
#>        S1 24  4444    1813          373        388          104.0  95.6 113.2
#>        S2 12  2920    2914          175        183           59.9  53.1  67.6
#>        S2 24  2920    1189          342        373          140.3 128.7 152.9
#>        S3 12  2429    2425           92         94           37.9  32.0  44.8
#>        S3 24  2429    1008          207        219          106.8  95.2 119.6
#>  all_per_1000
#>          41.2
#>         108.9
#>          62.7
#>         154.9
#>          38.7
#>         113.8
```

## 4. Forecast the returns, and check it

Each surviving part contributes the probability of failing in a coming
month given its age today; the hazard is scaled by a calendar multiplier
([`estimate_seasonality()`](https://nemirsky.github.io/fieldRel/reference/estimate_seasonality.md)),
replaced parts come back at age zero, and planned deliveries start their
own clocks. The backtest rewinds a year, refits, and compares the
forecast with what then happened.

``` r

seas <- estimate_seasonality(fit, iv)
plot(seas)
```

![](getting-started_files/figure-html/forecast-1.png)

``` r

fc <- forecast_returns(fit, at_risk(iv), horizon = 12, seasonality = seas, n_sims = 100, seed = 1)
fc
#> <returns forecast> 12 months from 2026-07, 9,777 units at risk, seasonal, renewals
#>    label at_risk_start expected lower upper cumulative
#>  2026-07          9777    101.4  95.7 108.5      101.4
#>  2026-08          9777    144.3 136.3 154.4      245.8
#>  2026-09          9777    133.1 125.8 142.4      378.9
#>  2026-10          9777    104.9  99.1 112.3      483.8
#>  2026-11          9777     46.8  44.2  50.1      530.6
#>  2026-12          9777     31.6  29.8  33.8      562.2
#>  2027-01          9777     23.2  21.9  24.9      585.4
#>  2027-02          9777     16.6  15.7  17.8      602.0
#>  2027-03          9777     20.2  19.0  21.7      622.2
#>  2027-04          9777     33.0  31.1  35.5      655.2
#>  2027-05          9777     61.7  58.2  66.4      716.8
#>  2027-06          9777     76.0  71.6  81.9      792.8
#> total expected over the horizon: 792.8  (90% band 748 to 850)
plot(fc, history = claims_by_month(iv))
```

![](getting-started_files/figure-html/forecast-2.png)

``` r

bt <- backtest_forecast(iv, asof = "2025-06-30", horizon = 12, n_sims = 0)
plot(bt, per_1000 = TRUE)
```

![](getting-started_files/figure-html/forecast-3.png)

## 5. What to read next

[`vignette("fieldRel")`](https://nemirsky.github.io/fieldRel/articles/fieldRel.md)
walks through every function with the other datasets (early-life
failures, a clean point, a bad lot, wear-out inside a warranty, a usage
clock, and `heater_intervals`, a de-identified real fleet with a
countermeasure in its history);
[`vignette("validation")`](https://nemirsky.github.io/fieldRel/articles/validation.md)
shows the estimators checked against the survival package;
[`glossary()`](https://nemirsky.github.io/fieldRel/reference/glossary.md)
defines the words; `field_report(iv, "camera.html", by = "supplier")`
writes all of the above as one HTML report and `field_app(iv)` opens the
interactive explorer.
