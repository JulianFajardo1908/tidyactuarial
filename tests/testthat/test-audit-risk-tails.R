# Cases of the independent audit of 0.3.0 for tails, truncation and numerical
# stability in risk theory. Expected values are analytic.

model <- function(frequency, severity) collective_risk_spec(frequency, severity = severity)
two_points <- severity_spec("discrete", values = 1:2, probs = c(.5, .5))
moments_of <- function(grid) {
  with(grid$grid, c(sum(probability), sum(loss * probability),
                    sum(loss^2 * probability) - sum(loss * probability)^2))
}

test_that("Panjer recursion starts when P(S = 0) underflows", {
  # E[S] = lambda E[X], Var(S) = lambda E[X^2]; the recursion must recover both.
  for (lambda in c(740, 800, 3000)) {
    grid <- aggregate_distribution(model(frequency_spec("poisson", lambda = lambda), two_points),
                                   method = "panjer", tol = 1e-12)
    expect_equal(moments_of(grid), c(1, 1.5 * lambda, 2.5 * lambda), tolerance = 1e-8)
  }
  size <- 400
  negative <- aggregate_distribution(
    model(frequency_spec("negative_binomial", size = size, prob = .1), two_points),
    method = "panjer", tol = 1e-12
  )
  count <- c(size * 9, size * .9 / .01)
  expect_equal(moments_of(negative), c(1, 1.5 * count[1], .25 * count[1] + 2.25 * count[2]),
               tolerance = 1e-8)
  # Binomial counts alternate signs. P(N = 0) = 2^-1000 is still representable,
  # 2^-8000 is not: both must give the exact mean and variance.
  for (size in c(1000, 8000)) {
    grid <- aggregate_distribution(
      model(frequency_spec("binomial", size = size, prob = .5), two_points), method = "panjer"
    )
    expect_equal(moments_of(grid), c(1, .75 * size, size * (.125 + .25 * 2.25)), tolerance = 1e-8)
  }
  # The scaled recursion joins the ordinary one: same model with units of 1.
  sure <- severity_spec("discrete", values = c(1, 2), probs = c(1 - 1e-14, 1e-14))
  grid <- aggregate_distribution(model(frequency_spec("poisson", lambda = 900), sure),
                                 method = "panjer", max_loss = 1000)
  near <- grid$grid[grid$grid$loss %in% c(800, 900, 1000), ]
  expect_equal(near$probability, dpois(c(800, 900, 1000), 900), tolerance = 1e-9)
  expect_equal(grid$tail_probability, ppois(1000, 900, lower.tail = FALSE), tolerance = 1e-9)
})

test_that("a loss limit on the lattice is kept by every method", {
  # 0.3 / 0.1 is slightly below 3 in binary arithmetic.
  tenths <- severity_spec("discrete", values = c(.1, .2), probs = c(.5, .5))
  binomial <- frequency_spec("binomial", size = 5, prob = .5)
  for (method in c("panjer", "convolution", "fft")) {
    grid <- aggregate_distribution(model(binomial, tenths), method = method, max_loss = .3)
    expect_equal(grid$grid$loss, c(0, .1, .2, .3))
    # P(S <= .1): no claim, or one claim of .1.
    expect_equal(sum(grid$grid$probability[1:2]), .5^5 + 5 * .5^5 * .5)
  }
  fixed <- model(frequency_spec("poisson", lambda = 2), severity_spec("degenerate", value = .1))
  grid <- aggregate_distribution(fixed, method = "analytic", max_loss = .3)
  expect_equal(grid$grid$probability, dpois(0:3, 2))
})

