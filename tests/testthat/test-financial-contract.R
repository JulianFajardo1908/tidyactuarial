constant <- financial_contract(.06, "nominal_interest", 12, k = 4, n = 3, h = 1)
rates <- c(.05, .06, .07)
law <- financial_contract(rates, breaks = 0:3)
# Independent accumulation for effective rates that change every year.
A <- function(t) vapply(t, function(u) prod((1 + rates)^pmin(pmax(u - 0:2, 0), 1)), 0)

test_that("a constant contract reproduces every classic call", {
  classic <- list(i = .06, i_type = "nominal_interest", m = 12)
  same <- function(fun, contract_args, classic_args, contract = constant) {
    expected <- do.call(fun, c(classic_args, classic))
    expect_identical(do.call(fun, c(list(contract), contract_args)), expected)
    expect_identical(do.call(fun, c(contract_args, list(i = contract))), expected)
  }
  for (tidy in c(FALSE, TRUE)) {
    for (fun in list(a_angle, s_angle, annuity_arith, annuity_geom))
      same(fun, list(timing = "due", tidy = tidy),
           list(n = 3, k = 4, h = 1, timing = "due", tidy = tidy))
    for (fun in list(present_value, future_value))
      same(fun, list(C = c(5, -2), t = c(0, 2.5), tidy = tidy),
           list(C = c(5, -2), t = c(0, 2.5), tidy = tidy))
    for (fun in list(accumulation_factor, discount_factor))
      same(fun, list(s = 1, t = 2.5, tidy = tidy), list(s = 1, t = 2.5, tidy = tidy))
  }
  for (fun in list(pv_flow, fv_flow)) {
    same(fun, list(cf = c(5, -2), t = c(0, 2)), list(cf = c(5, -2), t = c(0, 2)))
    dates <- as.Date(c("2026-01-01", "2027-06-01"))
    same(fun, list(cf = c(5, -2), date = dates), list(cf = c(5, -2), date = dates))
  }
  expect_identical(interest_equivalents(constant),
                   interest_equivalents("nominal_interest", .06, 12))
  expect_identical(1000 * (constant |> a_angle()),
                   1000 * a_angle(3, 4, .06, "nominal_interest", 12, 1))

  bond <- financial_contract(.06, "nominal_interest", 2, k = 2, n = 4)
  for (fun in list(bond_price, bond_duration, bond_convexity)) {
    expected <- fun(100, .05, 4, 2, y = .06, y_type = "nominal_interest", y_m = 2)
    expect_identical(fun(bond, face = 100, c = .05), expected)
    expect_identical(fun(100, .05, 4, 2, y = bond), expected)
  }
  expect_identical(bond |> bond_book_value(face = 100, c = .05, t = 0:4),
                   bond_book_value(100, .05, 4, 0:4, 2, y = .06,
                                   y_type = "nominal_interest", y_m = 2))
  expect_identical(bond |> bond_price(face = 100, c = .05, y_effective_per_period = .01),
                   bond_price(100, .05, 4, 2, y_effective_per_period = .01))

  loan <- financial_contract(.06, "nominal_interest", 12, k = 4, n = 3)
  for (fun in list(amort_schedule, amort_schedule_general)) {
    expect_identical(loan |> fun(principal = 1000),
                     fun(1000, 12, .06, "nominal_interest", 12, 4))
    # A written `n` keeps its classic unit, periods.
    expect_identical(loan |> fun(principal = 1000, n = 5),
                     fun(1000, 5, .06, "nominal_interest", 12, 4))
  }
  expect_equal(solve_value(a_angle, "n", 4, args = list(i = financial_contract(.05), timing = "continuous")),
               solve_value(a_angle, "n", 4, args = list(i = .05, timing = "continuous")))
})

test_that("written arguments win over the contract and defaults come last", {
  expect_identical(constant |> a_angle(n = 10), a_angle(10, 4, .06, "nominal_interest", 12, 1))
  expect_identical(constant |> a_angle(i = .08), a_angle(3, 4, .08, "nominal_interest", 12, 1))
  expect_identical(constant |> a_angle(i = .08, i_type = "effective"), a_angle(3, 4, .08, h = 1))
  expect_identical(constant |> a_angle(k = NULL %||% 2, h = 0), a_angle(3, 2, .06, "nominal_interest", 12))
  expect_identical(financial_contract(.05) |> a_angle(n = c(2, 5)), a_angle(c(2, 5), i = .05))
  perpetual <- financial_contract(.05, n = 4)
  expect_identical(perpetual |> a_angle(perpetuity = TRUE), a_angle(n = 4, i = .05, perpetuity = TRUE))
  wrapper <- function(...) a_angle(...)
  expect_identical(wrapper(constant, timing = "due"), a_angle(constant, timing = "due"))
})

