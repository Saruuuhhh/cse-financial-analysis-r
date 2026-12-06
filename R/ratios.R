# Financial ratios for the Colombo Stock Exchange group.
# Uses closing balances, so every year (2022-2024) is computed the same way.

suppressPackageStartupMessages(library(dplyr))

#' Costs are stored as negatives; returns them as positive amounts.
operating_costs <- function(f) {
  -(f$staff_cost + f$depreciation_amortisation + f$other_operating_expenses)
}

compute_ratios <- function(f) {
  f |>
    mutate(
      total_income = revenue + other_income,
      operating_costs = operating_costs(pick(everything())),
      # result of running the exchange, before the return on its investment portfolio
      core_operating_result = total_income - operating_costs + impairment_credit_losses,
      investment_portfolio = financial_investments_amortised_cost_noncurrent + other_investments_noncurrent +
        financial_assets_fvtpl + financial_investments_amortised_cost_current + other_investments_current +
        cash_and_cash_equivalents,

      # growth
      revenue_growth = revenue / lag(revenue) - 1,
      profit_growth = profit_for_year / lag(profit_for_year) - 1,

      # profitability
      net_profit_margin = profit_for_year / revenue,
      core_operating_margin = core_operating_result / revenue,
      cost_to_income = operating_costs / total_income,
      finance_income_share_of_pbt = net_finance_income / profit_before_tax,
      yield_on_investments = net_finance_income / investment_portfolio,
      return_on_assets = profit_for_year / total_assets,
      return_on_equity = profit_for_year / total_equity,
      effective_tax_rate = -income_tax / profit_before_tax,

      # liquidity
      current_ratio = total_current_assets / total_current_liabilities,
      quick_ratio = (total_current_assets - inventories) / total_current_liabilities,
      # brokers' deposits are member money held against an equal amount of cash:
      # take them out of both sides to see the exchange's own liquidity
      current_ratio_ex_broker_deposits = (total_current_assets - brokers_deposits_current) /
        (total_current_liabilities - brokers_deposits_current),

      # efficiency and structure
      asset_turnover = revenue / total_assets,
      fixed_asset_turnover = revenue / property_plant_equipment,
      equity_to_assets = total_equity / total_assets,
      lease_liabilities = lease_liabilities_noncurrent + lease_liabilities_current,
      free_cash_flow = operating_cash_flow + capex
    )
}

#' Explains the change in profit between two years, line by line (after-tax profit, rupees).
profit_bridge <- function(f, from, to) {
  a <- f[f$year == from, ]
  b <- f[f$year == to, ]
  items <- c(revenue = "Revenue", other_income = "Other income", staff_cost = "Staff cost",
             depreciation_amortisation = "Depreciation & amortisation",
             other_operating_expenses = "Other operating expenses",
             impairment_credit_losses = "Impairment", net_finance_income = "Net finance income",
             income_tax = "Income tax")
  steps <- tibble(item = unname(items), change = vapply(names(items), \(i) b[[i]] - a[[i]], numeric(1)))
  bind_rows(tibble(item = paste("Profit", from), change = a$profit_for_year),
            steps,
            tibble(item = paste("Profit", to), change = b$profit_for_year))
}
