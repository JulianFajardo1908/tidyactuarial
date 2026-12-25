# Counterexamples of the second independent review. Expected values come from
# hand sums over the life table or from identities, not from other functions.
closed <- data.frame(x = 60:64, lx = c(1000, 800, 600, 300, 0))
open <- closed[1:4, ]
none <- list(both = 0, x_only = 0, y_only = 0)
couple <- function(lt_x = closed, lt_y = closed, lives = "joint") {
  life_contract(list(lt_x, lt_y), lives = lives, x = 60, y = 60, i = 0.04)
}
drawn <- function(p, layer = 2L) ggplot2::layer_data(p, layer)

# 1 -------------------------------------------------------------------------
test_that("an annuity with zero amounts in every state is worth zero", {
  for (lives in c("joint", "last_survivor")) for (n in c(3, Inf)) for (k in c(1, 12)) {
    for (lt_y in list(closed, open)) {
      contract <- couple(closed, lt_y, lives) |> add_annuity(none, n = n, k = k)
      expect_no_warning(flows <- contract_cash_flows(contract))
      expect_identical(attr(flows, "apv_total"), 0)
      expect_true(attr(flows, "is_complete"))
      expect_identical(attr(flows, "components")$apv, 0)
      expect_identical(attr(flows, "components")$unit, "currency")
      expect_type(flows$cf, "double")
      expect_type(flows$event, "character")
      expect_identical(annuity_xy(contract), 0)
    }
  }
})

test_that("a zero annuity does not disturb the other components", {
  policy <- couple() |>
    add_annuity(none, n = 3, id = "nothing") |>
    add_insurance("term", n = 2, benefit = 100) |>
    add_premium_schedule()
  flows <- contract_cash_flows(policy, premium = "net")
  # Joint survival: 1, .8^2, .6^2
  benefits <- 100 * ((1 - .64) / 1.04 + (.64 - .36) / 1.04^2)
  expect_equal(attr(flows, "premium"), benefits / (1 + .64 / 1.04))
  components <- attr(flows, "components")
  expect_identical(components$apv[components$component_id == "nothing"], 0)
  expect_false("nothing" %in% flows$component_id)
})

# 2 -------------------------------------------------------------------------
test_that("a zero amount is worth zero even with unknown probability", {
  life <- life_contract(open, x = 60, i = 0.04)
  zeros <- list(
    life |> add_insurance("whole", benefit = 0),
    life |> add_annuity(0),
    life |> add_insurance("endowment", n = 6, benefit = 0)
  )
  for (contract in zeros) {
    expect_no_warning(flows <- contract_cash_flows(contract))
    expect_identical(attr(flows, "apv_total"), 0)
    expect_identical(attr(flows, "n_missing"), 0L)
    expect_true(attr(flows, "is_complete"))
    # The probability itself is still reported as unknown.
    expect_true(any(!flows$known))
    expect_true(all(is.na(flows$probability[!flows$known])))
    expect_true(all(flows$expected_cf == 0))
  }
  mixed <- life |> add_insurance("variable_k", benefit = c(5, 10, 5, 0, 0), n = 5)
  expect_no_warning(flows <- contract_cash_flows(mixed))
  expect_equal(attr(flows, "apv_total"), 5 * .2 / 1.04 + 10 * .2 / 1.04^2 + 5 * .3 / 1.04^3)
})

test_that("nonzero amounts with unknown probability remain unknown", {
  life <- life_contract(open, x = 60, i = 0.04)
  expect_warning(
    flows <- contract_cash_flows(life |> add_insurance("variable_k", benefit = c(0, 0, 0, 7, 0), n = 5)),
    "1 of 5"
  )
  expect_true(is.na(attr(flows, "apv_total")))
  expect_identical(attr(flows, "n_missing"), 1L)
})

test_that("zero benefits need no premium, whatever the unknown mortality", {
  policy <- life_contract(open, x = 60, i = 0.04) |>
    add_insurance("whole", benefit = 0) |>
    add_premium_schedule()
  expect_no_warning(flows <- contract_cash_flows(policy, premium = "net"))
  expect_identical(attr(flows, "premium"), 0)
  expect_identical(attr(flows, "apv_total"), 0)
})

