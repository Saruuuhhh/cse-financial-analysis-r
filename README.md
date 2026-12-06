# Colombo Stock Exchange: Financial Statement Analysis in R

A three-year (2022–2024) ratio and profitability analysis of the **Colombo Stock Exchange group**. The figures are transcribed from its audited annual reports and checked against **24 accounting identities**. Alongside it is a small, tested **valuation toolkit** in R: bond pricing, a two-stage dividend discount model, and risk/return statistics.

**Main finding:** CSE's revenue rose 31% in 2024, yet profit fell 32%. Since 2023, **running the exchange has cost more than it earns**. Profit comes from interest on its ~Rs 7 bn investment pool, and that return fell sharply as Sri Lankan interest rates came down.

![Profit sources](figures/profit_sources.png)

## Results (group, Rs million)

| | 2022 | 2023 | 2024 |
|---|---:|---:|---:|
| Revenue | 1,639 | 1,128 | 1,477 |
| Operating result before finance income | **+517** | **−279** | **−152** |
| Net finance income | 856 | 1,211 | 802 |
| Profit after tax | 1,002 | 669 | 455 |
| Net profit margin | 61.1% | 59.3% | 30.8% |
| Cost-to-income | 71% | 123% | 109% |
| Finance income as % of profit before tax | 62% | 130% | 123% |
| Return on equity | 16.7% | 10.1% | 6.4% |
| Current ratio (reported) | 4.74 | 7.37 | 4.40 |
| Current ratio excl. brokers' deposits | 6.50 | 10.14 | 8.42 |

All ratios: [`results/ratios.csv`](results/ratios.csv).

**What the numbers say**
- **Fee income follows market activity, but costs don't.** Revenue fell 31% in 2023 and recovered in 2024. Costs, however, rose every year: staff costs grew 13% in 2023 and 34% in 2024. So operations stayed loss-making even when revenue recovered.
- **Profit depends on interest rates.** The return on cash and investments went from 14.1% to 19.2% to 10.9%. In 2024 a bigger pool (Rs 7.4 bn) earned Rs 409 Mn less than in 2023. That one line cost more than the whole revenue gain.
- **Liquidity did not really weaken.** The current ratio fell from 7.37 to 4.40 because brokers' deposits, which is money held for members, rose by Rs 538 Mn while cash rose by Rs 533 Mn. Excluding those deposits, the ratio is 8.4.
- **The fall in fixed-asset turnover comes from a lease, not idle investment.** PP&E jumped by Rs 267 Mn in the same year lease liabilities rose from Rs 112 Mn to Rs 373 Mn: a new right-of-use asset.

| Profit bridge 2023 → 2024 | Investment return |
|---|---|
| ![](figures/profit_bridge_2023_2024.png) | ![](figures/investment_return.png) |

![Liquidity](figures/liquidity.png)

## How it works

```
data/cse_group_financials.csv   line items transcribed from the annual reports (page refs in data/SOURCES.md)
R/financials.R                  load + 24 identity checks (P&L sums to PBT, PBT - tax = profit,
                                every balance-sheet subtotal, assets = equity + liabilities, per year)
R/ratios.R                      profitability, liquidity, efficiency, structure + profit bridge
R/valuation.R                   bond_price(), ddm_two_stage(), historical / scenario risk-return
analysis.R                      runs the checks (stops on any failure), writes results/ and figures/
tests/run_tests.R               11 tests, base R only
```

```bash
Rscript analysis.R          # needs dplyr, tidyr, readr, ggplot2, scales
Rscript tests/run_tests.R
```

The checks caught the kind of slip that hand-copied financial data invites. The tests also include one that changes a single payable by Rs 1,000 and confirms the build fails.

## What I fixed compared with the original group report

This began as a group ratio-analysis assignment. Rebuilding it from the source documents showed that the original was wrong in ways that matter:

| Original report | Problem | Now |
|---|---|---|
| Titled "Financial Ratio Analysis of **John Keells Holdings PLC**" | every figure came from the **Colombo Stock Exchange's** annual reports. JKH's revenue is hundreds of times larger and its year ends in March. | analysis named for the company the numbers belong to |
| Quick ratio = (current assets − **PP&E**) / current liabilities | PP&E is not a current asset | (current assets − inventories) / current liabilities |
| "Gross profit margin (est.)" = (revenue − opex) / revenue, ~39% and ~45% | not a gross margin, and the real figure is negative: operating costs exceed revenue | cost-to-income and core operating margin, computed from the statements |
| Net margin fall blamed on "rising costs or tax" | the biggest driver was Rs 409 Mn less finance income | line-by-line profit bridge |
| "Liquidity is deteriorating" | driven by brokers' deposits held against matching cash | ratio shown with and without them |
| Two years, numbers typed into a Word table | no way to check them | three years, 24 automated identity checks |

## Valuation toolkit

These functions are generalised from my individual valuation exercises:

| | |
|---|---|
| `bond_price(5000, .07, .09, 10)` | 2,246.18 PV of coupons + 2,112.05 PV of face value = **4,358.23** |
| `ddm_two_stage(3.50, .12, 4, .05, .14)` | 12% growth for 4 years, then 5%: terminal value 64.25, **fair value 51.44** |
| `scenario_risk_return(c(.25,.12,.05), c(.25,.5,.25))` | expected return 13.5%, sd 7.2% |

Tests also check that the two-stage model equals the Gordon growth model when both growth rates are equal, and that a bond prices at par when its coupon equals its yield.

## Stack
R · dplyr · tidyr · ggplot2 · financial statement analysis · ratio analysis · DCF / dividend discount model · bond valuation

---
*Source: Colombo Stock Exchange Annual Reports 2023 and 2024 (group financial statements, audited). The original ratio analysis was a group project with Hafsha and Haq.*
