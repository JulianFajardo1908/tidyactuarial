lt <- tibble::tibble(x = 60:64, lx = c(1000, 800, 600, 300, 0))
policy <- life_contract(lt, x = 60, i = .04) |>
  add_insurance("endowment", n = 3, benefit = 10000)

test_that("a contract plots the payments of its own ledger", {
  flows <- contract_cash_flows(policy)
  direct <- plot_contingent_cash_flow(policy)
  expect_equal(direct$data, plot_contingent_cash_flow(flows)$data)
  pv <- plot_contingent_cash_flow(policy, view = "pv")
  expect_equal(pv$data$value, flows$pv)
  expect_silent(ggplot2::ggplot_build(direct))
})

test_that("components are separated only on request", {
  flows <- policy |> add_premium_schedule() |> contract_cash_flows("net")
  together <- plot_contingent_cash_flow(flows, view = "expected")
  expect_false("component" %in% names(together$data))
  separate <- plot_contingent_cash_flow(flows, view = "expected", by_component = TRUE)
  built <- ggplot2::ggplot_build(separate)
  expect_equal(nrow(built$layout$layout), 2L)
  expect_equal(as.character(separate$data$component), flows$component_id)
})

test_that("factors, unknown rows and missing components are refused", {
  expect_error(plot_contingent_cash_flow(policy |> add_premium_schedule()), "cannot share a plot")
  open <- life_contract(lt[1:3, ], x = 60, i = .04) |> add_annuity(n = 3)
  expect_error(suppressWarnings(plot_contingent_cash_flow(open)), "unknown probability")
  expect_error(plot_contingent_cash_flow(policy, by_component = NA), "by_component")
  explicit <- data.frame(t = 1, cf = 1, probability = 1, discount = 1, event = "certain")
  expect_error(plot_contingent_cash_flow(explicit, by_component = TRUE), "component_id")
  expect_error(plot_contingent_cash_flow(life_contract(lt, x = 60, i = .04)), "no payments")
})
