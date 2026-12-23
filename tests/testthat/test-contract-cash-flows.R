lt <- tibble::tibble(x = 60:64, lx = c(1000, 800, 600, 300, 0))
base <- life_contract(lt, x = 60, i = .04)
sums <- function(flows) tapply(flows$pv, flows$component_id, sum)

test_that("term insurance and annuity reproduce the hand calculation", {
  policy <- base |>
    add_insurance("term", n = 3, benefit = 10000) |>
    add_annuity(1200, n = 3)
  flows <- contract_cash_flows(policy)
  insurance <- flows[flows$component_type == "insurance", ]
  annuity <- flows[flows$component_type == "annuity", ]
  expect_equal(insurance$probability, c(.2, .2, .3))
  expect_equal(annuity$probability, c(.8, .6, .3))
  expect_equal(insurance$interval_start, 0:2)
  expect_equal(insurance$interval_end, 1:3)
  expect_true(all(is.na(annuity$interval_start)))
  v <- 1.04^-(1:3)
  expect_equal(sum(insurance$pv), 10000 * sum(c(.2, .2, .3) * v))
  expect_equal(sum(annuity$pv), 1200 * sum(c(.8, .6, .3) * v))
  expect_equal(attr(flows, "apv_total"), sum(flows$cf * flows$probability * flows$discount))
  expect_equal(flows$expected_cf, flows$cf * flows$probability)
  expect_true(attr(flows, "is_complete"))
  insurer <- contract_cash_flows(policy, perspective = "insurer")
  expect_equal(insurer$pv, -flows$pv)
})

test_that("single-life components equal the classic functions", {
  life <- life_contract(soa08lt, x = 40, i = .06, i_type = "nominal_interest", m = 12)
  args <- list(lt = soa08lt, x = 40, i = .06, i_type = "nominal_interest", m = 12)
  classic <- function(fun, ...) do.call(fun, c(args, list(...)))
  for (h in c(0, 3)) {
    policy <- life |>
      add_insurance("whole", 5, h = h) |>
      add_insurance("term", 7, n = 10, h = h, id = "term") |>
      add_insurance("endowment", 9, n = 10, h = h, id = "endowment") |>
      add_annuity(12, h = h) |>
      add_annuity(12, n = 2.5, h = h, k = 12, timing = "due", frac = "CF", id = "monthly") |>
      add_annuity(12, h = h, k = 4, frac = "Balducci", id = "life") |>
      add_insurance("variable_k", function(t) 100 + t, n = 1.5, h = h, k = 4, id = "variable")
    value <- sums(contract_cash_flows(policy))
    expect_equal(value[["insurance"]], classic(insurance_x, benefit = 5, h = h))
    expect_equal(value[["term"]], classic(insurance_x, benefit = 7, h = h, n = 10, type = "term"))
    expect_equal(value[["endowment"]],
                 classic(insurance_x, benefit = 9, h = h, n = 10, type = "endowment"))
    expect_equal(value[["annuity"]], 12 * classic(annuity_x, h = h))
    expect_equal(value[["monthly"]],
                 12 * classic(annuity_x, h = h, n = 2.5, k = 12, timing = "due", frac = "CF"))
    expect_equal(value[["life"]], 12 * classic(annuity_x, h = h, k = 4, frac = "Balducci"))
    expect_equal(value[["variable"]],
                 classic(insurance_variable_k, benefit = function(t) 100 + t, n = 1.5, h = h, k = 4))
  }
})

test_that("two-life components equal the classic functions", {
  other <- tibble::tibble(x = 55:63, lx = c(1000, 950, 890, 800, 690, 520, 300, 90, 0))
  tables <- list(lt, other)
  for (lives in c("joint", "last_survivor")) {
    status <- if (lives == "joint") "joint" else "last"
    policy <- life_contract(tables, lives, x = 60, y = 55, i = .05) |>
      add_insurance("whole", 5) |>
      add_insurance("endowment", 9, n = 2, h = 1, id = "endowment") |>
      add_insurance("pure_endowment", 9, n = 2, id = "pure") |>
      add_annuity(12, k = 2, timing = "due", id = "rent") |>
      add_annuity(list(both = 1, x_only = 0, y_only = .6), k = 4, id = "reversion")
    value <- sums(contract_cash_flows(policy))
    expect_equal(value[["insurance"]], insurance_xy(tables, 60, 55, .05, status = status, benefit = 5))
    expect_equal(value[["endowment"]],
                 insurance_xy(tables, 60, 55, .05, status = status, benefit = 9, n = 2, h = 1,
                              type = "endowment"))
    p <- c(.6, .89)
    alive <- if (status == "joint") prod(p) else 1 - prod(1 - p)
    expect_equal(value[["pure"]], 9 * alive / 1.05^2)
    expect_equal(value[["rent"]],
                 12 * annuity_xy(tables, 60, 55, .05, status = status, k = 2, timing = "due"))
    expect_equal(value[["reversion"]],
                 annuity_xy(tables, 60, 55, .05, k = 4,
                            benefit = list(both = 1, x_only = 0, y_only = .6)))
  }
  # One certain life reduces the last survivor to certainty and joint to the other.
  sure <- tibble::tibble(x = 50:60, lx = 1000)
  joint <- life_contract(list(lt, sure), "joint", x = 60, y = 50, i = .05) |> add_annuity(1, n = 3)
  expect_equal(sum(contract_cash_flows(joint)$pv), annuity_x(lt, 60, .05, n = 3))
})

