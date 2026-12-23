# Cases of the independent audit of 0.3.0 for laws by intervals and for the
# detection of contracts. Expected values are analytic.

test_that("continuous annuities by intervals survive intermediate overflow", {
  # Force 2 for 500 years and -2 for another 500: exp(1000) never appears in
  # the answer. pv = int_0^500 e^(-2t) dt + e^(-1000) int_0^500 e^(2u) du = 1.
  law <- financial_contract(c(2, -2), i_type = "force", breaks = c(0, 500, 1000))
  expect_equal(a_angle(law, n = 1000, timing = "continuous"), 1)
  expect_equal(s_angle(law, n = 1000, timing = "continuous"), 1)
  # pv = e^800 cannot be represented, but 1e-300 of it can.
  law <- financial_contract(c(-2, 2), i_type = "force", breaks = c(0, 400, 800))
  tiny <- a_angle(law, n = 800, timing = "continuous", payment = 1e-300, tidy = TRUE)
  expect_equal(tiny$annuity_factor, Inf)
  expect_equal(tiny$present_value, exp(800 - 300 * log(10)))
  # Zero force in one interval: its integral is the length of the interval.
  law <- financial_contract(c(0, .1), i_type = "force", breaks = c(0, 3, 5))
  expect_equal(a_angle(law, n = 5, timing = "continuous"), 3 + (1 - exp(-.2)) / .1)
  # A very short interval keeps its own rate.
  law <- financial_contract(c(.05, 5, .05), i_type = "force", breaks = c(0, 1, 1 + 1e-9, 2))
  one <- financial_contract(.05, i_type = "force")
  expect_equal(a_angle(law, n = 2, timing = "continuous"),
               a_angle(one, n = 2, timing = "continuous"), tolerance = 1e-8)
})

test_that("discrete annuities by intervals keep representable amounts", {
  law <- financial_contract(c(-2, 2), i_type = "force", breaks = c(0, 400, 800))
  # Dominated by the payments around year 400: sum e^(800 - 2|j|).
  peak <- 1 + 2 * sum(exp(-2 * (1:60)))
  tiny <- a_angle(law, n = 800, payment = 1e-300, tidy = TRUE)
  expect_equal(tiny$present_value, peak * exp(800 - 300 * log(10)))
})

test_that("each value asks only for the rates it needs", {
  law <- financial_contract(c(.05, .10), breaks = c(1, 2, 3))
  # Payments at 2 and 3 accumulated to 3.
  expect_equal(s_angle(law, n = 2, h = 1), 1.10 + 1)
  expect_equal(s_angle(law, n = 2, h = 1, timing = "due"), 1.05 * 1.10 + 1.10)
  out <- annuity_arith(P1 = 1, g = 1, n = 2, i = law, h = 1, valuation = "accumulated", tidy = TRUE)
  expect_equal(out$annuity_factor, 1.10 + 2)
  expect_identical(out$present_value_factor, NA_real_)
  expect_equal(annuity_geom(P1 = 1, g = .2, n = 2, i = law, h = 1, valuation = "accumulated"),
               1.10 + 1.2)
  expect_error(a_angle(law, n = 2, h = 1), "from 1 to 3 years")
  expect_error(annuity_arith(P1 = 1, g = 1, n = 2, i = law, h = 1), "from 1 to 3 years")
  expect_equal(fv_flow(c(100, 100, 50), law, t = 1:3), 100 * 1.05 * 1.10 + 100 * 1.10 + 50)
  expect_equal(fv_flow(100, law, t = 2), 100)
  expect_error(pv_flow(100, law, t = 2), "from 1 to 3 years")
  # With rates from zero both columns are still filled.
  full <- financial_contract(c(.05, .10), breaks = 0:2)
  out <- annuity_arith(P1 = 1, g = 0, n = 2, i = full, pattern = "custom", tidy = TRUE)
  expect_equal(out$present_value_factor, 1 / 1.05 + 1 / (1.05 * 1.10))
  expect_equal(out$accumulated_value_factor, 1.10 + 1)
})

test_that("looking for a contract does not evaluate the other arguments", {
  # `y_type` is never used when the effective yield per period is supplied.
  value <- bond_price(100, .05, 2, y_effective_per_period = .05, y_type = stop("evaluated"))
  expect_equal(value, 100)
  touched <- character()
  mark <- function(name, value) {
    touched <<- c(touched, name)
    value
  }
  a_angle(n = mark("n", 2), i = mark("i", .05), payment = mark("payment", 1))
  expect_setequal(touched, c("n", "i", "payment"))
  expect_length(touched, 3L)
})

test_that("contracts are found in direct and indirect calls", {
  law <- financial_contract(.05, n = 2)
  exact <- 1 / 1.05 + 1 / 1.05^2
  wrap <- function(...) a_angle(...)
  outer <- function(contract, ...) wrap(contract, ...)
  expect_equal(law |> a_angle(), exact)
  expect_equal(law |> a_angle(k = 1), exact)
  expect_equal(a_angle(i = law), exact)
  expect_equal(a_angle(h = 0, law), exact)
  expect_equal(a_angle(tim = "immediate", law), exact)
  expect_equal(wrap(law), exact)
  expect_equal(wrap(k = 1, law), exact)
  expect_equal(outer(law, tidy = FALSE), exact)
  expect_equal(do.call(a_angle, list(law)), exact)
  expect_equal(do.call("a_angle", list(i = law, k = 1)), exact)
  expect_equal(vapply(list(law, law), a_angle, 0), c(exact, exact))
  expect_equal(unlist(Map(a_angle, list(law), k = 1)), exact)
  expect_equal(tidyactuarial::a_angle(law), exact)
  named <- function(contract, years) a_angle(contract, n = years)
  expect_equal(named(law, 1), 1 / 1.05)
  # An argument that is neither the first nor the rate is not a contract.
  expect_error(a_angle(n = 2, i = .05, payment = law), "payment")
})
