# Copyright (c) 2026 Esad Kopru. Apache License 2.0 (LICENSE-CODE): copies must keep this notice and the NOTICE file,
# which says how to cite this work. https://github.com/efkopru/texas-covid-coverage
# SPDX-License-Identifier: Apache-2.0

# 09_sensitivity.R -- how much do the conclusions depend on the choices made?
#
#   Rscript --vanilla R/09_sensitivity.R [what]      e.g.  S13,S14   or  ages
#
# The selected uptake model is refitted under alternative data choices. For
# each variant the table reports the three predictor associations (hazard ratio
# per standard deviation, 95% credible interval) and the variance components.
# Recorded coverage, which needs no model, is also worked out with the
# population of each date instead of that of 1 July 2021.
#
# [what] is an optional comma-separated list of
#   S0-S14    variants, one refit each
#   periods   associations that may differ between three periods
#   ages      the model fitted to one age band at a time
# With no argument everything is fitted. A partial run replaces the rows it
# fitted again and leaves the others as they were. "tables" fits nothing and
# only rebuilds the last three tables below, which every run rebuilds.
#
# Outputs (outputs/tables/)
#   sensitivity.csv                      one row per variant
#   period_specific_associations.csv     associations by period
#   age_association_checks.csv           associations with population density added, and by age band
#   population_density_county.csv        the density of every county, as used in S14
#   coverage_population_date.csv         recorded coverage over the population of July 2021 and of each date
#   coverage_population_date_county.csv  the same for every county on the last date

source("R/_common.R")
source("R/_models.R")
options(width = 220, scipen = 999)
M <- FINAL_MODEL
W <- build_graph()
flags <- fread(file.path(DIR_DERIVED, "county_flags.csv"), colClasses = list(character = "fips"))

args <- commandArgs(trailingOnly = TRUE)
VARIANTS <- paste0("S", 0:14)
partial <- length(args) > 0
todo <- if (partial) setdiff(strsplit(args[1], ",")[[1]], "tables") else c(VARIANTS, "periods", "ages")
stopifnot(all(todo %in% c(VARIANTS, "periods", "ages")))
# Write a table. A partial run keeps the rows it did not fit again. `id` names
# the column that says which fit a row comes from, `order_of` their order.
store <- function(new, file, id, order_of) {
  f <- file.path(DIR_TAB, file)
  if (partial && file.exists(f)) { old <- fread(f); new <- rbind(old[!old[[id]] %in% new[[id]]], new) }
  new <- new[order(match(new[[id]], order_of))]
  fwrite(new, f)
  new
}