test_that("premiums are factors until resolved and the net premium balances", {
  policy <- base |> add_insurance("term", n = 3, benefit = 10000) |>
    add_premium_schedule(k = 2, n_prem = 2)
  unit <- contract_cash_flows(policy)
  premium <- unit$component_type == "premium_schedule"
  expect_equal(unit$unit[premium], rep("premium factor", 4))
  expect_equal(unit$cf[premium], rep(.5, 4))
  # A premium without an amount leaves the benefits valued, not the contract.
  expect_equal(attr(unit, "apv_benefits"), insurance_x(policy))
  expect_identical(attr(unit, "apv_total"), NA_real_)
  expect_false(attr(unit, "is_complete"))
  expect_equal(attr(unit, "components")$apv,
               c(insurance_x(policy), annuity_x(lt, 60, .04, n = 2, k = 2, timing = "due")))
  net <- contract_cash_flows(policy, premium = "net")
  expect_equal(attr(net, "premium"), premium_x(policy))
  expect_equal(attr(net, "apv_total"), 0)
  expect_equal(net$cf[premium], rep(-premium_x(policy) / 2, 4))
  given <- contract_cash_flows(policy, premium = 100)
  expect_equal(attr(given, "apv_total"), insurance_x(policy) - 100 * attr(unit, "components")$apv[2])
  expect_equal(nrow(contract_cash_flows(policy, component = "insurance")), 3L)

  whole <- base |> add_insurance("whole", h = 1) |> add_premium_schedule(premium_start = "deferred")
  expect_equal(attr(contract_cash_flows(whole, "net"), "premium"), premium_x(whole))
  two <- life_contract(lt, "last_survivor", x = 60, y = 61, i = .04) |>
    add_insurance("endowment", 50, n = 2) |> add_premium_schedule(k = 4)
  expect_equal(attr(contract_cash_flows(two, "net"), "premium"), premium_xy(two))
  expect_message(contract_cash_flows(base |> add_annuity(k = 12, woolhouse = "second")), "Exact payments")
})

test_that("open tables give unknown rows and never a total", {
  open <- life_contract(lt[1:3, ], x = 60, i = .04)
  expect_warning(flows <- contract_cash_flows(open |> add_insurance("term", n = 3)), "1 of 3")
  expect_equal(flows$known, c(TRUE, TRUE, FALSE))
  expect_identical(attr(flows, "apv_total"), NA_real_)
  expect_equal(attr(flows, "apv_known"), .2 / 1.04 + .2 / 1.04^2)
  expect_warning(whole <- contract_cash_flows(open |> add_insurance() |> add_annuity()), "unknown")
  expect_equal(as.vector(table(whole$component_id)), c(3L, 3L))
  expect_error(suppressWarnings(contract_cash_flows(
    open |> add_insurance() |> add_premium_schedule(), "net")), "open")
  # Recording the closure completes it; a payment after a certain end is zero.
  closed <- life_contract(cbind(lt[1:3, ], qx = c(.2, .25, 1)), x = 60, i = .04)
  expect_equal(attr(contract_cash_flows(closed |> add_insurance()), "apv_total"),
               .2 / 1.04 + .2 / 1.04^2 + .6 / 1.04^3)
  late <- contract_cash_flows(base |> add_annuity(n = 6))
  expect_equal(late$probability, c(.8, .6, .3, 0, 0, 0))
  # One extinct life settles the joint status even if the other table is open.
  mixed <- life_contract(list(lt, lt[1:4, ]), "joint", x = 60, y = 60, i = 0) |> add_insurance()
  expect_no_warning(flows <- contract_cash_flows(mixed))
  expect_equal(flows$probability, c(1 - .8^2, .8^2 - .6^2, .6^2 - .3^2, .3^2))
  expect_equal(attr(flows, "apv_total"), 1)
})

