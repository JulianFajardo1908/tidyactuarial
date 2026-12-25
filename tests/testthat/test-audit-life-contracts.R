# Cases of the independent audit of 0.3.0. Expected values come from hand
# formulas, enumeration of deaths and identities, not from other functions of
# the package.

lt <- data.frame(x = 60:64, lx = c(1000, 800, 600, 300, 0))
p <- c(1, .8, .6, .3, 0)
v <- 1 / 1.04
single <- life_contract(lt, x = 60, i = .04)
total <- function(contract, ...) attr(contract_cash_flows(contract, ...), "apv_total")
strictly <- function(code) {
  old <- options(tidyactuarial.mortality_horizon = "strict")
  on.exit(options(old))
  force(code)
}

test_that("a certain extinction settles the joint status of an open table", {
  tables <- list(lt, lt[1:4, ])
  joint <- function(tables, i = .04) life_contract(tables, "joint", x = 60, y = 60, i = i)
  # Enumerate the year of each death; 4 stands for the last closed year in one
  # table and for "after three years" in the other. The first death is at most 4.
  death_year <- -diff(p)
  first <- outer(1:4, 1:4, pmin)
  weight <- outer(death_year, death_year)
  insurance <- sum(weight * v^first)
  annuity <- sum(weight * vapply(first, function(k) sum(v^(seq_len(k) - 1)), 0))
  for (order in list(tables, rev(tables))) {
    expect_equal(total(joint(order, 0) |> add_insurance()), 1)
    expect_equal(total(joint(order) |> add_insurance()), insurance)
    expect_equal(total(joint(order) |> add_annuity(timing = "due")), annuity)
    # A + d a = 1, and the premium that balances both sides.
    expect_equal(insurance + (1 - v) * annuity, 1)
    policy <- joint(order) |> add_insurance() |> add_premium_schedule()
    expect_equal(attr(contract_cash_flows(policy, "net"), "premium"), insurance / annuity)
    strictly({
      expect_equal(insurance_xy(order, 60, 60, .04), insurance)
      expect_equal(annuity_xy(order, 60, 60, .04, timing = "due"), annuity)
      expect_equal(annuity_multi(order, c(60, 60), .04, timing = "due"), annuity)
      expect_equal(premium_xy(order, 60, 60, .04), insurance / annuity)
      expect_equal(e_xy(order, x = 60, y = 60), sum(p[2:4]^2))
    })
  }
})

test_that("what the open table does not determine stays unknown", {
  old_rule <- options(tidyactuarial.mortality_horizon = "compatible")
  on.exit(options(old_rule), add = TRUE)
  open_early <- list(lt, lt[1:3, ])
  joint <- life_contract(open_early, "joint", x = 60, y = 60, i = 0)
  expect_warning(flows <- contract_cash_flows(joint |> add_insurance()), "2 of 4")
  expect_equal(flows$known, c(TRUE, TRUE, FALSE, FALSE))
  expect_equal(attr(flows, "apv_known"), 1 - .6^2)
  # Payments inside the last year need the unknown survival; annual ones do not.
  tables <- list(lt, lt[1:4, ])
  joint <- life_contract(tables, "joint", x = 60, y = 60, i = 0)
  expect_warning(half <- contract_cash_flows(joint |> add_annuity(k = 2, timing = "due")), "1 of 8")
  expect_equal(half$t[!half$known], 3.5)
  strictly({
    expect_error(annuity_xy(tables, 60, 60, 0, k = 2, timing = "due"), "open life table")
    expect_identical(e_xy(tables, x = 60, y = 60, type = "complete"), NA_real_)
    expect_error(insurance_xy(open_early, 60, 60, 0), "observed mortality")
  })
  last <- life_contract(tables, "last_survivor", x = 60, y = 60, i = 0)
  expect_warning(contract_cash_flows(last |> add_insurance()), "unknown")
  # A payment to the closed life alone ends with it: p_x (1 - p_y) at 1, 2, 3.
  only_x <- list(both = 0, x_only = 1, y_only = 0)
  expect_equal(total(joint |> add_annuity(only_x)), sum(p[2:4] * (1 - p[2:4])))
  # The default of the classic functions has not moved.
  expect_error(insurance_xy(tables, 60, 60, 0), "observed mortality")
  expect_equal(annuity_xy(tables, 60, 60, 0, timing = "due"), 1 + .8^2 + .6^2)
})