summarise_fit <- function(r, d, y, id, what) {
  fx <- fixed_table(r); hy <- hyper_table(r)
  g <- function(tm, col) exp(fx[fx$term == tm, ][[col]])
  h <- function(par, col = "median") { v <- hy[hy$parameter == par, ][[col]]; if (length(v)) v else NA_real_ }
  data.table(variant = id, description = what,
             counties = uniqueN(d$fips[!is.na(y)]), county_intervals = sum(!is.na(y)),
             hr_age = g("z_age", "median"), hr_age_lo = g("z_age", "q025"), hr_age_hi = g("z_age", "q975"),
             hr_income = g("z_income", "median"), hr_income_lo = g("z_income", "q025"), hr_income_hi = g("z_income", "q975"),
             hr_cases = g("z_cases", "median"), hr_cases_lo = g("z_cases", "q025"), hr_cases_hi = g("z_cases", "q975"),
             sd_county = h("SD of cid"), phi_spatial = h("Phi for cid"),
             sd_trajectory = h("SD of tid2"), sd_county_interval = h("SD of oid"),
             seconds = as.numeric(r$cpu.used[["Total"]]))
}
coefs <- list()                                          # coefficients of each fit made in this run
run <- function(id, what, d, y = d$y_model, ...) {
  if (!id %in% todo) return(NULL)
  msg("Variant %s: %s", id, what)
  r <- tryCatch(fit_model(d, M, W, y = y, compute_scores = FALSE, ...), error = function(e) e)
  if (inherits(r, "error")) { msg("  variant %s failed: %s", id, conditionMessage(r)); return(NULL) }
  coefs[[id]] <<- fixed_table(r)
  s <- summarise_fit(r, d, y, id, what)
  print(s[, .(variant, counties, county_intervals, hr_age = round(hr_age, 3), hr_income = round(hr_income, 3),
              hr_cases = round(hr_cases, 3), sd_county = round(sd_county, 3), phi_spatial = round(phi_spatial, 2))])
  s
}
# Recompute which rows can enter the likelihood for a changed denominator. `pop`
# is the population at the start of an interval and `pop_end` at its end; they
# differ only when the population follows the calendar (S13).
usable_y <- function(d, pop, county_rule = TRUE, pop_end = pop) {
  at_risk <- pop - d$cum_start
  cov_s <- 100 * d$cum_start / pop
  mx <- tapply(100 * d$cum_end / pop_end, d$fips, max)    # highest recorded coverage per county
  bad_county <- if (county_rule) d$fips %in% names(mx)[mx > COUNTY_MAX_COVERAGE] else rep(FALSE, nrow(d))
  ok <- !bad_county & cov_s < COVERAGE_CEILING & d$y <= at_risk
  list(at_risk = at_risk, y = ifelse(ok, pmax(d$y, 0L), NA_integer_))
}

d <- load_panel("panel.csv")
res <- list()
res[["S0"]] <- run("S0", "Main analysis", d)

d1 <- load_panel("panel_early.csv")
res[["S1"]] <- run("S1", "Adds the interval 23 April - 24 May 2021 (before county re-assignments had settled)", d1)

d2 <- load_panel("panel_fine.csv")
res[["S2"]] <- run("S2", "Keeps every near-monthly edition after May 2022 (18 intervals instead of 12)", d2)

d3 <- copy(d); u <- usable_y(d3, d3$dshs_pop16); d3[, at_risk := u$at_risk]
res[["S3"]] <- run("S3", "Denominator: the 2019 Census estimate of residents aged 16+ printed in the DSHS workbook", d3, u$y)

d4 <- copy(d); u <- usable_y(d4, d4$pop16, county_rule = FALSE)
res[["S4"]] <- run("S4", "Keeps the 16 flagged counties until their recorded coverage reaches 95%", d4, u$y)

d5 <- copy(d); d5[, z_cases := z_cases_confirmed]
res[["S5"]] <- run("S5", "Case rate from confirmed cases only (probable cases left out)", d5)

d6 <- copy(d); d6[, z_age := z_age_acs]
res[["S6"]] <- run("S6", "Age composition from the ACS 2019-2023 instead of the population estimates", d6)

res[["S7"]] <- run("S7", "Drops the county-intervals where a fall in the recorded count was set to zero", d,
                   ifelse(d$y_floored, NA_integer_, d$y_model))

d8 <- copy(d); d8[, at_risk := pop16]
res[["S8"]] <- run("S8", "Rate per adult resident instead of per adult not yet vaccinated", d8)

ed <- fread(file.path(DIR_DERIVED, "tx_adjacency_edges.csv"), colClasses = "character")
near <- unique(ed[fips %in% flags[excl_county == TRUE, fips], nb_fips])
res[["S9"]] <- run("S9", sprintf("Also leaves out the %d kept counties that border a flagged county",
                                 length(setdiff(near, flags[excl_county == TRUE, fips]))), d,
                   ifelse(d$fips %in% near, NA_integer_, d$y_model))

res[["S10"]] <- run("S10", "Ends on 30 May 2022 (drops the two half-year intervals)", d, ifelse(d$k > 10, NA_integer_, d$y_model))

res[["S11"]] <- run("S11", "Leaves out counties with fewer than 1,000 adults", d, ifelse(d$pop16 < 1000, NA_integer_, d$y_model))

