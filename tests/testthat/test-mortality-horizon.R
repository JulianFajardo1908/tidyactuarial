strict <- function(code) {
  old <- options(tidyactuarial.mortality_horizon = "strict")
  on.exit(options(old))
  force(code)
}

open <- data.frame(x = 60:65, lx = c(100000, 99000, 97500, 95500, 93000, 90000))
# The same mortality recorded in two ways: terminal qx = 1, and a final lx = 0.
by_q <- lifetable(x = 60:64, lx = c(1000, 800, 600, 300, 100))
by_l <- data.frame(x = 60:65, lx = c(1000, 800, 600, 300, 100, 0))
partial <- transform(open, qx = c(1 - lx[-1] / lx[-6], .3))

test_that("the default policy keeps the documented 0.2.2 results", {
  expect_null(getOption("tidyactuarial.mortality_horizon"))
  old_rule <- options(tidyactuarial.mortality_horizon = "compatible")
  on.exit(options(old_rule), add = TRUE)
  # Values computed with the published 0.2.2 code.
  expect_equal(insurance_x(open, 60, .05), 0.7560732075, tolerance = 1e-9)
  expect_equal(annuity_x(open, 60, .05, timing = "due"), 5.122462642, tolerance = 1e-9)
  expect_equal(annuity_xy(open, 60, 60, .05, timing = "due"), 4.295070326, tolerance = 1e-9)
  expect_equal(commutation_table(open, .05)$Mx[1], 4047.677515, tolerance = 1e-9)
  expect_equal(e_x(open, 60), 4.75)
  expect_identical(t_px(open, 60, 6), 0)
  expect_equal(annuity_multi(by_q, c(60, 60), .05, timing = "due"), 2.013799806,
               tolerance = 1e-9)
})

test_that("the option is validated", {
  old <- options(tidyactuarial.mortality_horizon = "other")
  on.exit(options(old))
  expect_error(t_px(open, 60, 1), "mortality_horizon")
})

test_that("strict policy never infers deaths or survival after an open table", {
  expect_equal(strict(t_px(open, 60, c(0, 5, 5.5, 6))), c(1, .9, NA, NA))
  expect_equal(strict(t_qx(open, 60, c(5, 6))), c(.1, NA))
  expect_true(is.na(strict(e_x(open, 60))))
  expect_true(is.na(strict(e_x(open, 60, t = 6, type = "complete"))))
  expect_equal(strict(e_x(open, 60, t = 5)), 4.75)
  expect_true(is.na(strict(e_xy(open, 60, 61))))
  for (call in list(
    quote(insurance_x(open, 60, .05)),
    quote(annuity_x(open, 60, .05)),
    quote(premium_x(open, 60, .05)),
    quote(reserve_x(open, 60, .05, t = 1)),
    quote(commutation_table(open, .05)),
    quote(annuity_xy(open, 60, 61, .05)),
    quote(annuity_multi(open, c(60, 61), .05))
  )) {
    expect_error(strict(eval(call)), "open life table")
  }
})

test_that("strict policy values finite terms inside the observed ages", {
  v <- 1 / 1.05
  deaths <- -diff(open$lx) / 1e5
  expect_equal(strict(insurance_x(open, 60, .05, n = 5, type = "term")),
               sum(deaths * v^(1:5)))
  expect_equal(strict(annuity_x(open, 60, .05, n = 6, timing = "due")),
               sum(open$lx / 1e5 * v^(0:5)))
  expect_error(strict(annuity_x(open, 60, .05, n = 6)), "required ages")
  expect_error(strict(annuity_x(open, 60, .05, n = 6, k = 12, woolhouse = "first")),
               "open life table")
})

test_that("a recorded terminal probability is used, and nothing beyond it", {
  # l(66) = 90000 * .7 = 63000 is known; l(67) is not.
  expect_equal(strict(t_px(partial, 60, c(5.5, 6, 6.5))), c(.9 * .85, .63, NA))
  v <- 1 / 1.05
  deaths <- -diff(c(open$lx, 63000)) / 1e5
  expect_equal(strict(insurance_x(partial, 60, .05, n = 6, type = "term")),
               sum(deaths * v^(1:6)))
  expect_error(strict(insurance_x(partial, 60, .05)), "open life table")
})

test_that("both ways of recording extinction agree under the strict policy", {
  for (frac in c("UDD", "CF", "Balducci")) {
    expect_equal(strict(t_px(by_q, 60, c(4, 4.5, 5, 7), frac = frac)),
                 t_px(by_l, 60, c(4, 4.5, 5, 7), frac = frac))
    expect_equal(strict(e_x(by_q, 60, type = "complete", frac = frac)),
                 e_x(by_l, 60, type = "complete", frac = frac))
    expect_equal(strict(e_xy(by_q, 60, 61, type = "complete", frac = frac, status = "last")),
                 e_xy(by_l, 60, 61, type = "complete", frac = frac, status = "last"))
    expect_equal(strict(annuity_multi(by_q, c(60, 61), .05, k = 4, frac = frac)),
                 strict(annuity_xy(by_l, 60, 61, .05, k = 4, frac = frac)))
  }
  expect_equal(strict(t_px(by_q, 60, 4.5)), .05) # .1 * (1 - .5)
  expect_equal(strict(insurance_x(by_q, 60, .05)), insurance_x(by_l, 60, .05))
})

test_that("known extinction settles a joint status, not a last-survivor one", {
  tables <- list(open, by_l)
  expect_identical(strict(t_pxy(tables, 60, 60, 5.5)), 0)
  expect_true(is.na(strict(t_pxy(tables, 60, 60, 5.5, status = "last"))))
  v <- 1 / 1.05
  direct <- sum(open$lx[1:3] / 1e5 * by_l$lx[3:5] / 600 * v^(0:2))
  expect_equal(strict(annuity_xy(tables, 60, 62, .05, timing = "due")), direct)
  expect_equal(strict(annuity_multi(tables, c(60, 62), .05, timing = "due")), direct)
  expect_error(strict(annuity_xy(tables, 60, 62, .05, status = "last")), "open life table")
  # Here the open table ends first, so the joint status is unknown too.
  expect_error(strict(annuity_xy(tables, 64, 62, .05)), "open life table")
})

test_that("strict annuity_multi follows the status beyond the shortest table", {
  v <- 1 / 1.05
  px <- by_l$lx[1:5] / 1000
  py <- c(1, 0, 0, 0, 0)
  expect_equal(strict(annuity_multi(by_l, c(60, 64), .05, timing = "due", status = "last")),
               sum((1 - (1 - px) * (1 - py)) * v^(0:4)))
})

test_that("insurance_variable_k accepts a recorded closing year", {
  expect_equal(insurance_variable_k(by_q, 60, .05, rep(1, 5), k = 1),
               insurance_x(by_q, 60, .05))
  expect_error(insurance_variable_k(open, 60, .05, rep(1, 6), k = 1), "horizon")
})
