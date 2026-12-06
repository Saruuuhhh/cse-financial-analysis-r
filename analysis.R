# Colombo Stock Exchange (group): 3-year financial analysis, 2022-2024.
# Run from the repo root:  Rscript analysis.R

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(ggplot2)
  library(scales)
})
source("R/financials.R")
source("R/ratios.R")

dir.create("results", showWarnings = FALSE)
dir.create("figures", showWarnings = FALSE)

fin <- load_financials()

# 1. the transcription must satisfy every accounting identity
checks <- check_financials(fin)
write_csv(checks, "results/transcription_checks.csv")
if (!all(checks$passes)) stop("transcription check failed:\n", paste(capture.output(print(filter(checks, !passes))), collapse = "\n"))
message(sprintf("transcription checks: %d of %d pass", sum(checks$passes), nrow(checks)))

# 2. ratios
r <- compute_ratios(fin)
ratio_cols <- c("revenue_growth", "profit_growth", "net_profit_margin", "core_operating_margin", "cost_to_income",
                "finance_income_share_of_pbt", "yield_on_investments", "return_on_assets", "return_on_equity",
                "effective_tax_rate", "current_ratio", "quick_ratio", "current_ratio_ex_broker_deposits",
                "asset_turnover", "fixed_asset_turnover", "equity_to_assets")
ratios <- r |> select(year, all_of(ratio_cols)) |>
  pivot_longer(-year, names_to = "ratio") |>
  pivot_wider(names_from = year, values_from = value) |>
  mutate(across(where(is.numeric), \(x) round(x, 3)))
write_csv(ratios, "results/ratios.csv")

amounts <- r |> transmute(year, revenue, total_income, operating_costs, core_operating_result, net_finance_income,
                          profit_before_tax, profit_for_year, investment_portfolio, brokers_deposits_current,
                          lease_liabilities, operating_cash_flow, free_cash_flow) |>
  mutate(across(-year, \(x) round(x / 1e6, 1)))
write_csv(amounts, "results/key_amounts_lkr_mn.csv")

bridge <- profit_bridge(fin, 2023, 2024)
write_csv(mutate(bridge, change_lkr_mn = round(change / 1e6, 1), .keep = "unused"), "results/profit_bridge_2023_2024.csv")

print(as.data.frame(ratios), row.names = FALSE)
print(as.data.frame(amounts), row.names = FALSE)

# 3. figures
theme_set(theme_minimal(base_size = 12) +
            theme(panel.grid.minor = element_blank(), plot.title = element_text(face = "bold"),
                  plot.title.position = "plot"))
BLUE <- "#2a7de1"; RED <- "#d64545"; GREY <- "#9aa3ad"
mn <- \(x) x / 1e6

# 3a. where profit comes from
src <- r |> transmute(year = factor(year),
                      `Running the exchange (revenue + other income - costs)` = mn(core_operating_result),
                      `Net finance income (return on investments)` = mn(net_finance_income)) |>
  pivot_longer(-year, names_to = "source", values_to = "amount")
p1 <- ggplot(src, aes(year, amount, fill = source)) +
  geom_col(width = .6) +
  geom_hline(yintercept = 0, linewidth = .4) +
  geom_point(data = r, aes(factor(year), mn(profit_before_tax)), inherit.aes = FALSE, size = 3) +
  geom_text(data = r, aes(factor(year), mn(profit_before_tax), label = paste0("PBT ", comma(mn(profit_before_tax), 1))),
            inherit.aes = FALSE, vjust = -1, size = 3.6) +
  scale_fill_manual(values = c(BLUE, RED)) +
  scale_y_continuous(labels = comma, expand = expansion(mult = c(.05, .12))) +
  labs(title = "Since 2023 the exchange's operations run at a loss; interest income carries the profit",
       subtitle = "Colombo Stock Exchange group, Rs million. Dot = profit before tax",
       x = NULL, y = "Rs million", fill = NULL) +
  theme(legend.position = "top", legend.direction = "vertical")