# The approximation itself: R-INLA's older "classic" mode with the simplified
# Laplace strategy, instead of the default compact mode.
res[["S12"]] <- run("S12", "Same data, R-INLA classic mode with simplified Laplace approximation", d,
                    inla_mode = "classic", control_inla = list(strategy = "simplified.laplace"))

# Population of each date: the Census Bureau's estimates for 1 July of each
# year, with a straight line between them, on the last day an edition covers.
py <- fread(file.path(DIR_DERIVED, "pop_county_year.csv"), colClasses = list(character = "fips"))
pop16_when <- function(fips, as_of) {
  v <- numeric(length(fips))
  for (a in as.character(unique(as_of))) {
    day <- as.Date(a) - 1
    y <- as.integer(format(day, "%Y")); if (day < as.Date(sprintf("%d-07-01", y))) y <- y - 1L
    j0 <- as.Date(sprintf("%d-07-01", y)); j1 <- as.Date(sprintf("%d-07-01", y + 1L))
    p0 <- py[year == y, setNames(pop16, fips)]; p1 <- py[year == y + 1L, setNames(pop16, fips)]
    i <- which(as.character(as_of) == a); f <- fips[i]
    v[i] <- p0[f] + as.numeric(day - j0) / as.numeric(j1 - j0) * (p1[f] - p0[f])
  }
  stopifnot(!anyNA(v))
  v
}
d13 <- copy(d)
u <- usable_y(d13, round(pop16_when(d$fips, d$start_asof)), pop_end = pop16_when(d$fips, d$end_asof)); d13[, at_risk := u$at_risk]
res[["S13"]] <- run("S13", "Population at the start of each interval instead of that of 1 July 2021", d13, u$y)

# Population density: residents per square kilometre of land on 1 July 2021 (log scale, standardised over the 254 counties)
g <- sf::st_read(file.path(DIR_DERIVED, "tx_counties.gpkg"), quiet = TRUE)
dn <- merge(unique(d[, .(fips, pop_total, excl_county, z_age)]), data.table(fips = g$fips, km2 = as.numeric(g$ALAND) / 1e6), by = "fips")
dn[, log_density := log(pop_total / km2)]
dn[, z_density := (log_density - mean(log_density)) / sd(log_density)]
d14 <- copy(d); d14[, z_density := dn$z_density[match(fips, dn$fips)]]
res[["S14"]] <- run("S14", "Adds population density (residents per square kilometre, log) as a fourth predictor", d14,
                    covars = c("z_age", "z_income", "z_cases", "z_density"))

# ---------------------------------------------------------------------------
# Do the predictor associations change over the study? Same model, with each
# predictor's coefficient allowed to differ between three periods.
# ---------------------------------------------------------------------------
if ("periods" %in% todo) {
  periods <- list(P1 = 1:4, P2 = 5:9, P3 = 10:12)
  dp <- copy(d)
  pv <- character()
  for (p in names(periods)) for (v in c("z_age", "z_income", "z_cases")) {
    nm <- paste0(v, "_", p)
    set(dp, j = nm, value = ifelse(dp$k %in% periods[[p]], dp[[v]], 0))
    pv <- c(pv, nm)
  }
  msg("Period-specific associations")
  rp <- fit_model(dp, M, W, covars = pv, compute_scores = FALSE)
  iv <- unique(d[, .(k, data_from, data_to)])
  pt <- fixed_table(rp)[term %in% pv]
  pt[, `:=`(period = sub(".*_", "", term), predictor = sub("_P[0-9]$", "", term))]
  pt[, period_label := sapply(period, function(p) sprintf("%s to %s", format(min(iv[k %in% periods[[p]], data_from]), "%d %b %Y"),
                                                         format(max(iv[k %in% periods[[p]], data_to]), "%d %b %Y")))]
  pt <- pt[, .(period, period_label, predictor, hazard_ratio = exp(median), lo = exp(q025), hi = exp(q975))]
  fwrite(pt, file.path(DIR_TAB, "period_specific_associations.csv"))
  print(pt)
}

