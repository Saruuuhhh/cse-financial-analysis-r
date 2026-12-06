# Valuation and risk/return toolkit, generalised from my coursework exercises into reusable,
# tested functions. Rates are decimals (0.09 = 9%).

#' Price of a plain bond: PV of coupons + PV of the face value.
bond_price <- function(face, coupon_rate, yield, years, freq = 1) {
  stopifnot(face > 0, years > 0, freq >= 1)
  n <- years * freq
  coupon <- face * coupon_rate / freq
  y <- yield / freq
  t <- seq_len(n)
  c(pv_coupons = sum(coupon / (1 + y)^t),
    pv_face = face / (1 + y)^n,
    price = sum(coupon / (1 + y)^t) + face / (1 + y)^n)
}

#' Two-stage dividend discount model: dividends grow at g1 for n years, then at g2 forever.
ddm_two_stage <- function(d0, g1, n, g2, r) {
  if (r <= g2) stop("required return must exceed long-run growth (r > g2)")
  dividends <- d0 * (1 + g1)^seq_len(n)
  terminal <- dividends[n] * (1 + g2) / (r - g2)          # value at end of year n
  pv_div <- dividends / (1 + r)^seq_len(n)
  list(dividends = dividends, terminal_value = terminal,
       pv_dividends = pv_div, pv_terminal = terminal / (1 + r)^n,
       fair_value = sum(pv_div) + terminal / (1 + r)^n)
}

#' Mean and sample standard deviation of historical returns.
historical_risk_return <- function(returns) {
  c(mean = mean(returns), sd = sd(returns), cv = sd(returns) / mean(returns))
}

#' Expected return and standard deviation over discrete scenarios.
scenario_risk_return <- function(returns, probs) {
  stopifnot(length(returns) == length(probs), abs(sum(probs) - 1) < 1e-9)
  er <- sum(returns * probs)
  v <- sum(probs * (returns - er)^2)
  c(expected = er, variance = v, sd = sqrt(v))
}
