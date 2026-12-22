open <- data.frame(x = 60:65, lx = c(1000, 990, 975, 955, 930, 900))

test_that("an incomplete flow cannot be read as a complete valuation", {
  expect_warning(
    out <- apv_life_flow(open, 60, t = c(4, 5, 6, 7), cf = rep(1000, 4), i = .05),
    "2 of 4 contributions are unknown"
  )
  known <- 1000 * c(.93 / 1.05^4, .9 / 1.05^5)
  expect_equal(out$pv, c(known, NA, NA))
  expect_equal(attr(out, "apv"), sum(known)) # Historical subtotal, unchanged.
  expect_equal(attr(out, "apv_known"), sum(known))
  expect_identical(attr(out, "apv_total"), NA_real_)
  expect_false(attr(out, "is_complete"))
  expect_identical(attr(out, "n_missing"), 2L)
  expect_error(plot_contingent_cash_flow(out), "finite")
})

test_that("a flow with no known contribution has an unknown total", {
  expect_warning(out <- apv_life_flow(open, 60, t = 8:9, cf = c(1, 1), i = .05))
  expect_identical(attr(out, "apv"), 0)
  expect_identical(attr(out, "apv_total"), NA_real_)
})

test_that("complete flows agree for signs, repeated times and any order", {
  expect_no_warning(
    out <- apv_life_flow(open, 60, t = c(3, 1, 1, 0), cf = c(-50, 20, 30, 7), i = .05)
  )
  expect_equal(attr(out, "apv_total"),
               -50 * .955 / 1.05^3 + 50 * .99 / 1.05 + 7)
  expect_identical(attr(out, "apv_total"), attr(out, "apv"))
  expect_true(attr(out, "is_complete"))
})

test_that("a null payment and a known extinction are zero, not unknown", {
  expect_no_warning(out <- apv_life_flow(open, 60, t = c(1, 9), cf = c(10, 0), i = .05))
  expect_equal(out$pv, c(9.9 / 1.05, 0))
  expect_true(is.na(out$surv_prob[2]))
  gap <- data.frame(x = c(60:62, 70:72), px = c(.5, 0, NA, .9, NA, NA))
  expect_no_warning(joint <- apv_life_flow(gap, c(60, 70), t = 2, cf = 1, i = 0,
                                           status = "first"))
  expect_identical(joint$surv_prob, 0)
  expect_warning(last <- apv_life_flow(gap, c(60, 70), t = 2, cf = 1, i = 0,
                                       status = "last"))
  expect_true(is.na(last$surv_prob))
})
