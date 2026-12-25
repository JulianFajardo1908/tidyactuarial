x <- c(1, 2, 5); f <- c(.5, .3, .2)
model <- collective_risk_spec(frequency_spec("poisson", lambda = 3),
                              severity_spec("discrete", values = x, probs = f))
ES <- 3 * sum(x * f); VS <- 3 * sum(x^2 * f)

test_that("each principle follows its definition", {
  out <- risk_premium(model, c("net", "expected_value", "variance", "standard_deviation"),
                      c(9, .2, .05, .3))
  expect_equal(out$premium, c(ES, 1.2 * ES, ES + .05 * VS, ES + .3 * sqrt(VS)))
  expect_equal(out$premium, out$mean + out$loading)
  expect_equal(out$theta, c(0, .2, .05, .3))
  expect_equal(out$status, rep("finite", 4))
  expect_equal(risk_premium(model)$premium, ES)
})

test_that("a change of currency converts only the variance loading", {
  scaled <- collective_risk_spec(frequency_spec("poisson", lambda = 3),
                                 severity_spec("discrete", values = 100 * x, probs = f))
  principles <- c("expected_value", "variance", "standard_deviation")
  expect_equal(risk_premium(scaled, principles, c(.2, .05 / 100, .3))$premium,
               100 * risk_premium(model, principles, c(.2, .05, .3))$premium)
})

test_that("missing moments never become finite premiums", {
  heavy <- function(shape) collective_risk_spec(
    frequency_spec("poisson", lambda = 1), severity_spec("pareto", shape = shape, scale = 10))
  out <- risk_premium(heavy(1.5), c("net", "variance", "variance"), c(0, .1, 0))
  expect_true(is.finite(out$premium[1]) && is.finite(out$premium[3]))
  expect_false(is.finite(out$premium[2]))
  expect_equal(out$status, c("finite", "infinite", "finite"))
  expect_false(any(is.finite(risk_premium(heavy(.8), c("net", "expected_value"), .1)$premium)))
})

test_that("invalid inputs stop", {
  expect_error(risk_premium(1), "collective_risk_spec")
  expect_error(risk_premium(model, "esscher"), "principle")
  expect_error(risk_premium(model, theta = -1), "theta")
  expect_error(risk_premium(model, c("net", "variance", "net"), 1:2), "theta")
})
