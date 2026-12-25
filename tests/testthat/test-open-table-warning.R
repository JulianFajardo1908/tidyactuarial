# The default conventions keep their numbers and say when they were needed.

open <- data.frame(x = 60:65, lx = c(100000, 99000, 97500, 95500, 93000, 90000))
closed <- data.frame(x = 60:65, lx = c(1000, 800, 600, 300, 100, 0))
short <- data.frame(x = 60:63, lx = c(1000, 900, 700, 400))
message_part <- "after the last age of an open life table"

warnings_of <- function(code) {
  seen <- character()
  withCallingHandlers(code, warning = function(w) {
    seen <<- c(seen, conditionMessage(w))
    invokeRestart("muffleWarning")
  })
  seen
}

test_that("whole-life results on an open table warn once and keep their value", {
  calls <- list(
    quote(t_px(open, 60, 6)),
    quote(t_qx(open, 60, 6)),
    quote(t_pxy(open, 60, 60, 6)),
    quote(e_x(open, 60)),
    quote(e_xy(open, 60, 61)),
    quote(insurance_x(open, 60, .05)),
    quote(annuity_x(open, 60, .05)),
    quote(annuity_xy(open, 60, 61, .05)),
    quote(annuity_multi(open, c(60, 61), .05)),
    quote(commutation_table(open, .05)),
    quote(premium_x(open, 60, .05)),
    quote(reserve_x(open, 60, .05)),
    quote(open |> life_contract(x = 60, i = .05) |> add_insurance("whole") |> insurance_x())
  )
  for (call in calls) {
    seen <- warnings_of(value <- eval(call))
    expect_length(seen, 1L)
    expect_match(seen, message_part)
    old <- options(tidyactuarial.mortality_horizon = "compatible")
    expect_silent(accepted <- eval(call))
    options(old)
    expect_identical(value, accepted)
  }
})

test_that("each call of the user warns, whatever it calls inside", {
  expect_length(warnings_of(for (j in 1:2) premium_x(open, 60, .05)), 2L)
})

test_that("results inside the observed ages do not warn", {
  expect_silent(t_px(open, 60, 5))
  expect_silent(e_x(open, 60, t = 5))
  expect_silent(e_x(open, 60, t = 5.5)) # curtate: whole years only
  expect_warning(e_x(open, 60, t = 5.5, type = "complete"), message_part)
  expect_silent(insurance_x(open, 60, .05, n = 5, type = "term"))
  expect_silent(annuity_x(open, 60, .05, n = 6, timing = "due"))
  expect_warning(annuity_x(open, 60, .05, n = 6, timing = "immediate"), message_part)
  expect_silent(annuity_x(open, 60, .05, n = 5, k = 12, timing = "immediate"))
  expect_warning(annuity_x(open, 60, .05, n = 6, k = 12), message_part)
  expect_silent(premium_x(open, 60, .05, type = "term", n = 5))
  expect_warning(insurance_x(open, 60, .05, n = 6, type = "term"), message_part)
  expect_silent(insurance_x(open, 60, .05, n = 6, type = "term", benefit = 0))
})

test_that("an endowment ending after the last age does not depend on that year", {
  # In the last year the benefit is paid at the same date by death or survival.
  expect_silent(value <- insurance_x(open, 60, .05, n = 6, type = "endowment"))
  v <- 1 / 1.05
  expect_equal(value, sum(-diff(open$lx) / 1e5 * v^(1:5)) + .9 * v^6)
})

test_that("tables that record their closure never warn", {
  by_q <- lifetable(x = 60:64, lx = c(1000, 800, 600, 300, 100))
  for (lt in list(closed, by_q, soa08lt)) {
    expect_silent({
      t_px(lt, 60, 200)
      e_x(lt, 60, type = "complete")
      e_xy(lt, 60, 61, status = "last")
      insurance_x(lt, 60, .05)
      annuity_x(lt, 60, .05, k = 12)
      annuity_xy(lt, 60, 61, .05, status = "last")
      annuity_multi(lt, c(60, 61), .05)
      commutation_table(lt, .05)
      reserve_x(lt, 60, .05)
    })
  }
})

test_that("two lives warn only if the status needs the open table", {
  # The life on `closed` dies within five years; `open` is known for five.
  expect_silent(annuity_xy(list(open, closed), 60, 60, .05, timing = "due"))
  expect_silent(t_pxy(list(open, closed), 60, 60, 7))
  expect_silent(e_xy(list(open, closed), 60, 60))
  expect_warning(annuity_xy(list(open, closed), 60, 60, .05, status = "last"), message_part)
  expect_warning(t_pxy(list(open, closed), 60, 60, 7, status = "last"), message_part)

  # With `short` the default leaves out the payment due at time 3.
  known <- list(closed, short)
  v <- 1 / 1.05
  exact <- sum(c(1, .8 * .9, .6 * .7, .3 * .4) * v^(0:3))
  expect_silent(annuity_xy(known, 60, 60, .05, n = 3, timing = "due"))
  expect_warning(value <- annuity_xy(known, 60, 60, .05, timing = "due"), message_part)
  expect_lt(value, exact)

  # An income on the first life alone does not need the table of the second.
  one <- list(both = 1, x_only = 1, y_only = 0)
  expect_silent(value <- annuity_xy(known, 60, 60, .05, timing = "due", benefit = one))
  expect_equal(value, annuity_x(closed, 60, .05, timing = "due"))
})

test_that("the strict rule gives no such warning", {
  old <- options(tidyactuarial.mortality_horizon = "strict")
  on.exit(options(old))
  expect_silent(t_px(open, 60, 6))
  expect_error(insurance_x(open, 60, .05), "open life table")
})