test_that("rates by interval equal a direct product of accumulations", {
  terms <- financial_contract(rates, breaks = 0:3, k = 12, n = 3, timing = "due")
  times <- 0:35 / 12
  expect_equal(1000 * a_angle(terms), 1000 * sum(1 / A(times)))
  expect_equal(s_angle(terms), sum(A(3) / A(times)))
  expect_equal(annuity_arith(terms, pattern = "custom", P1 = 5, g = -2),
               sum((5 - 2 * 0:35) / A(times)))
  expect_equal(annuity_geom(terms, P1 = 5, g = .1, valuation = "accumulated"),
               sum(5 * 1.1^times * A(3) / A(times)))
  expect_equal(terms |> a_angle(n = 1.5, h = 1, k = 2, timing = "immediate"),
               sum(1 / A(c(1.5, 2, 2.5))))
  expect_equal(law |> a_angle(n = 2, h = .5, timing = "continuous"),
               integrate(function(t) 1 / A(t), .5, 1)$value +
                 integrate(function(t) 1 / A(t), 1, 2)$value +
                 integrate(function(t) 1 / A(t), 2, 2.5)$value)
  expect_equal(law |> s_angle(n = 3, timing = "continuous"),
               sum(vapply(0:2, function(a) integrate(function(t) A(3) / A(t), a, a + 1)$value, 0)))

  t <- c(0, .5, 1, 2.25, 3); C <- c(-9, 2, 0, 3, 4)
  expect_equal(law |> present_value(C = C, t = t), C / A(t))
  expect_equal(law |> future_value(C = C, t = t), C * A(t))
  expect_equal(law |> pv_flow(cf = C, t = t), sum(C / A(t)))
  expect_equal(law |> fv_flow(cf = C, t = t), sum(C * A(3) / A(t)))
  dates <- as.Date("2026-01-01") + c(0, 500)
  expect_equal(law |> pv_flow(cf = 1:2, date = dates, day_count = "act/360"),
               1 + 2 / A(500 / 360))
  expect_equal(law |> accumulation_factor(s = c(0, .5, 1), t = c(3, 2.5, 1)),
               c(A(3), A(2.5) / A(.5), 1))
  expect_equal(law |> accumulation_factor(s = .5, t = 1.5) *
                 (law |> accumulation_factor(s = 1.5, t = 3)),
               law |> accumulation_factor(s = .5, t = 3))
  expect_equal(law |> discount_factor(t = 3), 1 / A(3))

  flows <- c(3, 3, 3, 3, 3, 103); times <- 1:6 / 2
  expect_equal(law |> bond_price(face = 100, c = .06, n = 3, k = 2), sum(flows / A(times)))
  expect_equal(law |> bond_book_value(face = 100, c = .06, n = 3, k = 2, t = c(0, 1.5, 3)),
               c(sum(flows / A(times)), sum(flows[4:6] * A(1.5) / A(times[4:6])), 0))
  expect_equal(law |> bond_price(face = 100, c = .06, n = 0), 100)

  schedule <- terms |> amort_schedule_general(principal = 1000)
  expect_equal(nrow(schedule), 36L)
  expect_equal(schedule$payment, rep(1000 / a_angle(terms), 36))
  expect_equal(schedule$ob_end[36], 0)
  expect_equal(sum(schedule$cashflow) - sum(schedule$interest), 1000)
})

test_that("equal, renamed and minute rates preserve the constant law", {
  for (i in c(-.2, 0, 1e-13, .06)) for (timing in c("immediate", "due", "continuous")) {
    equal <- financial_contract(rep(i, 3), breaks = c(0, .7, 2, 6))
    expect_equal(equal |> a_angle(n = 4, h = 2, k = 2, timing = timing),
                 a_angle(4, 2, i, h = 2, timing = timing))
    expect_equal(equal |> s_angle(n = 4, h = 2, k = 2, timing = timing),
                 s_angle(4, 2, i, h = 2, timing = timing))
  }
  mixed <- financial_contract(c(.05, 12 * (1.06^(1 / 12) - 1), log(1.07)),
                              c("effective", "nominal_interest", "force"), c(1, 12, 1), breaks = 0:3)
  expect_equal(accumulation_factor(mixed, t = 2.7), law |> accumulation_factor(t = 2.7))
  equivalents <- interest_equivalents(law)
  expect_equal(equivalents$value[equivalents$family == "effective"],
               c(rates, prod(1 + rates)^(1 / 3) - 1))
})