# ---------------------------------------------------------------------------
# Two checks on the association with age composition. (1) Is it about rural
# counties? Variant S14 above. (2) Is it about the ages of the adults who were
# left to vaccinate? The same model fitted to one age band at a time: first
# doses, and residents not yet vaccinated, of that band only.
# ---------------------------------------------------------------------------
checks <- list()
check_rows <- function(id, what, fx, counties, rows, cov0, cov1)
  fx[term != "(Intercept)", .(check = id, description = what, counties = counties, county_intervals = rows,
                              pooled_coverage_baseline_pct = cov0, pooled_coverage_end_pct = cov1,
                              predictor = term, hazard_ratio = exp(median), lo = exp(q025), hi = exp(q975))]
pooled <- function(n, pop, k) 100 * sum(n[k]) / sum(pop[k])    # the modelled counties together
kept_first <- !d$excl_county & d$k == 1; kept_last <- !d$excl_county & d$k == max(d$k)
if (!is.null(coefs$S14)) {
  checks$density <- check_rows("density", "All adults, population density added", coefs$S14, res$S14$counties, res$S14$county_intervals,
                               pooled(d$cum_start, d$pop16, kept_first), pooled(d$cum_end, d$pop16, kept_last))
}
if ("ages" %in% todo) {
  ag <- fread(file.path(DIR_DERIVED, "dshs_county_age.csv"), colClasses = list(character = "fips")); ag[, as_of := as.Date(as_of)]
  p21 <- py[year == 2021]
  bands <- list(age_16_49 = list(what = "Residents aged 16-49", groups = "16-49", pop = p21[, setNames(pop16 - pop50, fips)]),
                age_50_64 = list(what = "Residents aged 50-64", groups = "50-64", pop = p21[, setNames(pop50 - pop65, fips)]),
                age_65_up = list(what = "Residents aged 65 and over", groups = c("65-79", "80+"), pop = p21[, setNames(pop65, fips)]))
  for (id in names(bands)) {
    b <- bands[[id]]
    n <- ag[age_group %in% b$groups, .(n = sum(one_dose)), by = .(fips, as_of)]
    count <- function(edition) { want <- data.table(fips = d$fips, as_of = edition); x <- n[want, on = c("fips", "as_of")]$n; x[is.na(x)] <- 0; x }
    z <- copy(d); z[, `:=`(cum_start = count(start_asof), cum_end = count(end_asof))]; z[, y := cum_end - cum_start]
    pb <- unname(b$pop[z$fips])
    # the counties left out of the main analysis stay out; within a band the same two rules apply as to all adults
    u <- usable_y(z, pb); yb <- ifelse(z$excl_county, NA_real_, u$y); z[, at_risk := u$at_risk]
    msg("%s: %d counties, %d county-intervals", b$what, uniqueN(z$fips[!is.na(yb)]), sum(!is.na(yb)))
    r <- fit_model(z, M, W, y = yb, compute_scores = FALSE)
    checks[[id]] <- check_rows(id, b$what, fixed_table(r), uniqueN(z$fips[!is.na(yb)]), sum(!is.na(yb)),
                               pooled(z$cum_start, pb, kept_first), pooled(z$cum_end, pb, kept_last))
    print(checks[[id]][, .(predictor, hazard_ratio = round(hazard_ratio, 3), lo = round(lo, 3), hi = round(hi, 3))])
  }
}
if (length(checks)) {
  ac <- store(rbindlist(checks), "age_association_checks.csv", "check", c("density", "age_16_49", "age_50_64", "age_65_up"))
  print(ac[, .(check, counties, county_intervals, predictor, est = sprintf("%.2f (%.2f-%.2f)", hazard_ratio, lo, hi))])
}
fwrite(merge(unique(d[, .(fips, county)]), dn[, .(fips, excl_county, residents_july2021 = pop_total, land_km2 = km2, residents_per_km2 = pop_total / km2,
                                                  z_density)], by = "fips"), file.path(DIR_TAB, "population_density_county.csv"))