test_that("benefits deferred beyond a certain extinction are worth zero", {
  life <- life_contract(closed, x = 60, i = 0.04)
  contracts <- list(
    life |> add_insurance("whole", h = 10, benefit = 100),
    life |> add_insurance("term", n = 3, h = 10, benefit = 100),
    life |> add_insurance("endowment", n = 3, h = 10, benefit = 100),
    life |> add_annuity(100, h = 10),
    life |> add_annuity(100, h = 10, n = 5, k = 12),
    couple() |> add_insurance("whole", h = 10, benefit = 100),
    couple() |> add_annuity(100, h = 10),
    # The joint status ends with the first life although the other is unknown.
    couple(closed, open) |> add_insurance("whole", h = 10, benefit = 100),
    couple(closed, open) |> add_annuity(100, h = 10),
    couple(lives = "last_survivor") |> add_insurance("whole", h = 10, benefit = 100)
  )
  for (contract in contracts) {
    expect_no_warning(flows <- contract_cash_flows(contract))
    expect_identical(attr(flows, "apv_total"), 0)
    expect_true(attr(flows, "is_complete"))
  }
  # Without a certain extinction nothing is assumed.
  expect_warning(
    flows <- contract_cash_flows(couple(closed, open, "last_survivor") |> add_annuity(100, h = 10)),
    "unknown probability"
  )
  expect_true(is.na(attr(flows, "apv_total")))
})

# 3 -------------------------------------------------------------------------
test_that("overflowing contributions with a common factor cancel exactly", {
  # At force -400, 1e200 due in 1 year grows to 5e373, beyond double precision.
  certain <- data.frame(x = 60:62, lx = c(10, 10, 0))
  base <- life_contract(list(certain, certain), lives = "joint", x = 60, y = 60,
                        i = -400, i_type = "force")
  pay <- function(contract, amount, id) {
    add_annuity(contract, list(both = amount, x_only = 0, y_only = 0), n = 1, id = id)
  }
  flows <- contract_cash_flows(base |> pay(1e200, "in") |> pay(-1e200, "out"))
  expect_identical(flows$pv, c(Inf, -Inf))
  expect_identical(attr(flows, "apv_total"), 0)
  expect_true(attr(flows, "is_complete"))

  # A representable payment today survives the cancellation.
  third <- base |> pay(1e200, "in") |> pay(-1e200, "out") |>
    add_annuity(list(both = -1e300, x_only = 0, y_only = 0), n = 1, timing = "due", id = "now")
  expect_equal(attr(contract_cash_flows(third), "apv_total"), -1e300)
  # An amount that nothing cancels cannot be represented: say so.
  expect_warning(flows <- contract_cash_flows(base |> pay(1e200, "in")), "not finite")
  expect_false(attr(flows, "is_complete"))
})

test_that("representable terms with overflowing partial sums are added", {
  total <- tidyactuarial:::.cash_flow_sum(c(1.5e308, 1.5e308, -1.5e308, -1.4e308), numeric(4))
  expect_equal(total / 1e307, 1)
  expect_identical(tidyactuarial:::.cash_flow_sum(c(1.5e308, 1.5e308), c(0, 0)), Inf)
})

# 5 -------------------------------------------------------------------------
test_that("principles based on the mean do not need the variance", {
  # Lomax(1.5, 10): E[X] = 20 and Var(X) = Inf.
  heavy <- collective_risk_spec(frequency_spec("poisson", lambda = 3),
                                severity_spec("pareto", shape = 1.5, scale = 10))
  out <- risk_premium(heavy, c("net", "expected_value", "variance", "standard_deviation"),
                      c(0, .2, .1, .1))
  expect_equal(out$premium, c(60, 72, Inf, Inf))
  expect_identical(out$status, c("finite", "finite", "infinite", "infinite"))

  # A custom severity that only knows its mean, returning NA or stopping.
  only_mean <- function(second) severity_spec("custom", a = 1, custom = list(
    pdf = function(x, params, log = FALSE) stats::dexp(x, log = log),
    raw_moment = function(order, params) if (order <= 1) 1 else second(),
    support = list(type = "continuous", lower = 0, upper = Inf)
  ))
  for (second in list(function() NA_real_, function() stop("no second moment"))) {
    model <- collective_risk_spec(frequency_spec("binomial", size = 5, prob = .3),
                                  only_mean(second))
    out <- risk_premium(model, c("net", "expected_value"), .2)
    expect_equal(out$premium, c(1.5, 1.8))
    expect_identical(out$status, c("finite", "finite"))
    expect_true(all(is.na(out$variance)))
  }
  expect_error(risk_premium(model, "variance", .2), "no second moment")
})