test_that("every function values the money of the contract", {
  policy <- single |> add_annuity(1200, n = 3) |> add_insurance("term", 10000, n = 3)
  pension <- 1200 * sum(p[2:4] * v^(1:3))
  cover <- 10000 * sum(-diff(p[1:4]) * v^(1:3))
  expect_equal(annuity_x(policy), pension)
  expect_equal(suppressMessages(insurance_x(policy)), cover)
  parts <- attr(contract_cash_flows(policy), "components")
  expect_equal(parts$apv, c(cover, pension))
  sim <- simulate_annuity_x(policy, n_sim = 20000, seed = 3)
  value <- sim[[grep("^(pv|present)", names(sim), value = TRUE)[1]]]
  expect_lt(abs(mean(value) - pension), 4 * sd(value) / sqrt(20000))
  # Halving the benefit halves the value; the tidy output keeps the factor.
  tidy <- annuity_x(single |> add_annuity(600, n = 3), tidy = TRUE)
  expect_equal(tidy$apv, pension / 2)
  expect_equal(tidy$benefit * tidy$unit_apv, tidy$apv)
  # Classic calls and contracts without a stored annuity keep the unit factor.
  expect_equal(annuity_x(lt, 60, .04, n = 3), pension / 1200)
  expect_equal(annuity_x(single, n = 3), pension / 1200)
  expect_false("benefit" %in% names(annuity_x(lt, 60, .04, tidy = TRUE)))

  two <- life_contract(lt, "joint", x = 60, y = 60, i = .04) |> add_annuity(1200, n = 3)
  exact <- 1200 * sum(p[2:4]^2 * v^(1:3))
  expect_equal(annuity_xy(two), exact)
  expect_equal(annuity_multi(two), exact)
  expect_equal(annuity_xy(two, tidy = TRUE)$apv, exact)
  states <- list(both = 0, x_only = 0, y_only = 500)
  expect_equal(annuity_xy(two, benefit = states), 500 * sum(p[2:4] * (1 - p[2:4]) * v^(1:3)))
})

test_that("benefits, premium factor, premiums and net value are told apart", {
  policy <- single |> add_insurance("term", 10000, n = 3) |> add_premium_schedule()
  cover <- 10000 * sum(-diff(p[1:4]) * v^(1:3))
  factor <- sum(p[1:3] * v^(0:2))
  state <- function(flows) attributes(flows)[c("premium_status", "is_complete")]

  open <- contract_cash_flows(policy)
  expect_identical(state(open), list(premium_status = "factor", is_complete = FALSE))
  expect_equal(attr(open, "apv_benefits"), cover)
  expect_equal(attr(open, "premium_factor"), factor)
  expect_identical(attr(open, "apv_premiums"), NA_real_)
  expect_identical(attr(open, "apv_total"), NA_real_)

  net <- contract_cash_flows(policy, premium = "net")
  expect_identical(state(net), list(premium_status = "net", is_complete = TRUE))
  expect_equal(attr(net, "apv_premiums"), -cover)
  expect_equal(attr(net, "premium"), cover / factor)
  expect_equal(attr(net, "apv_total"), 0)

  given <- contract_cash_flows(policy, premium = 3000, perspective = "insurer")
  expect_identical(attr(given, "premium_status"), "given")
  expect_equal(attr(given, "apv_total"), 3000 * factor - cover)

  # A selection is a subtotal even when each of its rows is known.
  part <- contract_cash_flows(policy, component = "insurance")
  expect_identical(state(part), list(premium_status = "none", is_complete = FALSE))
  expect_identical(attr(part, "omitted"), "premium_schedule")
  expect_equal(attr(part, "apv_total"), cover)
})

test_that("net premiums without actuarial meaning are refused", {
  two <- life_contract(lt, "joint", x = 60, y = 60, i = .04)
  net <- function(contract) attr(contract_cash_flows(contract, "net"), "premium")
  outgo <- list(both = 0, x_only = -100, y_only = 0)
  expect_error(net(two |> add_annuity(outgo, n = 2) |> add_premium_schedule(n_prem = 2)),
               "negative value")
  huge <- life_contract(lt, x = 60, i = -.9) |> add_insurance("term", 1e308, n = 3) |>
    add_premium_schedule()
  expect_error(net(huge), "not finite")
  expect_error(premium_x(huge), "not finite")
  expect_error(premium_xy(lt, 60, 60, -.9, type = "term", n = 3, benefit = 1e308), "not finite")
  # Nobody is alive for the deferred premiums: 0 / 0.
  dead <- single |> add_insurance("term", n = 1, h = 5) |>
    add_premium_schedule(premium_start = "deferred")
  expect_error(net(dead), "positive finite value")
  # Nothing to pay for is a valid, zero premium.
  expect_equal(net(single |> add_insurance("term", 0, n = 2) |> add_premium_schedule()), 0)
})

