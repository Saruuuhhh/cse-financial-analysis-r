# Load the transcribed statements and check that every subtotal adds up.

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
})

#' One row per year, one column per line item (Sri Lankan rupees).
load_financials <- function(path = "data/cse_group_financials.csv") {
  read_csv(path, show_col_types = FALSE) |>
    pivot_longer(starts_with("y"), names_to = "year", values_to = "value",
                 names_transform = list(year = ~ as.integer(sub("y", "", .x)))) |>
    select(-statement) |>
    pivot_wider(names_from = item, values_from = value) |>
    arrange(year)
}

#' Accounting identities the transcription must satisfy. Returns one row per check and year.
check_financials <- function(f) {
  near <- function(a, b) abs(a - b) <= 1   # rupee rounding
  with(f, tibble(
    year = year,
    pnl_sums_to_profit_before_tax = near(revenue + other_income + staff_cost + depreciation_amortisation +
                               other_operating_expenses + impairment_credit_losses + net_finance_income,
                             profit_before_tax),
    pbt_less_tax_equals_profit = near(profit_before_tax + income_tax, profit_for_year),
    non_current_assets_sum = near(property_plant_equipment + intangible_assets + capital_work_in_progress +
                                financial_investments_amortised_cost_noncurrent + other_investments_noncurrent +
                                investment_in_lfsb + registrar_business_acquisition + settlement_guarantee_fund,
                              total_non_current_assets),
    current_assets_sum = near(inventories + trade_and_other_receivables + financial_assets_fvtpl +
                            financial_investments_amortised_cost_current + other_investments_current +
                            cash_and_cash_equivalents, total_current_assets),
    total_assets_sum = near(total_non_current_assets + total_current_assets, total_assets),
    non_current_liabilities_sum = near(brokers_deposits_noncurrent + deferred_grants + employee_benefits +
                                     lease_liabilities_noncurrent + deferred_tax_liabilities,
                                   total_non_current_liabilities),
    current_liabilities_sum = near(brokers_deposits_current + other_payables + tax_liability +
                                 lease_liabilities_current, total_current_liabilities),
    balance_sheet_balances = near(total_equity + total_non_current_liabilities + total_current_liabilities,
                                  total_assets)
  )) |>
    pivot_longer(-year, names_to = "check", values_to = "passes")
}