test_that("Burr and log-logistic stop-loss premiums hold in the tail and in any unit", {
  # Log-logistic with shape 2 and scale s: s (pi / 2 - atan(d / s)) = s atan(s / d).
  for (scale in c(1e-6, 1, 1e8)) for (ratio in c(.5, 10, 1e4)) {
    x <- severity_spec("loglogistic", shape = 2, scale = scale)
    expect_equal(stop_loss_premium(x, ratio * scale)$premium / scale, atan(1 / ratio),
                 tolerance = 1e-12)
  }
  # Burr with shape1 = 1 is Pareto II.
  for (d in c(0, 5, 1e6)) {
    burr <- severity_spec("burr", shape1 = 1, shape2 = 6, scale = 10)
    expect_equal(stop_loss_premium(burr, d)$premium / (2 * (1 + d / 10)^-5), 1,
                 tolerance = 1e-12)
  }
  # TVaR of the log-logistic with shape 2: v = s sqrt(p / (1 - p)).
  level <- c(.9, .999, 1 - 1e-8)
  v <- sqrt(level / (1 - level))
  x <- severity_spec("loglogistic", shape = 2, scale = 1)
  expect_equal(tail_value_at_risk(x, level)$tail_value_at_risk, v + atan(1 / v) / (1 - level),
               tolerance = 1e-7)
  # A bounded custom loss measured in very small units: uniform on (0, b).
  b <- 1e-7
  uniform <- severity_spec("custom", custom = list(
    cdf = function(q, params, lower.tail = TRUE, log.p = FALSE) {
      punif(q, 0, 1e-7, lower.tail = lower.tail, log.p = log.p)
    },
    pdf = function(x, params, log = FALSE) dunif(x, 0, 1e-7, log = log),
    support = list(type = "continuous", lower = 0, upper = b)
  ))
  expect_equal(stop_loss_premium(uniform, .9 * b)$premium / b, .1^2 / 2, tolerance = 1e-8)
})

test_that("variances do not lose their digits in large portfolios", {
  variance <- function(frequency, severity = severity_spec("degenerate", value = 1)) {
    aggregate_moments(model(frequency, severity), 2, "central")$value
  }
  for (size in c(1e4, 1e8, 1e14)) {
    expect_equal(variance(frequency_spec("poisson", lambda = size)) / size, 1)
    expect_equal(variance(frequency_spec("binomial", size = size, prob = .5)) / (size / 4), 1)
  }
  gamma <- severity_spec("gamma", shape = 1e18, rate = 1e9)
  expect_equal(distribution_moments(gamma, 2, "central")$value, 1)
  expect_equal(distribution_moments(gamma, 2, "cumulant")$value, 1)
  # Compound Poisson: third and fourth central moments from lambda E[X^k].
  big <- model(frequency_spec("poisson", lambda = 1e8), two_points)
  expect_equal(aggregate_moments(big, 3:4, "central")$value,
               c(1e8 * 4.5, 1e8 * 8.5 + 3 * (1e8 * 2.5)^2))
  premium <- risk_premium(big, "standard_deviation", theta = 2)
  expect_equal(premium$loading, 2 * sqrt(2.5e8))
  # Divergent variances are still reported as such.
  heavy <- severity_spec("pareto", shape = 1.5, scale = 10)
  expect_identical(distribution_moments(heavy, 2, "central")$status, "infinite")
  expect_identical(distribution_moments(heavy, 2, "cumulant")$status, "undefined")
  expect_identical(aggregate_moments(model(frequency_spec("poisson", lambda = 2), heavy),
                                     2, "central")$status, "infinite")
})

test_that("empirical quantiles reach the k-th of n observations at level k / n", {
  for (n in c(6, 17, 49, 1000)) {
    k <- seq_len(n - 1)
    expect_equal(value_at_risk(seq_len(n), k / n)$value_at_risk, k)
  }
  # TVaR of 1:n at level k / n is the mean of the n - k largest.
  expect_equal(tail_value_at_risk(1:49, 11 / 49)$tail_value_at_risk, mean(12:49))
})

test_that("a discretized heavy tail reports the mean it leaves out", {
  pareto <- severity_spec("pareto", shape = 1.2, scale = 10)
  capped <- discretize_severity(pareto, step = 1, to = 200)
  detail <- capped$metadata$discretization
  expect_equal(detail$omitted_mean, 50 * 21^-.2)
  # Unbiased method: retained and omitted parts add up to E[X] = 50.
  expect_equal(distribution_moments(capped, 1)$value + detail$omitted_mean, 50)
  infinite <- discretize_severity(severity_spec("pareto", shape = .8, scale = 10), 1, to = 50)
  expect_identical(infinite$metadata$discretization$omitted_mean, Inf)
})