kd <- dn[excl_county == FALSE]
msg("Population density: one standard deviation is %.1f-fold; correlation of its log with the 65+ share over the %d modelled counties: %.2f",
    exp(sd(dn$log_density)), nrow(kd), cor(kd$log_density, kd$z_age))

# ---------------------------------------------------------------------------
# Recorded coverage over the population of each date instead of 1 July 2021
# ---------------------------------------------------------------------------
cv <- fread(file.path(DIR_DERIVED, "coverage_editions.csv"), colClasses = list(character = "fips")); cv[, as_of := as.Date(as_of)]
cv <- merge(cv[as_of %in% GRIDS$main, .(fips, county, as_of, n16, pop16_july2021 = pop16_2021)], flags[, .(fips, excl_county)], by = "fips")
cv[, pop16_date := pop16_when(fips, as_of)]
cv[, `:=`(cov_july2021 = 100 * n16 / pop16_july2021, cov_date = 100 * n16 / pop16_date)]
gap <- function(x) unname(diff(quantile(x, c(0.1, 0.9))))
cd <- cv[, {
  k <- !excl_county
  .(statewide_july2021 = 100 * sum(n16) / sum(pop16_july2021), statewide_date = 100 * sum(n16) / sum(pop16_date),
    modelled_july2021 = 100 * sum(n16[k]) / sum(pop16_july2021[k]), modelled_date = 100 * sum(n16[k]) / sum(pop16_date[k]),
    median_july2021 = median(cov_july2021[k]), median_date = median(cov_date[k]),
    gap_july2021 = gap(cov_july2021[k]), gap_date = gap(cov_date[k]),
    sd_july2021 = sd(cov_july2021[k]), sd_date = sd(cov_date[k]),
    counties_over_100_july2021 = sum(cov_july2021 > 100), counties_over_100_date = sum(cov_date > 100),
    pop16_july2021 = sum(pop16_july2021), pop16_date = sum(pop16_date))
}, keyby = as_of]
cd <- cd[, c(list(data_through = as_of - 1), .SD), by = as_of]
fwrite(cd, file.path(DIR_TAB, "coverage_population_date.csv"))
cat("\nRecorded coverage over the population of July 2021 and of each date:\n")
print(cd[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 2) else x), .SDcols = 2:12])
cc <- cv[as_of == max(as_of)][order(fips), .(fips, county, excl_county, pop16_july2021, pop16_date, pop_change_pct = 100 * (pop16_date / pop16_july2021 - 1),
                                             cov_july2021, cov_date, difference = cov_date - cov_july2021)]
fwrite(cc, file.path(DIR_TAB, "coverage_population_date_county.csv"))
print(cc[excl_county == FALSE][order(difference)][c(1:6, .N - 1:0), .(county, pop_change_pct = round(pop_change_pct, 1), cov_july2021 = round(cov_july2021, 1),
                                                                     cov_date = round(cov_date, 1), difference = round(difference, 1))])

if (length(res)) {
  out <- store(rbindlist(res), "sensitivity.csv", "variant", VARIANTS)
  print(out[, .(variant, counties, county_intervals,
                age = sprintf("%.2f (%.2f-%.2f)", hr_age, hr_age_lo, hr_age_hi),
                income = sprintf("%.2f (%.2f-%.2f)", hr_income, hr_income_lo, hr_income_hi),
                cases = sprintf("%.2f (%.2f-%.2f)", hr_cases, hr_cases_lo, hr_cases_hi),
                sd_county = round(sd_county, 2), phi = round(phi_spatial, 2), sd_traj = round(sd_trajectory, 2),
                sd_ci = round(sd_county_interval, 2))])
}
msg("Done.")