test_that("an infinite mean settles every premium", {
  model <- collective_risk_spec(frequency_spec("poisson", lambda = 3),
                                severity_spec("pareto", shape = .9, scale = 10))
  out <- risk_premium(model, c("net", "expected_value", "variance"), .1)
  expect_identical(out$premium, rep(Inf, 3))
  expect_identical(out$status, rep("infinite", 3))
})

# 6 -------------------------------------------------------------------------
test_that("the relative omitted mean is recorded and printed", {
  # Lomax: E[(X - d)+] / E[X] = (1 + d / scale)^(1 - shape)
  x <- discretize_severity(severity_spec("pareto", shape = 1.2, scale = 10), step = 1, to = 200)
  expect_equal(x$metadata$discretization$omitted_mean_ratio, 21^-.2)
  expect_output(print(x), "Mean omitted above 200: 27.2 (54.4% of the original mean)", fixed = TRUE)

  infinite <- discretize_severity(severity_spec("pareto", shape = .9, scale = 10), step = 1, to = 200)
  expect_identical(infinite$metadata$discretization$omitted_mean_ratio, NA_real_)
  expect_output(print(infinite), "Mean omitted above 200: infinite", fixed = TRUE)
  expect_no_match(paste(capture.output(print(severity_spec("gamma", shape = 2, rate = 1))),
                        collapse = " "), "omitted")
})

test_that("the omitted mean is not the error of the discretization", {
  # Exponential(1), step 1, to 5. "upper" also moves mass down inside the grid.
  x <- severity_spec("exponential", rate = 1)
  omitted <- exp(-5)
  mean_of <- function(method) {
    d <- discretize_severity(x, step = 1, to = 5, method = method)
    expect_equal(d$metadata$discretization$omitted_mean_ratio, omitted)
    sum(d$params$values * d$params$probs)
  }
  expect_equal(1 - mean_of("unbiased"), omitted)
  expect_equal(mean_of("upper"), sum(exp(-(1:5))))
  expect_gt(1 - mean_of("upper"), 50 * omitted)
})

# 7 -------------------------------------------------------------------------
endowment <- life_contract(closed, x = 60, i = 0.04) |>
  add_insurance("endowment", n = 3, benefit = 10000)

test_that("events that share a date are drawn apart and keep their date", {
  p <- plot_contingent_cash_flow(endowment, view = "pv")
  marks <- drawn(p)
  expect_equal(nrow(marks), 4L)
  expect_equal(anyDuplicated(marks$x), 0L)
  expect_equal(marks$x[1:2], c(1, 2))
  expect_equal(mean(marks$x[3:4]), 3)
  expect_lt(max(abs(marks$x - p$data$t)), 0.5)
  expect_equal(p$data$x, c(1, 2, 3, 3))
  expect_equal(p$data$value, 10000 * c(.2, .2, .3, .3) / 1.04^c(1, 2, 3, 3))
  expect_match(p$labels$caption, "side by side")

  term <- life_contract(closed, x = 60, i = 0.04) |> add_insurance("term", n = 3)
  alone <- plot_contingent_cash_flow(term)
  expect_identical(alone$data$x_plot, alone$data$x)
  expect_no_match(alone$labels$caption, "side by side")
})

test_that("amounts by state and dated events are drawn apart too", {
  states <- couple(lives = "last_survivor") |>
    add_annuity(list(both = 3, x_only = 2, y_only = 1), n = 2)
  marks <- drawn(plot_contingent_cash_flow(states, view = "contractual"))
  expect_equal(nrow(marks), 6L)
  expect_equal(anyDuplicated(marks$x), 0L)

  dated <- data.frame(date = as.Date(c("2027-01-01", "2027-01-01")), t = 1, cf = 1,
                      probability = c(.4, .6), discount = 1,
                      event = c("death_interval", "survival"))
  p <- plot_contingent_cash_flow(dated)
  expect_identical(p$data$x, rep(dated$date, 4L))
  expect_equal(length(unique(drawn(p)$x)), 2L)
})