test_that("tidy output keeps its columns and states that rates vary", {
  classic <- a_angle(n = c(2, 3), i = .05, payment = 10, tidy = TRUE)
  out <- law |> a_angle(n = c(2, 3), payment = 10, tidy = TRUE)
  expect_identical(vapply(out, typeof, ""), vapply(classic, typeof, ""))
  expect_identical(out$i_type, rep("piecewise", 2))
  expect_equal((1 + out$i_effective)^out$n, A(2:3))
  expect_true(all(is.na(out$i_period)))
  expect_equal(out$present_value, 10 * out$annuity_factor)
  for (fun in list(s_angle, annuity_arith, annuity_geom))
    expect_named(fun(law, n = 2, tidy = TRUE), names(fun(n = 2, i = .05, tidy = TRUE)))
})

test_that("ambiguous or impossible contracts stop with the reason", {
  expect_error(financial_contract(rates), "breaks")
  expect_error(financial_contract(rates, breaks = c(0, 1, 1, 2)), "strictly increasing")
  expect_error(financial_contract(rates, breaks = 0:4), "length")
  expect_error(financial_contract(rates, breaks = c(0, 1, 2, Inf)), "finite")
  expect_error(financial_contract(-1), "greater than -1")
  expect_error(financial_contract(.05, n = 0), "`n`")
  expect_error(financial_contract(.05, k = 1.5), "`k`")
  expect_error(financial_contract(.05, timing = "end"), "timing")
  expect_error(law |> a_angle(n = 4), "from 0 to 3 years")
  expect_error(law |> present_value(C = 1, t = 3.1), "from 0 to 3 years")
  expect_error(financial_contract(.05, breaks = c(1, 3)) |> present_value(C = 1, t = 2), "from 1 to 3")
  expect_error(law |> a_angle(n = 2, i = .05), "another financial contract")
  expect_error(law |> bond_price(face = 1, c = 0, n = 1, y_effective_per_period = .1), "another financial contract")
  expect_error(law |> a_angle(perpetuity = TRUE), "perpetuity needs a constant law")
  expect_error(law |> bond_duration(face = 1, c = .1, n = 2), "constant rate")
  expect_error(law |> amort_schedule(principal = 1, n = 2), "amort_schedule_general")
  expect_error(a_angle(constant, i = law), "only one")
  expect_error(constant |> amort_schedule(principal = 10), "deferment")
  expect_error(financial_contract(.05, n = 2, timing = "due") |> bond_price(face = 1, c = .1), "end of each period")
  expect_error(financial_contract(.05, n = 1.3, k = 4) |> amort_schedule(principal = 10), "whole number")
  # Classic errors survive.
  expect_error(a_angle(n = 2), "`i` must be provided")
  expect_error(law |> a_angle(), "`n` must be positive")
  expect_error(law |> a_angle(n = 2.3), "integer")
})

test_that("printing shows supplied rates, intervals and units", {
  expect_output(print(constant), "nominal_interest, m = 12")
  expect_output(print(constant), "n: 3 years")
  expect_output(print(law), "\\[1, 2\\]: 0.06 effective")
  expect_invisible(print(law))
})

test_that("plot_cash_flow uses contracts and recognizes package tables", {
  built <- function(p) p$data[order(p$data$x), c("x", "C")]
  p <- law |> plot_cash_flow(C = c(-10, 5, 7), t = c(0, 1.5, 3))
  expect_match(p$labels$subtitle, "3 rates by interval")
  expect_match(p$labels$subtitle, sprintf("PV = %.2f", -10 + 5 / A(1.5) + 7 / A(3)), fixed = TRUE)
  expect_identical(
    plot_cash_flow(C = 1:2, t = 1:2, i = financial_contract(.05))$labels$subtitle,
    plot_cash_flow(C = 1:2, t = 1:2, i = .05)$labels$subtitle
  )
  bond <- bond_cash_flows(100, .06, 2, 2)
  expect_equal(built(plot_cash_flow(bond))$C, c(3, 3, 3, 103))
  loan <- amort_schedule(100, 4, .05, k = 2, timing = "due")
  expect_equal(built(plot_cash_flow(loan))$x, 0:3 / 2)
  expect_equal(built(plot_cash_flow(loan))$C, loan$cashflow)
  expect_equal(built(plot_cash_flow(present_value(C = 3, i = .1, t = 2, tidy = TRUE)))$x, 2)
  expect_error(plot_cash_flow(data.frame(a = 1)), "`C` must be supplied")
  expect_error(law |> plot_cash_flow(C = 1, t = 1, i = .05), "not both")
})
