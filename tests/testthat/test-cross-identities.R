# Identities checked against direct sums or closed forms written here, not
# against a second package function sharing the same engine.
lt <- data.frame(x = 60:70, lx = c(1000, 985, 960, 920, 865, 790, 690, 560, 400, 210, 0))
S <- function(t) lt$lx[match(60 + t, lt$x)] / 1000
D <- function(t) S(t) - S(t + 1)

test_that("accumulation composes and discount is its reciprocal", {
  for (i in c(-.3, 0, 1e-12, .06, 2)) {
    A <- function(s, t) accumulation_factor(s = s, t = t, i = i)
    expect_equal(A(1, 9), (1 + i)^8)
    expect_equal(A(1, 4) * A(4, 9), A(1, 9))
    expect_equal(A(1, 9) * discount_factor(s = 1, t = 9, i = i), 1)
  }
  delta <- function(t) .02 + .01 * t
  expect_equal(accumulation_factor(s = 1, t = 3, delta = delta), exp(.04 + .04))
})

test_that("financial annuity identities hold in every payment frequency", {
  for (k in c(1, 2, 4, 12)) for (timing in c("immediate", "due")) {
    times <- (seq_len(5 * k) - (timing == "due")) / k
    direct <- sum(1.07^-times)
    expect_equal(a_angle(5, k = k, i = .07, timing = timing), direct)
    expect_equal(s_angle(5, k = k, i = .07, timing = timing), direct * 1.07^5)
    expect_equal(a_angle(5, k = k, i = .07, h = 2, timing = timing), direct / 1.07^2)
  }
})

test_that("life annuities are per year and financial annuities per payment", {
  alive <- data.frame(x = 60:70, lx = 1000)
  for (k in c(1, 2, 4, 12)) for (timing in c("immediate", "due")) for (h in c(0, 2)) {
    expect_equal(
      annuity_x(alive, 60, .05, n = 4.5 + (k == 1) / 2, h = h, k = k, timing = timing),
      a_angle(4.5 + (k == 1) / 2, k = k, i = .05, h = h, timing = timing) / k
    )
    expect_equal(
      annuity_xy(alive, 60, 61, .05, n = 5, h = h, k = k, timing = timing),
      a_angle(5, k = k, i = .05, h = h, timing = timing) / k
    )
  }
})

test_that("survival and death probabilities are complementary and compose", {
  t <- c(0, .25, 1, 3.5, 7, 9.75, 10)
  for (frac in c("UDD", "CF", "Balducci"))
    expect_equal(t_px(lt, 60, t, frac = frac) + t_qx(lt, 60, t, frac = frac), rep(1, 7))
  expect_equal(t_px(lt, 60, 3) * t_px(lt, 63, 4), S(7))
})

test_that("commutation, insurance and annuity agree on a closed table", {
  v <- 1 / 1.05
  annuity <- sum(S(0:9) * v^(0:9))
  insurance <- sum(D(0:9) * v^(1:10))
  com <- commutation_table(lt, .05)
  expect_equal(com$Nx[1] / com$Dx[1], annuity)
  expect_equal(com$Mx[1] / com$Dx[1], insurance)
  expect_equal(annuity_x(lt, 60, .05, timing = "due"), annuity)
  expect_equal(insurance_x(lt, 60, .05), insurance)
  expect_equal(insurance + (.05 / 1.05) * annuity, 1)
})

test_that("premiums balance benefits and paths of reserves agree", {
  for (k in c(1, 4, 12)) {
    s <- premium_x(lt, 60, .05, type = "term", n = 6, benefit = 1e4, k = k,
                   output = "summary")
    expect_equal(s$premium_per_payment * k, s$premium_annualized)
    expect_equal(s$premium_annualized * annuity_x(lt, 60, .05, n = 6, k = k, timing = "due"),
                 1e4 * sum(D(0:5) * 1.05^-(1:6)))
    expect_equal(unname(reserve_x(lt, 60, .05, type = "term", n = 6, benefit = 1e4, k = k,
                                  t = 0, output = "value")), 0, tolerance = 1e-8)
  }
  pro <- reserve_x(lt, 60, .05, type = "endowment", n = 6, benefit = 1e4, output = "value")
  rec <- reserve_x(lt, 60, .05, type = "endowment", n = 6, benefit = 1e4,
                   method = "recursive", output = "value")
  expect_equal(pro, rec)
  # Independent recursion V(t+1) = [(V + P)(1+i) - q b] / p, V(0) = 0.
  P <- premium_x(lt, 60, .05, type = "endowment", n = 6, benefit = 1e4)
  V <- 0
  for (t in 0:4) V <- ((V + P) * 1.05 - 1e4 * D(t) / S(t)) * S(t) / S(t + 1)
  expect_equal(unname(reserve_x(lt, 60, .05, type = "endowment", n = 6, benefit = 1e4,
                                t = 5, output = "value")), V)
})

test_that("regular bond values start at the price and yields are recovered", {
  for (j in c(-.01, 1e-10, .03)) {
    flows <- c(rep(3.5, 9), 103.5)
    P <- sum(flows * (1 + j)^-(1:10))
    expect_equal(bond_price(100, .07, 5, k = 2, y_effective_per_period = j), P)
    expect_equal(bond_book_value(100, .07, 5, t = c(0, 5), k = 2,
                                 y_effective_per_period = j), c(P, 0))
  }
})