test_that("components in their own panels are not displaced by the others", {
  flows <- endowment |> add_premium_schedule() |> contract_cash_flows("net")
  p <- plot_contingent_cash_flow(flows, view = "pv", by_component = TRUE)
  premiums <- p$data$component == "premium_schedule"
  expect_identical(p$data$x_plot[premiums], p$data$x[premiums])
})

# 8 -------------------------------------------------------------------------
test_that("premium factors are not labelled as money", {
  factors <- endowment |> add_premium_schedule() |>
    contract_cash_flows(component = "premium_schedule")
  p <- plot_contingent_cash_flow(factors, currency = "$")
  expect_no_match(paste(levels(p$data$measure), collapse = " "), "amount|cash flow|APV")
  expect_equal(sum(grepl("factor", levels(p$data$measure))), 3L)
  expect_no_match(paste(p$data$label, p$labels$subtitle), "$", fixed = TRUE)
  # 1 + .8 / 1.04 + .6 / 1.04^2 = 2.32
  expect_identical(p$labels$subtitle, "Premium annuity factor = 2.32")
  expect_equal(length(unique(drawn(p)$colour)), 1L)

  money <- endowment |> add_premium_schedule() |> contract_cash_flows("net")
  expect_true("Contractual amount" %in% levels(plot_contingent_cash_flow(money)$data$measure))
  explicit <- data.frame(t = 1, cf = 1, probability = .8, discount = 1,
                         event = "survival", unit = "factor")
  expect_identical(plot_contingent_cash_flow(explicit, currency = "$")$labels$subtitle,
                   "APV factor = 0.80")
})

# 9 -------------------------------------------------------------------------
test_that("a recognizable partial valuation is not called Total APV", {
  whole <- life_contract(open, x = 60, i = 0.04) |> add_insurance(benefit = 10000)
  flows <- suppressWarnings(contract_cash_flows(whole))
  subtitle <- plot_contingent_cash_flow(flows[flows$known, ])$labels$subtitle
  expect_match(subtitle, "Incomplete: 1 payment")
  expect_match(subtitle, "6439.18", fixed = TRUE)
  expect_no_match(subtitle, "Total")

  survival <- suppressWarnings(apv_life_flow(open, 60, t = 1:5, cf = rep(100, 5), i = .04))
  subtitle <- plot_contingent_cash_flow(survival[!is.na(survival$surv_prob), ])$labels$subtitle
  expect_match(subtitle, "Incomplete: 2 payments")

  all <- endowment |> add_premium_schedule()
  expect_match(
    plot_contingent_cash_flow(contract_cash_flows(all, component = "insurance"))$labels$subtitle,
    "^APV of the components shown"
  )
  unpriced <- contract_cash_flows(all)
  expect_match(plot_contingent_cash_flow(unpriced[unpriced$unit == "currency", ])$labels$subtitle,
               "^APV of the payments shown = 9106.17")
  net <- contract_cash_flows(all, "net")
  expect_match(plot_contingent_cash_flow(net[net$t == 3, ])$labels$subtitle,
               "^APV of the payments shown")
  expect_match(plot_contingent_cash_flow(endowment)$labels$subtitle, "^Total APV = 9106.17")
})

# 10 ------------------------------------------------------------------------
test_that("a nonzero balance is never printed as an exact zero", {
  rows <- function(cf) data.frame(t = 1, cf = cf, probability = 1, discount = 1, event = "certain")
  title <- function(cf, ...) plot_contingent_cash_flow(rows(cf), ...)$labels$subtitle
  # .1 + .2 - .3 leaves a residue near 1e-17 that depends on the platform.
  expect_match(title(c(.1, .2, -.3)), "0 up to rounding \\(computed: [1-9].*e-17\\)")
  expect_identical(title(c(5, -5)), "Total APV = 0.00")
  # Small, but far from rounding: it is a value.
  expect_identical(title(c(1, -.999999)), "Total APV = 1.00e-06")
  expect_match(title(c(1, -.999999), label_format = "full"), "1.00e-06", fixed = TRUE)
  # The sum of absolute values may overflow; the total must survive.
  expect_match(title(c(1.2e308, -1.1e308, 1e307)), "2.00e+307", fixed = TRUE)
})