test_that("classic functions read the benefit of the contract", {
  policy <- base |> add_insurance("term", n = 2, benefit = 100)
  expect_equal(insurance_x(policy), insurance_x(lt, 60, .04, type = "term", n = 2, benefit = 100))
  expect_equal(insurance_x(policy, benefit = 1), insurance_x(lt, 60, .04, type = "term", n = 2))
  expect_equal(insurance_x(base), insurance_x(lt, 60, .04))
  pension <- base |> add_annuity(1200, n = 1.5, k = 2, timing = "due", frac = "CF")
  expect_equal(annuity_x(pension), 1200 * annuity_x(lt, 60, .04, n = 1.5, k = 2, timing = "due", frac = "CF"))
  expect_equal(annuity_x(pension, n = 1), 1200 * annuity_x(lt, 60, .04, n = 1, k = 2, timing = "due", frac = "CF"))
  two <- life_contract(lt, "last_survivor", x = 60, y = 61, i = .04) |>
    add_insurance("term", 100, n = 2) |> add_annuity(n = 2, k = 1, timing = "due")
  expect_equal(insurance_xy(two), insurance_xy(lt, 60, 61, .04, status = "last", type = "term",
                                               n = 2, benefit = 100))
  expect_equal(annuity_xy(two), annuity_xy(lt, 60, 61, .04, status = "last", n = 2, timing = "due"))
  expect_equal(annuity_multi(two), annuity_xy(two))
  expect_equal(annuity_multi(two, n = 1, status = "joint"),
               annuity_multi(lt, c(60, 61), .04, n = 1, timing = "due"))
  weights <- list(both = 1, x_only = .5, y_only = 0)
  by_state <- two |> add_annuity(weights, n = 2)
  expect_equal(annuity_xy(by_state), annuity_xy(lt, 60, 61, .04, n = 2, benefit = weights))
})

test_that("several named benefits need a choice and are never overwritten", {
  policy <- base |> add_insurance("term", n = 2) |>
    add_insurance("term", n = 3, benefit = 5, id = "rider")
  expect_error(insurance_x(policy), "'insurance', 'rider'")
  expect_error(premium_x(policy), "component")
  expect_equal(insurance_x(policy, component = "rider"),
               insurance_x(lt, 60, .04, type = "term", n = 3, benefit = 5))
  expect_equal(premium_x(policy, component = "rider"),
               premium_x(lt, 60, .04, type = "term", n = 3, benefit = 5))
  expect_equal(reserve_x(policy, component = "rider", output = "value"),
               reserve_x(lt, 60, .04, type = "term", n = 3, benefit = 5, output = "value"))
  expect_error(insurance_x(policy, component = "other"), "'rider'")
  expect_error(add_insurance(policy, id = "rider"), "already")
  replaced <- add_insurance(policy, benefit = 9, id = "rider", replace = TRUE)
  expect_equal(replaced$components$rider$spec$benefit, 9)
  # The historical slot keeps replacing.
  expect_equal(add_insurance(policy, benefit = 3)$insurance$benefit, 3)
  expect_output(print(policy), "rider: insurance, term")
  expect_error(add_premium_schedule(add_insurance(policy, frac = "CF", id = "z")), "frac")
  expect_equal(attr(contract_cash_flows(policy |> add_premium_schedule(n_prem = 2), "net"), "apv_total"), 0)
  expect_error(contract_cash_flows(policy |> add_premium_schedule()), "n_prem")
})

test_that("invalid components stop with the reason", {
  expect_error(contract_cash_flows(base), "no payments")
  expect_error(contract_cash_flows(lt), "tidyact_life_contract")
  expect_error(contract_cash_flows(base |> add_annuity(), component = "x"), "'annuity'")
  expect_error(contract_cash_flows(base |> add_annuity(), premium = "net"), "premium schedule")
  expect_error(add_annuity(base, n = 1.3, k = 2), "whole number")
  expect_error(add_annuity(base, benefit = -1), "nonnegative")
  expect_error(add_annuity(base, benefit = list(both = 1, x_only = 1, y_only = 1)), "two-life")
  expect_error(add_annuity(base, h = .5), "`h`")
  expect_error(add_annuity(base, id = "insurance"), "`id`")
  expect_error(insurance_x(base |> add_insurance("variable_k", 1:3)), "insurance_variable_k")
  expect_identical(base$schema, 2L)
  expect_identical(base$ages, c(x = 60L))
})

test_that("simulations read the stored benefit and agree within their error", {
  life <- life_contract(soa08lt, x = 60, i = .05)
  term <- life |> add_insurance("term", n = 10, benefit = 100)
  sim <- simulate_insurance_x(term, n_sim = 4000, seed = 1)
  expect_identical(sim, simulate_insurance_x(soa08lt, 60, .05, type = "term", n = 10,
                                             benefit = 100, n_sim = 4000, seed = 1))
  rent <- life |> add_annuity(1200, n = 10, k = 12, timing = "due")
  pv <- simulate_annuity_x(rent, n_sim = 4000, seed = 1)
  expect_identical(pv, simulate_annuity_x(soa08lt, 60, .05, n = 10, k = 12, timing = "due",
                                          payment = 100, n_sim = 4000, seed = 1))
  for (case in list(list(sim, term), list(pv, rent))) {
    x <- case[[1]][[grep("^(pv|present)", names(case[[1]]), value = TRUE)[1]]]
    exact <- attr(contract_cash_flows(case[[2]]), "apv_total")
    expect_lt(abs(mean(x) - exact), 4 * sd(x) / sqrt(4000))
  }
  expect_error(simulate_insurance_x(life |> add_insurance(h = 2)), "deferment")
  expect_error(simulate_annuity_x(life |> add_annuity(h = 2)), "deferment")
})
