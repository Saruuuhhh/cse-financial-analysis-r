# Base-R tests (no extra packages):  Rscript tests/run_tests.R
suppressWarnings(suppressPackageStartupMessages({
  source("R/financials.R")
  source("R/ratios.R")
  source("R/valuation.R")
}))

passed <- 0
test <- function(name, expr) {
  ok <- tryCatch(isTRUE(expr), error = function(e) FALSE)
  cat(if (ok) "PASS" else "FAIL", name, "\n")
  if (!ok) quit(status = 1)
  passed <<- passed + 1
}
near <- function(a, b, tol = 0.01) abs(a - b) < tol

fin <- load_financials()
r <- compute_ratios(fin)

test("transcribed statements satisfy all 24 accounting identities", all(check_financials(fin)$passes))

test("a typo in one line item is caught", {
  bad <- fin
  bad$other_payables[2] <- bad$other_payables[2] + 1000
  !all(check_financials(bad)$passes)
})

test("profit bridge starts and ends at reported profit, steps add up", {
  b <- profit_bridge(fin, 2023, 2024)
  near(b$change[1] + sum(b$change[2:(nrow(b) - 1)]), b$change[nrow(b)])
})

test("quick ratio removes inventory only (not PP&E)", {
  y <- r[r$year == 2024, ]
  near(y$quick_ratio, (y$total_current_assets - y$inventories) / y$total_current_liabilities, 1e-9)
})

test("core operating result + finance income = profit before tax", {
  all(abs(r$core_operating_result + r$net_finance_income - r$profit_before_tax) < 1)
})

test("bond: 5,000 face, 7% coupon, 9% yield, 10 years = 4,358.23", {
  b <- bond_price(5000, 0.07, 0.09, 10)
  near(b[["pv_coupons"]], 2246.18) && near(b[["pv_face"]], 2112.05) && near(b[["price"]], 4358.23)
})

test("bond priced at par when coupon rate = yield", near(bond_price(1000, 0.08, 0.08, 7, freq = 2)[["price"]], 1000, 1e-6))

test("two-stage DDM equals Gordon growth when both growth rates are equal", {
  near(ddm_two_stage(2, 0.05, 6, 0.05, 0.11)$fair_value, 2 * 1.05 / (0.11 - 0.05), 1e-6)
})

test("two-stage DDM coursework case: D0 3.50, 12% for 4 years, then 5%, r 14%", {
  v <- ddm_two_stage(3.50, 0.12, 4, 0.05, 0.14)
  near(v$dividends[4], 5.5073) && near(v$terminal_value, 64.25) && near(v$fair_value, 51.44)
})

test("DDM refuses r <= g", inherits(tryCatch(ddm_two_stage(1, .1, 3, .12, .1), error = identity), "error"))

test("scenario expected return and sd", {
  s <- scenario_risk_return(c(.25, .12, .05), c(.25, .5, .25))
  near(s[["expected"]], .135, 1e-9) && near(s[["variance"]], 0.005225, 1e-9) && near(s[["sd"]], 0.0723, 1e-4)
})

cat(passed, "tests passed\n")