# 11 ------------------------------------------------------------------------
test_that("captions and component titles describe what is drawn", {
  flows <- life_contract(closed, x = 60, i = 0.04) |>
    add_insurance("term", n = 3, benefit = 100) |>
    add_annuity(50, n = 2, id = "pension") |>
    add_premium_schedule() |>
    contract_cash_flows("net")
  expect_match(plot_contingent_cash_flow(flows)$labels$caption, "separate vertical scales")
  one <- plot_contingent_cash_flow(flows, view = "pv", by_component = TRUE)
  expect_no_match(one$labels$caption, "separate vertical scales")
  text_of <- function(g) c(g$label, unlist(lapply(c(g$children, g$grobs), text_of)))
  grDevices::pdf(NULL) # measuring text needs a device; do not write Rplots.pdf
  on.exit(grDevices::dev.off())
  table <- ggplot2::ggplotGrob(one)
  strips <- unlist(lapply(table$grobs[grepl("^strip-t", table$layout$name)], text_of))
  expect_setequal(strips, c("Insurance", "Premiums", "pension"))
  expect_setequal(as.character(one$data$component), unique(flows$component_id))
})

# 12 ------------------------------------------------------------------------
test_that("the Kaplan-Meier curve starts at survival one", {
  # Events at 2 and 4 among 4 lives: S = 3/4 on [2, 4), 3/8 afterwards.
  study <- km_lifetable(c(2, 3, 4, 5), c(1, 0, 1, 0), breaks = 0:5)
  curve <- drawn(plot_km(study), 1L)
  expect_equal(curve$x, c(0, 2, 3, 4, 5))
  expect_equal(curve$y, c(1, .75, .75, .375, .375))
  # The band keeps the documented limits: none where the estimate is one.
  band <- drawn(plot_km(study), 2L)
  expect_equal(min(band$x), 2)
  expect_equal(range(band$ymin), range(study$km$ci_low))
})

test_that("the initial stretch respects late entry and recorded origins", {
  late <- km_lifetable(c(62, 63, 65), c(1, 1, 0), entry = c(60, 61, 60), breaks = 60:65)
  expect_equal(drawn(plot_km(late), 1L)$x[1L], 60)
  at_zero <- data.frame(time = c(0, 1), S = c(.9, .5))
  expect_equal(drawn(plot_km(at_zero), 1L)$y, c(.9, .5))
})

# Two further defects -------------------------------------------------------
test_that("a recorded terminal probability closes the table in simulations", {
  terminal <- transform(open, qx = c(.2, .25, .5, 1))
  by_qx <- simulate_insurance_x(terminal, 60, .04, n_sim = 500, seed = 7)
  by_lx <- simulate_insurance_x(closed, 60, .04, n_sim = 500, seed = 7)
  expect_identical(by_qx, by_lx)
  expect_identical(simulate_annuity_x(terminal, 60, .04, k = 2, n_sim = 500, seed = 7),
                   simulate_annuity_x(closed, 60, .04, k = 2, n_sim = 500, seed = 7))
  # An open table is still not closed by assumption.
  expect_error(simulate_insurance_x(open, 60, .04, n_sim = 5), "close = TRUE")

  # A = sum v^(k+1) d(x+k) / l(x) on the SOA table, which ends with qx = 1.
  row <- soa08lt$x >= 40
  exact <- sum(soa08lt$dx[row] / 1.06^(seq_len(sum(row)))) / soa08lt$lx[soa08lt$x == 40]
  sim <- simulate_insurance_x(soa08lt, 40, .06, n_sim = 20000, seed = 1)$present_value
  expect_lt(abs(mean(sim) - exact), 4 * stats::sd(sim) / sqrt(20000))
})

test_that("the pure endowment of one life has a documented route", {
  life <- life_contract(closed, x = 60, i = 0.04)
  expect_error(add_insurance(life, "pure_endowment", n = 3), "add_annuity")
  pure <- life |> add_annuity(benefit = 5000, n = 1, h = 2)
  flows <- contract_cash_flows(pure)
  expect_equal(nrow(flows), 1L)
  expect_equal(flows$pv, 5000 * .3 / 1.04^3)
})
