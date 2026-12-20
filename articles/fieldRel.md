# fieldRel: the full tour

Every function in the package, in the order the work happens, on the
synthetic datasets.
[`vignette("getting-started")`](https://nemirsky.github.io/fieldRel/articles/getting-started.md)
is the short version.

## 1. From claims to intervals

The cascade, with every rule named in
[`?build_intervals`](https://nemirsky.github.io/fieldRel/reference/build_intervals.md).
Column names are arguments, so any extract plugs in;
[`read_claims_file()`](https://nemirsky.github.io/fieldRel/reference/read_claims_file.md)
and
[`guess_columns()`](https://nemirsky.github.io/fieldRel/reference/guess_columns.md)
get a CSV or Excel export into the standard names first.

``` r

odd <- data.frame(VehicleID = c("A", "A"), SR_Number = c("1", "2"), Open_Date = c("2024-06-01", "2025-02-10"), Closed_Date = c("2024-06-05", NA))
guess_columns(odd)
#> column guess (role = column):
#>   vin           = VehicleID
#>   claim_id      = SR_Number
#>   created       = Open_Date
#>   completed     = Closed_Date
iv <- build_intervals(camera_claims, camera_fleet, asof = "2026-06-30", keep = c("city", "state"), verbose = FALSE)
summary(iv)
#> intervals as of 2026-06-30
#>   claims: 1,156 rows -> 1,147 tickets; 9 cancelled, 0 not this part, 0 without vin/date, 0 completed before created, 25 duplicate tickets merged (median turnaround 6 d)
#>   fleet: 9,793 vehicles with an in-service date, 1,044 with tickets, 0 with tickets but no in-service date
#>   intervals: 10,899 (1,122 failures, 9,777 censored = 90%); events 1..6+: 9,793 / 1,029 / 70 / 5 / 2 / 0
#>   replacement starts imputed: 3.2%; dropped runtime <= 0: 5; starting after as-of: 11
#>   max runtime 1,276 days; overlapping intervals within a vehicle: 0
```

A table built elsewhere (SQL, another tool) is adopted with
[`as_intervals()`](https://nemirsky.github.io/fieldRel/reference/as_intervals.md);
[`censor_at()`](https://nemirsky.github.io/fieldRel/reference/censor_at.md)
rewinds any table to an earlier date;
[`add_usage()`](https://nemirsky.github.io/fieldRel/reference/add_usage.md)
puts miles or hours on every row from odometer readings or a daily
telemetry table.

``` r

head(usage_intervals[, c("vin", "runtime_days", "failed", "miles", "miles_cum", "miles_per_day")])
#> Warning in mean.default(x$censor): argument is not numeric or logical:
#> returning NA
#> <intervals> 6 rows, 4 vehicles, 3 failures, 0 censored (NA%), as of 2026-06-30
#>       vin runtime_days failed    miles miles_cum miles_per_day
#> 1 V000001         1255      0 28659.00     28659      22.83586
#> 2 V000002          681      1 56514.00     56514      82.98678
#> 3 V000002          529      1 43900.09    100995      82.98694
#> 4 V000002           40      0  3320.00    105145      83.00000
#> 5 V000003         1274      0 23609.00     23609      18.53140
#> 6 V000004         1213      1 39549.00     39549      32.60429
```

## 2. Nevada and cohort charts

``` r

nv <- nevada_chart(iv, by = "quarter")
plot(nv, margins = TRUE, label = TRUE)
```

![](fieldRel_files/figure-html/charts-1.png)

``` r

lc <- cohort_chart(iv, axis = "age", by = "quarter", bin = 3)
plot(lc, value = "cumulative")
```

![](fieldRel_files/figure-html/charts-2.png)

``` r

plot(cohort_chart(usage_intervals, axis = "usage", usage_col = "miles_cum", bin = 10000, by = "quarter"))
```

![](fieldRel_files/figure-html/charts-3.png)

The age axis divides each cell by the vehicles of the cohort that
reached that age (the *exposure*), so young and old cohorts compare
fairly; the usage axis does the same with miles. `events = "first"`
drops repeat claims, which is what a first-failure Weibull assumes. The
chart alone carries enough to fit:

``` r

fit_weibull(nevada_chart(iv, events = "first"))
#> Weibull fit (MLE) from a Nevada chart
#>   beta = 1.276  (90%: 1.217 to 1.338)   early wear-out (1.1 < beta < 2)
#>   eta  = 3,921 days  (90%: 3591 to 4282)
#>   MTTF = 3,635, B10 = 673, B50 = 2,943 days
#>   1,044 failures, 8,749 suspensions; log-likelihood -6599.1223
fit_weibull(iv[iv$event_number == 1, ])
#> Weibull fit (MLE)
#>   beta = 1.287  (90%: 1.229 to 1.349)   early wear-out (1.1 < beta < 2)
#>   eta  = 3,878 days  (90%: 3557 to 4228)
#>   MTTF = 3,589, B10 = 675, B50 = 2,917 days
#>   1,044 failures, 8,749 suspensions; log-likelihood -10135.55
```

A cohort chart can be read without the vehicle table at all.
[`read_nevada()`](https://nemirsky.github.io/fieldRel/reference/read_nevada.md)
takes the wide CSV a warranty system exports;
[`write_chart()`](https://nemirsky.github.io/fieldRel/reference/write_chart.md)
writes one.

``` r

chart_signature(camera_nevada)
#> <chart signature> 30 cohorts x 37 periods, 810 cells with exposure
#>                             component share df
#>                       age (diagonals)    8% 41
#>      calendar on top of age (columns)   41% 36
#>           cohort on top of age (rows)    2% 29
#>  unexplained (noise and interactions)   48% NA
#> verdict: a calendar signature: columns light up across cohorts (season, release, campaign)
chart_signature(nevada_chart(wearout_intervals))
#> <chart signature> 30 cohorts x 65 periods, 1697 cells with exposure
#>                             component share df
#>                       age (diagonals)   70% 71
#>      calendar on top of age (columns)    1% 64
#>           cohort on top of age (rows)    0% 29
#>  unexplained (noise and interactions)   29% NA
#> verdict: an age signature: the chart follows the diagonals, the ordinary Weibull picture
chart_signature(nevada_chart(badlot_intervals, cohort_col = "build_date"))
#> <chart signature> 33 cohorts x 41 periods, 947 cells with exposure
#>                             component share df
#>                       age (diagonals)   14% 44
#>      calendar on top of age (columns)    2% 40
#>           cohort on top of age (rows)   39% 32
#>  unexplained (noise and interactions)   45% NA
#> verdict: a cohort signature: some rows are hot (a build lot, a clean point); try cohort_col = "build_date"
```

## 3. The Weibull fit

``` r

fit <- fit_weibull(iv)
summary(fit)
#>   parameter    estimate       lower       upper
#> 1      beta    1.270296    1.215103    1.327996
#> 2       eta 3890.072346 3576.454805 4231.190853
#> 3      mttf 3610.194045          NA          NA
#> 4        B1  104.049060   94.667424  114.360425
#> 5       B10  661.594776  636.372746  687.816459
#> 6       B50 2915.094295 2710.108336 3135.584891
predict(fit, c(365, 730, 1095))
#>      t   estimate      lower     upper
#> 1  365 0.04829009 0.04543059 0.0513247
#> 2  730 0.11253611 0.10744423 0.1178530
#> 3 1095 0.18112477 0.17242365 0.1902126
quantile(fit, c(0.01, 0.10))
#>      p estimate     lower    upper
#> 1 0.01 104.0491  94.66742 114.3604
#> 2 0.10 661.5948 636.37275 687.8165
confint(fit)
#>            lower       upper
#> beta    1.215103    1.327996
#> eta  3576.454805 4231.190853
lr_confint(fit_weibull(iv[iv$site == "S05", ]), p = c(1, 10))     # likelihood-ratio bounds on a small group
#>   b_life estimate     lower     upper
#> 1     B1  275.842  185.6064  372.0288
#> 2    B10 1793.388 1374.7056 2623.3824
```

### Points: Kaplan-Meier or median ranks

``` r

weibull_plot(fit, points = "km", point_bounds = TRUE)
#> Warning in log(x, base): NaNs produced
```

![](fieldRel_files/figure-html/points-1.png)

``` r

median_ranks(bench_test, time = "hours")
#> <median ranks> 20 units, 14 failures, 6 suspensions; bernard positions, Johnson's adjusted ranks
#>  time event order adjusted_rank median_rank rank_5 rank_95   ln_t weibull_y
#>    80     1     1        1.0000      0.0343 0.0026  0.1391 4.3820   -3.3548
#>   140     1     2        2.0000      0.0833 0.0181  0.2161 4.9416   -2.4417
#>   150     0     3            NA          NA     NA      NA 5.0106        NA
#>   219     1     4        3.0556      0.1351 0.0437  0.2861 5.3891   -1.9302
#>   252     1     5        4.1111      0.1868 0.0748  0.3502 5.5294   -1.5760
#>   284     1     6        5.1667      0.2386 0.1098  0.4103 5.6490   -1.2999
#>   313     1     7        6.2222      0.2903 0.1478  0.4674 5.7462   -1.0703
#>   343     1     8        7.2778      0.3420 0.1882  0.5220 5.8377   -0.8708
#>   372     1     9        8.3333      0.3938 0.2307  0.5744 5.9189   -0.6921
#>   401     1    10        9.3889      0.4455 0.2753  0.6248 5.9940   -0.5281
#>   420     0    11            NA          NA     NA      NA 6.0403        NA
#>   431     1    12       10.5500      0.5025 0.3265  0.6780 6.0661   -0.3594
#>   495     1    13       11.7111      0.5594 0.3799  0.7290 6.2046   -0.1990
#>   530     1    14       12.8722      0.6163 0.4357  0.7777 6.2729   -0.0431
#>   568     1    15       14.0333      0.6732 0.4939  0.8240 6.3421    0.1119
#>   611     1    16       15.1944      0.7301 0.5548  0.8675 6.4151    0.2699
#>   650     0    17            NA          NA     NA      NA 6.4770        NA
#>   650     0    18            NA          NA     NA      NA 6.4770        NA
#>   650     0    19            NA          NA     NA      NA 6.4770        NA
#>   650     0    20            NA          NA     NA      NA 6.4770        NA
rank_regression(bench_test, time = "hours")
#> Weibull rank regression (bernard positions, y on x): beta = 1.825, eta = 550, r^2 = 0.99; 14 failures, 6 suspensions
weibull_plot(fit_weibull(bench_test, time = "hours", unit = "hours"), points = "ranks", point_bounds = TRUE)
#> Warning in log(x, base): NaNs produced
```

![](fieldRel_files/figure-html/points-2.png)

### Shape

``` r

hazard_plot(infant_intervals, fit_weibull(infant_intervals), bins = 10)
```

![](fieldRel_files/figure-html/hazard-1.png)

``` r

fit_weibull(wearout_intervals)
#> Weibull fit (MLE)
#>   beta = 3.028  (90%: 2.935 to 3.124)   wear-out (2 < beta < 4)
#>   eta  = 1,470 days  (90%: 1448 to 1493)
#>   MTTF = 1,313, B10 = 699, B50 = 1,303 days
#>   2,341 failures, 6,781 suspensions; log-likelihood -20010.736
```

### By group

``` r

fits <- fit_weibull(iv, by = "climate")
fits
#> <6 Weibull fits by climate>
#>  climate group     beta beta_lower beta_upper       eta eta_lower eta_upper
#>       Aw    Aw 1.328044  1.2117848   1.455457  1317.683  1186.752  1463.059
#>      BSk   BSk 1.207408  0.9979993   1.460756  9800.208  5834.371 16461.772
#>      BWh   BWh 1.255203  0.9719189   1.621056 10771.867  5263.529 22044.737
#>      Cfa   Cfa 1.370821  1.2897309   1.457010  2384.322  2180.575  2607.108
#>      Csb   Csb 1.200997  0.9708191   1.485750  9544.691  5364.335 16982.743
#>      Dfa   Dfa 1.272397  1.1319030   1.430329  5937.957  4560.690  7731.140
#>        b10 n_fail n_susp
#>   242.0471    238    573
#>  1519.8369     63   1492
#>  1793.3878     35   1059
#>   461.7622    570   3026
#>  1465.5582     51   1158
#>  1012.8417    165   2469
weibull_plot(fits)
#> Warning in log(x, base): NaNs produced
```

![](fieldRel_files/figure-html/groups-1.png)

``` r

compare_fits(fits, ref = "Cfa")
#> <fit comparison> by climate, reference Cfa; 90% bounds on the ratios
#>  group beta   eta eta_ratio eta_lower eta_upper  b10 b10_ratio b10_lower
#>     Aw 1.33  1320     0.553     0.482     0.634  242     0.524     0.459
#>    BSk 1.21  9800     4.110     2.430     6.960 1520     3.290     2.630
#>    BWh 1.26 10800     4.520     2.200     9.300 1790     3.880     2.820
#>    Cfa 1.37  2380     1.000     0.881     1.130  462     1.000     0.923
#>    Csb 1.20  9540     4.000     2.230     7.170 1470     3.170     2.480
#>    Dfa 1.27  5940     2.490     1.880     3.290 1010     2.190     1.940
#>  b10_upper n_fail
#>      0.598    238
#>      4.120     63
#>      5.340     35
#>      1.080    570
#>      4.060     51
#>      2.480    165
#>                                       test  chisq df         p
#>         same beta and eta (one population) 716.28 10 2.01e-147
#>  same beta, different eta (parallel lines)   2.56  5  7.68e-01
#> pooled fit: beta 1.27, eta 3,890
f2 <- fit_weibull(iv, by = c("supplier", "software"))
weibull_plot(f2, colour = "supplier", facet = "software")
#> Warning in log(x, base): NaNs produced
#> Warning in log(x, base): NaNs produced
#> Warning in log(x, base): NaNs produced
```

![](fieldRel_files/figure-html/groups-2.png)

``` r

rate_table(iv, at = c(12, 24), by = c("supplier", "software"))
#> <rate table> claims per 1,000 vehicles at 12, 24 months by supplier x software, as of 2026-06-30; 90% bounds on the first-claim rate
#>  supplier software at units exposed claims_first claims_all first_per_1000
#>        S1      1.0 12  1400    1400           42         42           30.0
#>        S1      1.0 24  1400    1400          129        134           92.1
#>        S1      1.1 12  2151    2151          104        108           48.3
#>        S1      1.1 24  2151     413          206        216          118.9
#>        S1      2.0 12   893     888           33         33           37.0
#>        S1      2.0 24   893       0           38         38           50.5
#>        S2      1.0 12   947     947           40         41           42.2
#>        S2      1.0 24   947     947          110        120          116.2
#>        S2      1.1 12  1377    1377          108        114           78.4
#>        S2      1.1 24  1377     242          199        218          168.5
#>        S2      2.0 12   596     590           27         28           45.3
#>        S2      2.0 24   596       0           33         35           69.6
#>        S3      1.0 12   783     783           28         28           35.8
#>        S3      1.0 24   783     783           84         91          107.3
#>        S3      1.1 12  1156    1156           53         55           45.8
#>        S3      1.1 24  1156     225          105        110          110.7
#>        S3      2.0 12   490     486           11         11           22.4
#>        S3      2.0 24   490       0           18         18           56.8
#>  lower upper all_per_1000
#>   23.4  38.5         30.0
#>   80.2 105.7         95.7
#>   41.3  56.6         50.2
#>  104.9 134.6        125.1
#>   27.9  48.9         37.0
#>   37.7  67.4         50.4
#>   32.7  54.4         43.3
#>  100.2 134.5        126.7
#>   67.3  91.3         82.8
#>  149.4 189.8        184.3
#>   33.2  61.6         47.0
#>   46.6 103.4         76.1
#>   26.3  48.5         35.8
#>   90.5 127.0        116.2
#>   36.7  57.1         47.6
#>   92.7 132.0        114.8
#>   13.7  36.6         22.4
#>   34.3  93.4         57.4
reliability_plot(fits, facet = TRUE)
```

![](fieldRel_files/figure-html/groups-3.png)

### Few failures: bring a prior

``` r

few <- iv[iv$site == "S05" & iv$in_service >= as.Date("2024-07-01"), ]
fit_weibull(few)
#> Weibull fit (MLE)
#>   beta = 1.732  (90%: 1.189 to 2.523)   early wear-out (1.1 < beta < 2)
#>   eta  = 4,455 days  (90%: 1982 to 10015)
#>   MTTF = 3,970, B10 = 1,215, B50 = 3,605 days
#>   17 failures, 637 suspensions; log-likelihood -183.37701
fb <- fit_weibull_bayes(few, beta_prior = c(1.5, 0.25))
fb
#> Bayesian Weibull fit (grid posterior)
#>   prior: beta lognormal, median 1.5, sd(log) 0.25; eta flat on log(eta)
#>   beta: posterior median 1.552 (90% credible 1.156 to 2.049), mean 1.558, mode 1.635   early wear-out (1.1 < beta < 2)
#>   eta:  posterior median 5,546 days (90% credible 3,053 to 13,057)
#>   B1 = 300 (210 to 401), B10 = 1,336 (990 to 2,064) days; 17 failures, 637 suspensions
weibull_plot(fb)
#> Warning in log(x, base): NaNs produced
```

![](fieldRel_files/figure-html/bayes-1.png)

``` r

c(flat_prior = fit_weibull_bayes(iv)$beta, mle = fit$beta)
#> flat_prior        mle 
#>   1.267585   1.270296
```

### Weibayes and the usage clock

``` r

fit_weibull(iv, beta_fixed = 1.5)
#> Weibull fit (MLE, Weibayes: beta fixed)
#>   beta = 1.5  (90%: 1.5 to 1.5)   early wear-out (1.1 < beta < 2)
#>   eta  = 3,015 days  (90%: 2918 to 3115)
#>   MTTF = 2,721, B10 = 672, B50 = 2,361 days
#>   1,122 failures, 9,777 suspensions; log-likelihood -10896.908
fit_weibull(usage_intervals)                                  # days: the mixture of drivers flattens the slope
#> Weibull fit (MLE)
#>   beta = 1.652  (90%: 1.613 to 1.693)   early wear-out (1.1 < beta < 2)
#>   eta  = 1,142 days  (90%: 1118 to 1166)
#>   MTTF = 1,021, B10 = 292, B50 = 914 days
#>   3,167 failures, 6,790 suspensions; log-likelihood -26117.617
fit_weibull(usage_intervals, time = "miles", unit = "miles")  # miles: the truth (beta 2, eta 60,000)
#> Weibull fit (MLE)
#>   beta = 2.02  (90%: 1.978 to 2.063)   wear-out (2 < beta < 4)
#>   eta  = 59,563 miles  (90%: 58640 to 60500)
#>   MTTF = 52,777, B10 = 19,552, B50 = 49,680 miles
#>   3,167 failures, 6,790 suspensions; log-likelihood -38256.926
```

## 4. The forecast

``` r

ar <- at_risk(iv)
ar
#> <at risk> 9,777 units in 1181 age groups, as of 2026-06-30, clock runtime_days
#>   all: 9,777 units, age 1 to 1,276 (median 626)
seas <- estimate_seasonality(fit, iv)
seas
#> <seasonality> calendar-month hazard multipliers (exposure-weighted mean 1)
#>  month name observed expected multiplier
#>      1  Jan       34     96.5       0.37
#>      2  Feb       25     92.2       0.29
#>      3  Mar       32    107.2       0.31
#>      4  Apr       56    109.3       0.52
#>      5  May      111    118.6       0.94
#>      6  Jun      141    118.6       1.18
#>      7  Jul      119     69.8       1.68
#>      8  Aug      179     73.9       2.38
#>      9  Sep      173     75.5       2.26
#>     10  Oct      142     82.2       1.71
#>     11  Nov       65     83.9       0.78
#>     12  Dec       45     91.4       0.50
plan <- data.frame(month = c("2026-07", "2026-08", "2026-09", "2026-10"), units = c(500, 500, 400, 300))
fc <- forecast_returns(fit, ar, horizon = 12, seasonality = seas, future_production = plan, n_sims = 100, seed = 1)
fc
#> <returns forecast> 12 months from 2026-07, 9,777 units at risk, seasonal, renewals, 1,700 future units
#>    label at_risk_start expected lower upper cumulative
#>  2026-07          9777    102.2  96.4 109.2      102.2
#>  2026-08         10277    148.6 140.3 158.6      250.8
#>  2026-09         10777    140.4 132.6 149.7      391.2
#>  2026-10         11177    113.1 106.9 120.5      504.4
#>  2026-11         11477     51.3  48.4  54.7      555.6
#>  2026-12         11477     34.9  32.9  37.2      590.5
#>  2027-01         11477     25.8  24.3  27.5      616.3
#>  2027-02         11477     18.5  17.5  19.8      634.8
#>  2027-03         11477     22.6  21.3  24.2      657.4
#>  2027-04         11477     37.0  34.9  39.7      694.4
#>  2027-05         11477     69.4  65.5  74.5      763.8
#>  2027-06         11477     85.7  80.9  92.0      849.5
#> total expected over the horizon: 849.5  (90% band 802 to 907)
plot(fc, history = claims_by_month(iv))
```

![](fieldRel_files/figure-html/forecast-1.png)

``` r

explain(fc)
#> Starting from 9,777 units at risk as of 2026-06-30, the model expects 849 claims over the
#> next 12 months (2026-07 to 2027-06), peaking in 2026-08 with 149. Each surviving unit
#> contributes the probability of failing in a month given that it has lasted to its current
#> age, scaled by the calendar multiplier of that month, and replaced parts can fail again.
#> The 90% band on the total runs from 802 to 907. 1,700 units still to be delivered are
#> included at their planned dates. This is a conditional forecast: it assumes the fitted
#> hazard keeps holding and nothing changes in the field.
```

A redesigned service part believed 90 % effective is a renewal hazard
multiplier; a build population carrying a fix is a hazard multiplier by
population, or its own fit:

``` r

forecast_returns(fit, ar, horizon = 12, seasonality = seas, renewal_hazard_mult = 0.1, n_sims = 0)
#> <returns forecast> 12 months from 2026-07, 9,777 units at risk, seasonal, renewals
#>    label at_risk_start expected cumulative
#>  2026-07          9777    101.4      101.4
#>  2026-08          9777    143.7      245.2
#>  2026-09          9777    131.7      376.9
#>  2026-10          9777    103.1      480.0
#>  2026-11          9777     45.7      525.7
#>  2026-12          9777     30.7      556.4
#>  2027-01          9777     22.5      578.8
#>  2027-02          9777     16.1      594.9
#>  2027-03          9777     19.5      614.4
#>  2027-04          9777     31.7      646.1
#>  2027-05          9777     59.2      705.3
#>  2027-06          9777     72.7      778.0
#> total expected over the horizon: 778
cp <- cleanpoint_intervals; cp$fix <- ifelse(cp$build_date >= as.Date("2024-07-01"), "post", "pre")
fits_cp <- fit_weibull(cp, by = "fix")
fits_cp
#> <2 Weibull fits by fix>
#>   fix group     beta beta_lower beta_upper       eta eta_lower eta_upper
#>  post  post 1.217293   1.044913   1.418110 12354.945  7327.970 20830.416
#>   pre   pre 1.466837   1.399899   1.536976  2305.277  2177.829  2440.183
#>        b10 n_fail n_susp
#>  1945.2511    100   6026
#>   497.1006   1028   3982
forecast_returns(fits_cp, at_risk(cp, population = "fix"), horizon = 12, n_sims = 0)
#> <returns forecast> 12 months from 2026-07, 10,008 units at risk, renewals
#>    label at_risk_start expected cumulative
#>  2026-07         10008     55.6       55.6
#>  2026-08         10008     56.3      111.9
#>  2026-09         10008     55.1      167.0
#>  2026-10         10008     57.5      224.4
#>  2026-11         10008     56.1      280.6
#>  2026-12         10008     58.6      339.1
#>  2027-01         10008     59.1      398.2
#>  2027-02         10008     53.8      452.0
#>  2027-03         10008     60.0      512.0
#>  2027-04         10008     58.5      570.5
#>  2027-05         10008     60.9      631.4
#>  2027-06         10008     59.4      690.8
#> total expected over the horizon: 690.8
```

### Per population, and two warranty limits

``` r

fb_sup <- forecast_by(fit_weibull(iv, by = "supplier"), at_risk(iv, population = "supplier"), horizon = 12, seasonality = seas, n_sims = 100, seed = 1)
fb_sup
#> <returns by population> 3 populations, 12 months from 2026-07, as of 2026-06-30
#> expected over the horizon:
#>  population expected share
#>          S1    323.1   41%
#>          S2    299.7   38%
#>          S3    170.3   21%
#> fleet total by month:
#>    label at_risk_start expected lower upper cumulative
#>  2026-07          9777    101.5  91.8 114.1      101.5
#>  2026-08          9777    144.3 130.7 162.3      245.8
#>  2026-09          9777    133.1 120.8 149.7      379.0
#>  2026-10          9777    104.9  95.3 118.0      483.9
#>  2026-11          9777     46.8  42.5  52.7      530.7
#>  2026-12          9777     31.6  28.6  35.6      562.3
#>  2027-01          9777     23.2  21.0  26.2      585.5
#>  2027-02          9777     16.6  15.0  18.8      602.1
#>  2027-03          9777     20.2  18.3  22.9      622.3
#>  2027-04          9777     33.0  29.9  37.5      655.3
#>  2027-05          9777     61.7  55.8  70.4      717.0
#>  2027-06          9777     76.0  68.8  87.0      793.1
plot(fb_sup)
```

![](fieldRel_files/figure-html/by-pop-1.png)

``` r

fit_u <- fit_weibull(usage_intervals); ar_u <- at_risk(usage_intervals, usage_rate = "miles_per_day")
rbind(days_only = sum(forecast_returns(fit_u, ar_u, horizon = 12, warranty_days = 1095, n_sims = 0)$expected),
      days_or_36k_miles = sum(forecast_returns(fit_u, ar_u, horizon = 12, warranty_days = 1095, warranty_usage = 36000, n_sims = 0)$expected))
#>                       [,1]
#> days_only         1828.545
#> days_or_36k_miles 1059.818
warranty_reserve(fit_u, usage_intervals, warranty_days = 1095, warranty_usage = 36000, usage_cum = "miles_cum", usage_rate = "miles_per_day",
                 cost_per_repair = 420, by = "year")
#> <warranty reserve> as of 2026-06-30, 1,095-day / 36,000-usage warranty: 6,790 surviving parts, 3,326 still in warranty
#>  cohort units in_warranty mean_remaining_months expected_claims expected_cost
#>    2023  2013         303                   0.4            34.0         14300
#>    2024  3022        1568                   4.4           463.1        194494
#>    2025  1755        1455                  10.1           548.8        230485
#> expected claims to end of warranty: 1,045.9; cost 439,280 (repeat claims included)
```

### Check it

``` r

bt <- backtest_forecast(iv, asof = "2025-06-30", horizon = 12, n_sims = 0)
bt
#> <returns backtest> forecast from 2025-06-30, 12 months; fit as of then: beta 1.274, eta 4,524
#>    label at_risk_start expected lower upper actual units_in_service
#>  2025-07          9767     65.5  52.2  78.8     89             9793
#>  2025-08          9767     91.1  75.4 106.8    133             9793
#>  2025-09          9767    115.4  97.7 133.1    109             9793
#>  2025-10          9767     73.0  59.0  87.1     99             9793
#>  2025-11          9767     30.0  21.0  39.0     47             9793
#>  2025-12          9767     30.8  21.6  39.9     25             9793
#>  2026-01          9767     18.1  11.1  25.2     22             9793
#>  2026-02          9767     11.9   6.2  17.5     17             9793
#>  2026-03          9767     12.3   6.5  18.0     23             9793
#>  2026-04          9767     32.0  22.7  41.4     27             9793
#>  2026-05          9767     47.2  35.9  58.5     64             9793
#>  2026-06          9767     61.5  48.6  74.4     76             9793
#>  expected_per_1000 actual_per_1000
#>                6.7             9.1
#>                9.3            13.6
#>               11.8            11.1
#>                7.5            10.1
#>                3.1             4.8
#>                3.1             2.6
#>                1.9             2.2
#>                1.2             1.7
#>                1.3             2.3
#>                3.3             2.8
#>                4.8             6.5
#>                6.3             7.8
#> months with actuals: 12; expected 589 vs actual 731 (-19%); mean abs. monthly error 26%; band: Poisson count band, expected +/- 1.645 sqrt(expected)
plot(bt, per_1000 = TRUE)
```

![](fieldRel_files/figure-html/backtest-1.png)

The camera fleet carries supplier and software cohort effects that a
pooled fit cannot follow, which is what the backtest is for: the
per-1,000 view shows where the one-fleet model drifts, and
[`forecast_by()`](https://nemirsky.github.io/fieldRel/reference/forecast_by.md)
is the answer.

## 5. Repeat claims: the MCF

``` r

m <- mcf(iv, by = "supplier")
m
#> <MCF> claims per vehicle by age in months, by supplier; 90% bounds
#>  group at        mcf      lower      upper n_risk
#>     S1  6 0.01597660 0.01314378 0.01941996   4444
#>     S1 12 0.04117912 0.03646527 0.04650232   4444
#>     S1 24 0.10893330 0.09985518 0.11883673   1837
#>     S1 36 0.15970635 0.14488921 0.17603877    469
#>     S2  6 0.02260274 0.01846100 0.02767368   2920
#>     S2 12 0.06267123 0.05549782 0.07077186   2920
#>     S2 24 0.15492615 0.14183421 0.16922654   1230
#>     S2 36 0.23958714 0.21638852 0.26527284    267
#>     S3  6 0.01687937 0.01305632 0.02182186   2429
#>     S3 12 0.03869905 0.03266187 0.04585215   2429
#>     S3 24 0.11379937 0.10133580 0.12779588   1019
#>     S3 36 0.16255055 0.14162332 0.18657014    209
plot(m)
```

![](fieldRel_files/figure-html/mcf-1.png)

``` r

mcf_compare(m, groups = c("S1", "S2"), at = c(12, 24))
#>   at     mcf_S1     mcf_S2  difference       lower       upper     ratio
#> 1 12 0.04117912 0.06267123 -0.02149211 -0.03060801 -0.01237622 0.6570657
#> 2 24 0.10893330 0.15492615 -0.04599286 -0.06263455 -0.02935116 0.7031305
#>           z            p
#> 1 -3.877994 1.053215e-04
#> 2 -4.545901 5.470078e-06
```

## 6. Words, report, explorer

``` r

glossary("exposure")
#> Exposure: What the claims are divided by: vehicles in service, vehicles that reached an
#>     age, or unit-years of observation.
explain(camera_nevada)
#> A Nevada chart: each row is a cohort of vehicles that entered service in the same month
#> (30 rows, 9,793 vehicles), each column a calendar month. A cell counts the claims that
#> cohort produced in that period, so a row reads as a life story and a column as what
#> happened to everyone at once. Diagonal streaks follow age (every cohort hits the same age
#> a period later than the one above it); a vertical stripe is a calendar effect that
#> touched every cohort in the same period, such as a season, a software release or a
#> campaign; a hot row is a cohort problem. The heaviest row per vehicle is 2023-04 (207.1
#> claims per 1,000 so far); the busiest column is 2025-08 with 133 claims.
#> chart_signature() reads it as a calendar signature: columns light up across cohorts
#> (season, release, campaign).
```

`field_report(iv, "camera.html", title = "Rear camera", by = "supplier")`
writes every section above as one HTML report; `field_app(iv)` opens the
explorer, where the chart axis, cohort granularity, grouping factor,
event filter and forecast horizon are menus and the chart, probability
plot, fit table, forecast and rate table update together.

## 7. A real-shaped fleet

`heater_intervals` is the one dataset that was not simulated: a cabin
heater on about 29,000 vans, derived from a real warranty population and
de-identified (a random half of the vehicles, new ids, a per-vehicle
date shift, no ticket numbers or cities, suppliers drawn at random). It
has what the simulated fleets cannot have: a real delivery ramp, a real
claim history, and a countermeasure. The summer of 2026 came in far
below what a model frozen at the end of 2025 expected; the per-1,000
backtest view is the picture of it.

``` r

summary(heater_intervals)
#> intervals as of 2026-12-06
#>   claims: 2,253 rows -> 2,253 tickets; 0 cancelled, 0 not this part, 0 without vin/date, 0 completed before created, 4 duplicate tickets merged (median turnaround 10 d)
#>   fleet: 29,420 vehicles with an in-service date, 1,920 with tickets, 0 with tickets but no in-service date
#>   intervals: 31,669 (2,249 failures, 29,420 censored = 93%); events 1..6+: 29,420 / 1,920 / 273 / 46 / 9 / 1
#>   replacement starts imputed: 0.0%; dropped runtime <= 0: 0; starting after as-of: 0
#>   max runtime 1,689 days; overlapping intervals within a vehicle: 0
hv <- nevada_chart(heater_intervals, by = "quarter", period_by = "month")
plot(hv, value = "rate", margins = TRUE)
```

![](fieldRel_files/figure-html/heater-1.png)

``` r

chart_signature(nevada_chart(heater_intervals))
#> <chart signature> 49 cohorts x 56 periods, 1379 cells with exposure
#>                             component share df
#>                       age (diagonals)   10% 54
#>      calendar on top of age (columns)   43% 54
#>           cohort on top of age (rows)    7% 48
#>  unexplained (noise and interactions)   39% NA
#> verdict: a calendar signature: columns light up across cohorts (season, release, campaign)
fit_h <- fit_weibull(heater_intervals); fit_h
#> Weibull fit (MLE)
#>   beta = 1.378  (90%: 1.34 to 1.417)   early wear-out (1.1 < beta < 2)
#>   eta  = 4,657 days  (90%: 4420 to 4907)
#>   MTTF = 4,256, B10 = 910, B50 = 3,570 days
#>   2,249 failures, 29,420 suspensions; log-likelihood -22522.769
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
estimate_seasonality(fit_h, heater_intervals)
#> <seasonality> calendar-month hazard multipliers (exposure-weighted mean 1)
#>  month name observed expected multiplier
#>      1  Jan       52    147.5       0.36
#>      2  Feb       26    141.0       0.19
#>      3  Mar       51    163.7       0.32
#>      4  Apr       78    167.2       0.47
#>      5  May      202    181.9       1.10
#>      6  Jun      336    185.0       1.79
#>      7  Jul      618    200.0       3.04
#>      8  Aug      425    210.3       1.99
#>      9  Sep      227    214.9       1.04
#>     10  Oct      125    234.7       0.53
#>     11  Nov       79    239.2       0.33
#>     12  Dec       30    140.4       0.22
bt_h <- backtest_forecast(heater_intervals, asof = "2025-12-06", horizon = 12, n_sims = 0)
bt_h
#> <returns backtest> forecast from 2025-12-06, 12 months; fit as of then: beta 1.534, eta 3,099
#>    label at_risk_start expected lower upper actual units_in_service
#>  2025-12         18899     14.2   8.0  20.4     11            18910
#>  2026-01         18900     27.6  19.0  36.3     28            19702
#>  2026-02         19692     12.3   6.6  18.1     16            20929
#>  2026-03         20919     18.4  11.4  25.5     35            21904
#>  2026-04         21894     30.1  21.1  39.1     50            22802
#>  2026-05         22792     68.1  54.6  81.7    135            24059
#>  2026-06         24049    239.9 214.5 265.4     91            25025
#>  2026-07         25015    425.4 391.4 459.3    175            26126
#>  2026-08         26116    346.9 316.2 377.5     57            27382
#>  2026-09         27372    200.5 177.2 223.7     11            28691
#>  2026-10         28681    112.9  95.4 130.3      2            29362
#>  2026-11         29352     70.6  56.7  84.4      1            29420
#>  expected_per_1000 actual_per_1000
#>                0.8             0.6
#>                1.4             1.4
#>                0.6             0.8
#>                0.8             1.6
#>                1.3             2.2
#>                2.8             5.6
#>                9.6             3.6
#>               16.3             6.7
#>               12.7             2.1
#>                7.0             0.4
#>                3.8             0.1
#>                2.4             0.0
#> months with actuals: 12; expected 1,567 vs actual 612 (+156%); mean abs. monthly error 1269%; band: Poisson count band, expected +/- 1.645 sqrt(expected)
plot(bt_h, per_1000 = TRUE)
```

![](fieldRel_files/figure-html/heater-2.png)

``` r

compare_fits(fit_weibull(heater_intervals, by = "supplier"))      # random suppliers: no difference, and the tests say so
#> <fit comparison> by supplier, reference S1; 90% bounds on the ratios
#>  group beta  eta eta_ratio eta_lower eta_upper b10 b10_ratio b10_lower
#>     S1 1.34 4970     1.000     0.891     1.120 922     1.000     0.946
#>     S2 1.40 4280     0.861     0.764     0.971 860     0.932     0.879
#>     S3 1.43 4610     0.927     0.811     1.060 955     1.030     0.971
#>  b10_upper n_fail
#>      1.060    994
#>      0.988    729
#>      1.100    526
#>                                       test chisq df      p
#>         same beta and eta (one population) 10.20  4 0.0372
#>  same beta, different eta (parallel lines)  2.84  2 0.2410
#> pooled fit: beta 1.378, eta 4,657
```

## 8. Make your own data

``` r

sim <- simulate_fleet(3000, beta = 1.5, eta = 2500, asof = "2026-06-30", seasonality = scenario_truth$camera$seasonality,
                      factors = list(supplier = list(levels = c("A", "B"), eta_mult = c(1, 0.7))), seed = 1)
iv_sim <- build_intervals(sim$claims, sim$fleet, asof = "2026-06-30", verbose = FALSE)
fit_weibull(iv_sim, by = "supplier")
#> <2 Weibull fits by supplier>
#>  supplier group     beta beta_lower beta_upper      eta eta_lower eta_upper
#>         A     A 1.439260   1.299613   1.593912 2587.267  2208.498  3030.998
#>         B     B 1.251249   1.155434   1.355009 2083.924  1846.998  2351.242
#>       b10 n_fail n_susp
#>  541.7469    184   1498
#>  344.9883    306   1497
```

Every packaged dataset was made this way; `scenario_truth` holds the
parameters, so each method can be checked against what generated the
data.