ggsave("figures/profit_sources.png", p1, width = 8.5, height = 5.5, dpi = 150, bg = "white")

# 3b. profit bridge 2023 -> 2024
wf <- bridge |>
  mutate(amount = mn(change),
         total = row_number() %in% c(1, n()),
         end = ifelse(total, amount, cumsum(ifelse(total & row_number() == 1, amount, amount))),
         item = factor(item, levels = item))
wf$end[1] <- wf$amount[1]
for (i in 2:(nrow(wf) - 1)) wf$end[i] <- wf$end[i - 1] + wf$amount[i]
wf$start <- ifelse(wf$total, 0, c(0, head(wf$end, -1)))
wf$fill <- ifelse(wf$total, "total", ifelse(wf$amount >= 0, "up", "down"))
p2 <- ggplot(wf, aes(xmin = as.integer(item) - .4, xmax = as.integer(item) + .4, ymin = start, ymax = end, fill = fill)) +
  geom_rect() +
  geom_text(aes(x = as.integer(item), y = pmax(start, end), label = sprintf("%+.0f", amount)),
            vjust = -.4, size = 3.4) +
  scale_fill_manual(values = c(total = GREY, up = BLUE, down = RED), guide = "none") +
  scale_x_continuous(breaks = seq_along(levels(wf$item)), labels = levels(wf$item)) +
  scale_y_continuous(labels = comma, expand = expansion(mult = c(0, .08))) +
  labs(title = "2024: revenue +31%, profit -32%",
       subtitle = "What moved profit after tax from 2023 to 2024, Rs million",
       x = NULL, y = "Rs million") +
  theme(axis.text.x = element_text(angle = 30, hjust = 1))
ggsave("figures/profit_bridge_2023_2024.png", p2, width = 8.5, height = 5.5, dpi = 150, bg = "white")

# 3c. liquidity: reported vs excluding brokers' deposits
liq <- r |> transmute(year = factor(year), `Current ratio (reported)` = current_ratio,
                      `Excluding brokers' deposits` = current_ratio_ex_broker_deposits) |>
  pivot_longer(-year)
p3 <- ggplot(liq, aes(year, value, colour = name, group = name)) +
  geom_line(linewidth = 1.2) + geom_point(size = 3) +
  geom_text(aes(label = number(value, .01)), vjust = -1, size = 3.6, show.legend = FALSE) +
  scale_colour_manual(values = c(GREY, BLUE)) +
  scale_y_continuous(limits = c(0, 12)) +
  labs(title = "The 2024 drop in the current ratio is mostly brokers' deposits",
       subtitle = "Brokers' deposits rose Rs 538 Mn (to Rs 788 Mn) and cash rose Rs 533 Mn:
money held for members, not a liquidity squeeze",
       x = NULL, y = "current assets / current liabilities", colour = NULL) +
  theme(legend.position = "top")
ggsave("figures/liquidity.png", p3, width = 8.5, height = 5, dpi = 150, bg = "white")

# 3d. yield on the investment portfolio vs net finance income
y <- r |> transmute(year = factor(year), portfolio = mn(investment_portfolio), nfi = mn(net_finance_income),
                    yield = yield_on_investments)
p4 <- ggplot(y, aes(year)) +
  geom_col(aes(y = portfolio), fill = "#cfd8e3", width = .6) +
  geom_col(aes(y = nfi), fill = RED, width = .35) +
  geom_text(aes(y = portfolio, label = paste0("~", percent(yield, .1), " return")), vjust = -.5, size = 3.8) +
  scale_y_continuous(labels = comma, expand = expansion(mult = c(0, .1))) +
  labs(title = "A bigger investment pool earned less as Sri Lankan interest rates fell",
       subtitle = "Grey: cash and investments at year end. Red: net finance income. Rs million",
       x = NULL, y = "Rs million")
ggsave("figures/investment_return.png", p4, width = 8.5, height = 5, dpi = 150, bg = "white")

message("wrote results/*.csv and figures/*.png")