test_that("a premium pays for one named insurance or for the whole contract", {
  policy <- single |> add_insurance("term", 10000, n = 3) |> add_annuity(1200, n = 3) |>
    add_premium_schedule(n_prem = 3)
  cover <- 10000 * sum(-diff(p[1:4]) * v^(1:3))
  pension <- 1200 * sum(p[2:4] * v^(1:3))
  factor <- sum(p[1:3] * v^(0:2))
  expect_error(premium_x(policy), "more benefits")
  expect_error(reserve_x(policy), "more benefits")
  expect_equal(premium_x(policy, component = "insurance"), cover / factor)
  expect_equal(attr(contract_cash_flows(policy, "net"), "premium"), (cover + pension) / factor)
  two <- life_contract(lt, "joint", x = 60, y = 60, i = .04) |>
    add_insurance("term", n = 2) |> add_annuity(n = 2)
  expect_error(premium_xy(two), "more benefits")
  expect_error(reserve_xy(two), "more benefits")
})

test_that("contracts saved by earlier versions and edited contracts are read alike", {
  saved <- structure(
    list(mortality_table = lt, lives = "single", age = 60L, rate = .04, rate_type = "effective",
         m = 1L),
    class = c("tidyact_life_contract", "list")
  )
  old_two <- structure(
    list(mortality_table = lt, lives = "last_survivor", age_x = 60L, age_y = 60L, rate = .04,
         rate_type = "effective", m = 1L),
    class = c("tidyact_life_contract", "list")
  )
  whole <- sum(-diff(p) * v^(1:4))
  due <- sum(p[1:4] * v^(0:3))
  policy <- saved |> add_insurance()
  expect_equal(suppressMessages(insurance_x(policy)), whole)
  expect_equal(annuity_x(saved, timing = "due"), due)
  expect_equal(premium_x(policy), whole / due)
  expect_equal(unname(reserve_x(policy, t = 0, output = "value")), 0)
  expect_equal(total(policy), whole)
  expect_output(print(saved), "x:      60")
  last <- sum((1 - (1 - p[1:4])^2) * v^(0:3))
  expect_equal(annuity_xy(old_two, timing = "due"), last)
  expect_equal(annuity_multi(old_two, timing = "due"), last)
  expect_equal(insurance_xy(old_two), 1 - (1 - v) * last)
  # One edited rate changes every valuation in the same way.
  edited <- single
  edited$i <- 0
  expect_equal(insurance_x(edited), 1)
  expect_equal(annuity_x(edited), sum(p[2:4]))
  expect_equal(total(edited |> add_insurance()), 1)
})

test_that("a constant financial contract can supply the rate of a life contract", {
  rate <- financial_contract(.06, "nominal_interest", m = 12)
  joined <- life_contract(lt, x = 60, i = rate)
  expect_identical(joined, life_contract(lt, x = 60, i = .06, i_type = "nominal_interest", m = 12))
  w <- (1 + .06 / 12)^-12
  expect_equal(annuity_x(joined), sum(p[2:4] * w^(1:3)))
  expect_error(life_contract(lt, x = 60, i = rate, m = 2), "do not write them again")
  expect_error(life_contract(lt, x = 60, i = financial_contract(c(.05, .06), breaks = 0:2)),
               "rates by interval")
  expect_error(life_contract(lt, x = 60, i = financial_contract(.05, n = 5, k = 12)),
               "belong to each benefit")
})

test_that("the change from 0.2.2 is announced once and can be chosen", {
  policy <- single |> add_insurance("term", 1000, n = 2)
  stored <- 1000 * sum(c(.2, .2) * v^(1:2))
  before <- sum(-diff(p) * v^(1:4))
  rlang::reset_message_verbosity("tidyactuarial_contract_benefits")
  expect_message(value <- insurance_x(policy), class = "tidyactuarial_transition")
  expect_equal(value, stored)
  expect_no_message(insurance_x(policy))
  old <- options(tidyactuarial.contract_benefits = "ignored")
  on.exit(options(old))
  expect_equal(insurance_x(policy), before)
  expect_equal(insurance_x(policy, component = "insurance"), stored)
  # Functions that always read the benefit do not change with the option.
  expect_equal(premium_x(policy), stored / sum(p[1:2] * v^(0:1)))
  options(tidyactuarial.contract_benefits = "stored")
  rlang::reset_message_verbosity("tidyactuarial_contract_benefits")
  expect_no_message(value <- insurance_x(policy))
  expect_equal(value, stored)
  expect_equal(insurance_x(policy, type = "whole", n = Inf, benefit = 1), before)
  options(tidyactuarial.contract_benefits = "old")
  expect_error(insurance_x(policy), "contract_benefits")
})