test_that("duration and convexity are derivatives in their stated coordinate", {
  face <- 100; c <- .07; n <- 5; h <- 1e-4
  for (k in c(1, 2, 12)) for (i in c(-.02, .06)) {
    flows <- rep(face * c / k, n * k); flows[n * k] <- flows[n * k] + face
    t <- seq_len(n * k) / k
    price_i <- function(i) sum(flows * (1 + i)^-t)
    price_z <- function(z) sum(flows * (1 + z / k)^-(t * k))
    d1 <- function(f, x) (f(x + h) - f(x - h)) / (2 * h)
    d2 <- function(f, x) (f(x + h) - 2 * f(x) + f(x - h)) / h^2
    z <- k * ((1 + i)^(1 / k) - 1)
    D <- bond_duration(face, c, n, k = k, y = i)
    C <- bond_convexity(face, c, n, k = k, y = i)
    P <- price_i(i)
    expect_equal(D$modified_duration_years_i, -d1(price_i, i) / P, tolerance = 1e-6)
    expect_equal(D$modified_duration_periods_j / k, -d1(price_z, z) / P, tolerance = 1e-6)
    expect_equal(C$discrete_convexity_years, d2(price_z, z) / P, tolerance = 1e-5)
    expect_equal(convexity_cash_flow(flows, t, rate = i), d2(price_i, i) / P, tolerance = 1e-5)
    # Chain rule between coordinates, as documented.
    j1 <- (1 + i)^(1 / k - 1) / k
    j2 <- (1 / k) * (1 / k - 1) * (1 + i)^(1 / k - 2)
    expect_equal(C$discrete_convexity_periods * j1^2 - D$modified_duration_periods_j * j2,
                 convexity_cash_flow(flows, t, rate = i))
  }
})

test_that("Redington conditions give a local surplus minimum", {
  i <- .05; L <- 1000; tl <- 6
  PV <- L * 1.05^-tl
  assets <- immunize_duration(L = L, t = tl, P = 100 * 1.05^-c(2, 10), D = c(2, 10), i = i)
  surplus <- function(r) sum(assets$w * 100 * (1 + r)^-c(2, 10)) - L * (1 + r)^-tl
  expect_equal(surplus(i), 0, tolerance = 1e-8)
  expect_gt(surplus(i + .005), 0)
  expect_gt(surplus(i - .005), 0)
  expect_equal(sum(assets$w * 100 * 1.05^-c(2, 10)), PV)
})

test_that("collective risk moments, engines and tails match finite sums", {
  x <- c(0, 1, 2, 5); f <- c(.1, .4, .3, .2)
  model <- function(N) collective_risk_spec(N, severity_spec("discrete", values = x, probs = f))
  EX <- sum(x * f); VX <- sum(x^2 * f) - EX^2

  # Binomial frequency: exact law by explicit convolution.
  bin <- model(frequency_spec("binomial", size = 3, prob = .4))
  g <- numeric(16); one <- numeric(16); one[x + 1] <- f; conv <- c(1, numeric(15))
  for (N in 0:3) {
    g <- g + dbinom(N, 3, .4) * conv
    conv <- vapply(0:15, function(s) sum(conv[1:(s + 1)] * one[(s + 1):1]), 0)
  }
  loss <- 0:15
  tvar <- function(p) {
    v <- loss[which(cumsum(g) >= p)[1]]
    v + sum(pmax(loss - v, 0) * g) / (1 - p)
  }
  for (method in c("panjer", "convolution", "fft")) {
    a <- aggregate_distribution(bin, method = method)
    full <- numeric(16); full[a$grid$loss + 1] <- a$grid$probability
    expect_equal(full, g, tolerance = 1e-10)
    expect_equal(stop_loss_premium(a, c(0, 4, 20))$premium,
                 c(sum(loss * g), sum(pmax(loss - 4, 0) * g), 0), tolerance = 1e-9)
    expect_equal(tail_value_at_risk(a, c(.5, .9))$tail_value_at_risk,
                 c(tvar(.5), tvar(.9)), tolerance = 1e-9)
  }

  # Poisson frequency: identities, and a tail recovered from E[S].
  poi <- model(frequency_spec("poisson", lambda = 3))
  expect_equal(aggregate_moments(poi, 1:3, "cumulant")$value,
               3 * c(EX, sum(x^2 * f), sum(x^3 * f)))
  expect_equal(aggregate_moments(poi, 2, "central")$value, 3 * VX + 3 * EX^2)
  cut <- aggregate_distribution(poi, method = "panjer", tol = 1e-4)
  fine <- aggregate_distribution(poi, method = "panjer", tol = 1e-14)
  expect_gt(cut$tail_probability, 0)
  expect_equal(stop_loss_premium(cut, 5)$premium,
               sum(pmax(fine$grid$loss - 5, 0) * fine$grid$probability), tolerance = 1e-9)
  # Omitted counts may be small losses: the same recovery is refused.
  fft <- aggregate_distribution(poi, method = "fft", tol = 1e-4)
  expect_error(stop_loss_premium(fft, 5), "uncomputed")
  expect_error(tail_value_at_risk(fft, .9), "unresolved")
})

test_that("loss and payment bases give the same aggregate", {
  x <- c(0, 100, 300, 1000); f <- c(.2, .4, .3, .1)
  loss <- collective_risk_spec(
    frequency_spec("poisson", lambda = 2),
    apply_coverage(severity_spec("discrete", values = x, probs = f), coverage_spec(deductible = 150))
  )
  payment <- to_payment_basis(loss)
  y <- pmax(x - 150, 0)
  expect_equal(aggregate_moments(payment, 1:3)$value, aggregate_moments(loss, 1:3)$value)
  expect_equal(aggregate_moments(loss, 1)$value, 2 * sum(y * f))
})
