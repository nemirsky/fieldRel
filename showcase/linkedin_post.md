# LinkedIn post drafts for fieldRel

Three lengths. Replace `nemirsky` with your GitHub user name and attach one image: the Nevada chart
(`man/figures/README-nevada.png`) is the strongest single picture; the two-panel map + backtest works as a
second image or a carousel. Keep the employer, programme and supplier names out unless you have clearance;
the drafts below don't need them.

---

## Short (hook + link)

63,272 warranty rows. 93 % of them say only "this part hasn't failed yet."

Throw those rows away and the part looks seven times worse than it is. Most spreadsheets throw them away.

For my graduate reliability course I wrote an R package that doesn't: fieldRel turns raw warranty claims and a vehicle roster into one row per part, a Nevada chart, a censored Weibull fit, a seasonal returns forecast and a backtest — in about nine lines. The same steps the long way run sixty-odd lines of base R and survival, and stop exactly where the interesting questions start.

It's open source (MIT), pure R, 600 tests, estimators checked against the survival package. Code, docs and a worked case study: https://github.com/nemirsky/fieldRel

#reliability #warranty #rstats #weibull #qualityengineering #opensource

---

## Medium (the story)

The heater that only fails in summer.

A high-voltage cabin heater in a fleet of 58,840 electric delivery vans failed almost only between June and September, almost only in humid places, and at a rate that rose as the fleet aged. The warranty data could say all of that — but only if you treat the 55,000 heaters that haven't failed as evidence rather than as missing rows.

That was my final project for a graduate reliability course, and along the way I built the tool I wished existed: fieldRel, an R package that takes you from raw claims + roster to one row per part (with the cascade for replacement parts and a QA block), to a Nevada chart that tells you whether the pattern is age, calendar or cohort, to a Weibull fit that respects censoring, to a month-by-month forecast with seasonality and renewals — and then a backtest that freezes the model in the past and asks whether it would have been right.

What the data showed, in one or two calls each:
• β ≈ 1.4 everywhere — one mechanism, same shape in every climate zone
• a characteristic life ten times shorter in the humid tropics than on the Pacific coast; the hot desert fails least — humidity, not heat
• 73 % of claims in four months of the year; the Nevada chart lights up in columns, not diagonals
• a model frozen in August 2025 forecast 2,499 claims for summer 2026; 730 arrived — a redesign, measured in the field, 71 % below the counterfactual
• a plain u-chart would have flagged the problem three years before the fix that held

The long way — base R, survival, ggplot2 — takes sixty-odd lines just to get to the fit and stops there. The package makes the questions after the fit a line each. 48 functions, every one with a runnable example, 600-odd tests, estimators cross-checked against survival, MIT licensed, pure R.

Repo, docs, a side-by-side "with and without" notebook and a teaching lab: https://github.com/nemirsky/fieldRel
Citable: https://doi.org/10.5281/zenodo.25435723

I'd love feedback from anyone who does warranty or field-reliability work — what would you need it to do next?

#reliability #warranty #rstats #weibull #qualityengineering #datascience #opensource

---

## Long (for an article or the GitHub Discussions post)

Why I wrote an R package for a class project

Every warranty analysis I have ever seen starts the same way: someone exports claims from the warranty system, joins a vehicle list, and builds — by hand, in a notebook nobody else can run — a table with one row per part that says when it started running and when it stopped. Then a Weibull gets fitted, usually to the failures only, because that's what the spreadsheet template does. Then the question nobody can answer is asked: is it the season or the age? Did the fix work? How many next summer?

For my final project in a graduate reliability course, I had a real question of that shape — a cabin heater in a fleet of 58,840 electric delivery vans that failed in summer waves, each larger than the last, until a redesign — and no R package that covered the workflow end to end. survival fits censored models beautifully but knows nothing about claims and rosters; WeibullR draws probability plots; the Nevada chart, the conditional forecast with seasonality and renewals, and the backtest existed in commercial tools and in the Kalbfleisch–Lawless–Robinson / Meeker–Escobar literature, but not in one open-source place.

So I built fieldRel, with a lot of iteration and help from Anthropic's Claude. It does five jobs:

1. build_intervals(claims, fleet, asof): the cascade — original part from in-service to first claim, each replacement from the previous repair's completion to the next claim, the last one censored at the pull date — with cancelled tickets, duplicate tickets (14-day rule), missing completion dates and a QA block that tells you what it did.
2. nevada_chart(): cohorts × calendar periods with exposure and margins, and chart_signature(), which decomposes the variation into age, calendar and cohort so you don't have to argue about what the heat map shows.
3. fit_weibull(): maximum likelihood with exact, right-, left- and interval-censored data, by any factor, with Fisher and likelihood-ratio bounds, grouped comparisons and a Bayesian variant for programmes with few failures; plus Kaplan–Meier, median ranks and rank regression for the by-hand view.
4. forecast_returns(): the conditional forecast for the surviving fleet with seasonality, deliveries, renewals, warranty limits and Monte-Carlo bands — and backtest_forecast(), which freezes the data at a past date and compares.
5. mcf() for repeat claims, explain() and glossary() for the words, field_report() for a one-command HTML report and field_app() for a Shiny explorer.

The discipline I'm proudest of is the validation: every estimator with an independent implementation is checked against it (survreg, survfit, the textbook rank formulas, a closed-form and a brute-force forecast), the package simulates fleets with known truth and recovers it, and R CMD check is clean on three platforms.

And the result on the real question: β ≈ 1.4 in every climate zone (one mechanism), a characteristic life an order of magnitude shorter in the humid tropics than on the Pacific coast while the hot desert fails least (humidity, not heat), 73 % of claims in four months, and a model frozen in August 2025 that forecast 2,499 claims for the summer of 2026 against 730 that arrived after the redesign. A plain u-chart would have flagged the problem in June 2023.

The package is MIT licensed and on GitHub with a documentation site, three vignettes, a "with and without" notebook that runs the same analysis in sixty lines of base R and in nine lines of fieldRel, and a ten-exercise lab. If you do warranty or field-reliability work, I'd like to hear what it is missing.

https://github.com/nemirsky/fieldRel
