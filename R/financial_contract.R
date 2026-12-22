#' Financial assumptions shared by several valuations
#'
#' @description
#' `financial_contract()` stores an interest-rate law and, optionally, the
#' term, payment frequency, deferment and timing that several financial
#' functions will share. It validates and prints those assumptions but computes
#' no value: each function keeps doing its own calculation, and every classic
#' call keeps working without a contract.
#'
#' @param i Numeric rate. One value defines a constant law. Several values
#'   define one rate for each interval given by `breaks`.
#' @param i_type Rate type: `"effective"`, `"nominal_interest"`,
#'   `"nominal_discount"` or `"force"`; one value, or one for each interval.
#' @param m Conversion frequency of nominal rates; one value, or one for each
#'   interval.
#' @param k Optional number of payments per year.
#' @param n Optional term in years.
#' @param h Optional deferment in years.
#' @param timing Optional payment timing: `"immediate"`, `"due"` or
#'   `"continuous"`.
#' @param breaks Interval limits in years, strictly increasing, with one more
#'   element than `i`. Required when `i` has several values. Rates are neither
#'   recycled nor extended outside these limits.
#'
#' @return An object of class `tidyact_financial_contract` with the rates as
#'   supplied (`i`, `i_type`, `m`), the interval limits (`breaks`, `NULL` for a
#'   constant law without limits), the annual force of each interval (`growth`)
#'   and the terms that were declared (`terms`).
#'
#' @details
#' **Interest law.** Interval \eqn{j} has constant force \eqn{\delta_j}, the
#' logarithm of its annual accumulation. For \eqn{s \le t},
#' \deqn{\log A(s,t)=\sum_j \delta_j\,\mathrm{length}\left([s,t]\cap[b_{j-1},b_j]\right).}
#' A payment on a limit \eqn{b_j} is discounted with the intervals before it.
#' If a valuation needs a time outside `breaks`, it stops.
#'
#' **Where the contract can be used.** Send it through the pipe, or supply it
#' as the rate argument (`i`, or `y` in bond functions):
#'
#' * cash flows: [present_value()], [future_value()], [pv_flow()], [fv_flow()],
#'   [accumulation_factor()], [discount_factor()], [plot_cash_flow()];
#' * annuities: [a_angle()], [s_angle()], [annuity_arith()], [annuity_geom()];
#' * loans: [amort_schedule()] (constant law) and [amort_schedule_general()];
#' * bonds: [bond_price()], [bond_book_value()], and, with a constant law,
#'   [bond_duration()] and [bond_convexity()];
#' * equivalent rates: [interest_equivalents()].
#'
#' **Precedence.** An argument written in the call wins over the contract, and
#' the contract wins over the default of the function. With a constant law,
#' writing only `i` in the call keeps the `i_type` and `m` of the contract. The
#' rate of a law with `breaks` cannot be replaced in the call; create another
#' contract. Terms that were not declared are not transferred.
#'
#' **Units.** `n` and `h` are always years. The amortization functions count
#' `n` in periods, so a declared term becomes `n * k` periods; an `n` written in
#' their call is still a number of periods. Bond coupons are contractual
#' amounts: the contract supplies the yield law, never the coupon rate.
#'
#' With a law by intervals there is no single annual rate. Tidy outputs of the
#' annuity functions report `i_type = "piecewise"`, the constant force
#' equivalent over the payment term, and no rate per period. Cash-flow
#' functions report the constant force equivalent for each valued interval.
#'
#' @examples
#' # The same assumptions in several valuations
#' terms <- financial_contract(
#'   i = 0.06, i_type = "nominal_interest", m = 12, k = 12, n = 5
#' )
#' terms
#' terms |> a_angle()
#' terms |> s_angle()
#' terms |> amort_schedule(principal = 10000) |> head(3)
#'
#' # Classic call, same value
#' a_angle(n = 5, k = 12, i = 0.06, i_type = "nominal_interest", m = 12)
#'
#' # Rates that change by year: 1000 at the start of each month for 3 years
#' law <- financial_contract(
#'   i = c(0.05, 0.06, 0.07), breaks = 0:3, k = 12, n = 3, timing = "due"
#' )
#' 1000 * a_angle(law)
#' law |> accumulation_factor(s = 0.5, t = 2.5)
#'
#' @seealso [life_contract()] for contracts that depend on survival.
#' @export
#' @md
financial_contract <- function(i, i_type = "effective", m = 1, k = NULL,
                               n = NULL, h = NULL, timing = NULL,
                               breaks = NULL) {
  if (missing(i) || !is.numeric(i) || !length(i) || any(!is.finite(i))) {
    stop("`i` must contain one or more finite numeric rates.", call. = FALSE)
  }
  size <- length(i)
  if (!length(i_type) %in% c(1L, size) || !length(m) %in% c(1L, size)) {
    stop("`i_type` and `m` must have length 1 or the length of `i`.", call. = FALSE)
  }
  if (anyNA(i_type)) stop("`i_type` must not contain NA.", call. = FALSE)
  growth <- .interest_basis(i_type = i_type, i = i, m = m)$growth

  if (is.null(breaks)) {
    if (size > 1L) {
      stop("Several rates require `breaks`, the limits in years of the interval of each rate.",
           call. = FALSE)
    }
  } else if (!is.numeric(breaks) || length(breaks) != size + 1L ||
             any(!is.finite(breaks)) || any(breaks < 0) || any(diff(breaks) <= 0)) {
    stop("`breaks` must contain `length(i) + 1` finite, nonnegative and strictly increasing times.",
         call. = FALSE)
  }

  scalar <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  if (!is.null(n) && (!scalar(n) || n <= 0)) {
    stop("`n` must be one finite positive number of years, or NULL.", call. = FALSE)
  }
  if (!is.null(h) && (!scalar(h) || h < 0)) {
    stop("`h` must be one finite nonnegative number of years, or NULL.", call. = FALSE)
  }
  if (!is.null(k) && (!scalar(k) || k < 1 || k != floor(k))) {
    stop("`k` must be one positive integer, or NULL.", call. = FALSE)
  }
  if (!is.null(timing) && (!is.character(timing) || length(timing) != 1L ||
      !timing %in% c("immediate", "due", "continuous"))) {
    stop("`timing` must be 'immediate', 'due', 'continuous', or NULL.", call. = FALSE)
  }

  terms <- list(n = n, k = k, h = h, timing = timing)
  structure(
    list(
      i = i,
      i_type = rep_len(tolower(i_type), size),
      m = rep_len(m, size),
      breaks = breaks,
      growth = growth,
      terms = terms[!vapply(terms, is.null, logical(1))]
    ),
    class = "tidyact_financial_contract"
  )
}

#' @export
print.tidyact_financial_contract <- function(x, ...) {
  cat("<financial contract>\n")
  nominal <- x$i_type %in% c("nominal_interest", "nominal_discount")
  rate <- paste0(format(x$i, trim = TRUE), " ", x$i_type,
                 ifelse(nominal, paste0(", m = ", x$m), ""))
  if (is.null(x$breaks)) {
    cat("  rate: ", rate, "\n", sep = "")
  } else {
    limits <- format(x$breaks, trim = TRUE)
    cat("  rates by interval, in years:\n")
    cat(paste0("    [", utils::head(limits, -1L), ", ", limits[-1L], "]: ", rate, "\n"),
        sep = "")
  }
  unit <- c(n = " years", k = " per year", h = " years", timing = "")
  for (term in names(x$terms)) {
    cat("  ", term, ": ", format(x$terms[[term]]), unit[[term]], "\n", sep = "")
  }
  invisible(x)
}

# log A(s, t) of the contract law, vectorized; negative when s > t.
.law_growth <- function(contract, s, t) {
  if (is.null(contract$breaks)) return(contract$growth * (t - s))
  breaks <- contract$breaks
  last <- breaks[length(breaks)]
  # Payment grids such as h + j / k may miss a limit only by rounding.
  slack <- 1e-10 * max(1, last)
  used <- c(s, t)
  used <- if (all(is.na(used))) breaks[c(1L, 1L)] else range(used, na.rm = TRUE)
  if (used[1L] < breaks[1L] - slack || used[2L] > last + slack) {
    stop(sprintf(
      "The contract gives rates from %s to %s years, but the valuation needs %s to %s. Extend `i` and `breaks`.",
      format(breaks[1L]), format(last), format(used[1L]), format(used[2L])
    ), call. = FALSE)
  }
  out <- 0
  for (j in seq_along(contract$growth)) {
    inside <- function(x) pmin(pmax(x, breaks[j]), breaks[j + 1L])
    out <- out + contract$growth[j] * (inside(t) - inside(s))
  }
  out
}

# Constant force equivalent to the law on each interval [s, t].
.law_mean_force <- function(contract, s, t) {
  total <- .law_growth(contract, s, t)
  ifelse(is.na(total) | t != s, total / (t - s), contract$growth[1L])
}

# Called on the first line of a financial function. Without a contract among
# the supplied arguments it returns NULL and the classic code runs. Otherwise it
# returns the arguments of the equivalent call (explicit value, then contract,
# then default). `law` is the contract when its rates change by interval.
.financial_call <- function(rate = "i", rate_type = "i_type", rate_m = "m",
                            other_rate = NULL) {
  fun <- sys.function(-1L)
  frame <- parent.frame()
  call <- match.call(fun, sys.call(-1L), envir = parent.frame(2L))
  supplied <- names(call)[-1L]
  absent <- vapply(supplied, function(name) {
    eval(call("missing", as.name(name)), frame)
  }, logical(1))
  args <- mget(supplied[!absent], envir = frame)
  is_contract <- vapply(args, inherits, logical(1), "tidyact_financial_contract")
  if (!any(is_contract)) return(NULL)
  if (sum(is_contract) > 1L) {
    stop("Supply only one financial contract.", call. = FALSE)
  }

  contract <- args[[which(is_contract)]]
  args <- args[!is_contract]
  arguments <- names(formals(fun))
  terms <- contract$terms
  if ("n" %in% arguments) {
    if (!"h" %in% arguments && isTRUE(terms$h > 0)) {
      stop("This function has no deferment `h`, but the contract declares one.", call. = FALSE)
    }
    if (!"timing" %in% arguments && !identical(terms$timing %||% "immediate", "immediate")) {
      stop("This function values payments at the end of each period, but the contract declares another `timing`.",
           call. = FALSE)
    }
  }
  terms <- terms[intersect(names(terms), setdiff(arguments, names(args)))]

  rates <- c(rate, rate_type, rate_m)
  written <- intersect(names(args), c(rates, other_rate))
  by_interval <- !is.null(contract$breaks)
  if (by_interval) {
    if (length(written)) {
      stop("A contract with rates by interval cannot be combined with `", written[1L],
           "`. Create another financial contract.", call. = FALSE)
    }
  } else if (!any(other_rate %in% written)) {
    from_contract <- stats::setNames(contract[c("i", "i_type", "m")], rates)
    terms <- c(terms, from_contract[setdiff(rates, written)])
  }
  list(args = c(args, terms), law = if (by_interval) contract)
}

`%||%` <- function(x, y) if (is.null(x)) y else x

.constant_law_only <- function(routed, alternative = "") {
  if (!is.null(routed$law)) {
    stop("This function needs one constant rate; the contract has rates by interval.",
         alternative, call. = FALSE)
  }
  routed$args
}

# A law by intervals enters the existing cash-flow engines as the constant force
# equivalent to each valued interval; the engines themselves do not change.
.equivalent_force_args <- function(routed, from = NULL) {
  args <- routed$args
  if (is.null(routed$law)) return(args)
  if (!is.null(args$date) && is.null(args$t)) {
    date <- as.Date(args$date)
    year <- if (identical(args$day_count, "act/360")) 360 else 365
    args$t <- as.numeric(date - min(date)) / year
    args$date <- NULL
  }
  if (!is.numeric(args$t)) stop("`t` must be a numeric vector.", call. = FALSE)
  s <- if (is.null(from)) 0 else args[[from]] %||% 0
  if (!is.numeric(s)) stop("`s` must be a numeric vector.", call. = FALSE)
  args$i <- .law_mean_force(routed$law, s, args$t)
  args$i_type <- "force"
  args
}

# Annuities under a law by intervals. The classic function, called at a zero
# rate, validates, recycles and builds the output; only the values that depend
# on the rate are computed here, as direct sums of its payment pattern.
.annuity_by_interval <- function(fun, routed) {
  args <- routed$args
  law <- routed$law
  if (any(args$perpetuity %in% TRUE)) {
    stop("A perpetuity needs a constant law; the rates of this contract end at ",
         format(max(law$breaks)), " years.", call. = FALSE)
  }
  tidy <- isTRUE(args$tidy)
  args$tidy <- if (is.null(args$tidy) || isTRUE(args$tidy) || isFALSE(args$tidy)) TRUE else args$tidy
  out <- do.call(fun, c(args, list(i = 0, i_type = "force")))

  force <- rep(NA_real_, nrow(out))
  log_pv <- force
  log_fv <- force
  pv <- force
  fv <- force
  value_name <- intersect(
    c("annuity_factor", "accumulation_factor"), names(out)
  )[1L]
  for (row in which(!is.na(out[[value_name]]))) {
    n <- out$n[row]
    h <- out$h[row]
    force[row] <- .law_growth(law, h, h + n) / n
    if (out$timing[row] == "continuous") {
      # Exact integral on every interval of constant force inside the term.
      cuts <- unique(sort(c(h, h + n, law$breaks[law$breaks > h & law$breaks < h + n])))
      from <- utils::head(cuts, -1L)
      delta <- .law_growth(law, from, cuts[-1L]) / diff(cuts)
      pieces <- exp(mapply(.annuity_log_integral, -delta, diff(cuts)))
      discount <- -.law_growth(law, 0, from)
      pv[row] <- .cash_flow_sum(pieces, discount)
      fv[row] <- .cash_flow_sum(pieces, .law_growth(law, from, h + n))
      next
    }
    k <- out$k[row]
    index <- seq_len(round(n * k)) - 1
    times <- h + (index + (out$timing[row] == "immediate")) / k
    amount <- rep(1, length(index))
    log_growth <- 0
    if ("g_effective" %in% names(out)) {
      amount <- rep(out$P1[row], length(index))
      log_growth <- .interest_basis(out$g_type[row], out$g_input[row],
                                    out$g_m[row])$growth * index / k
    } else if ("pattern" %in% names(out)) {
      amount <- out$P1[row] + index * out$g[row]
    }
    pv[row] <- .cash_flow_sum(amount, log_growth - .law_growth(law, 0, times))
    fv[row] <- .cash_flow_sum(amount, log_growth + .law_growth(law, times, h + n))
  }

  if ("valuation" %in% names(out)) {
    out$present_value_factor <- pv
    out$accumulated_value_factor <- fv
    out$annuity_factor <- if (out$valuation[1L] == "present") pv else fv
  } else if (value_name == "annuity_factor") {
    out$annuity_factor <- pv
    out$present_value <- out$payment * pv
  } else {
    out$accumulation_factor <- fv
    out$future_value <- out$payment * fv
  }
  if (!tidy) return(out[[value_name]])

  out$i_input <- NA_real_
  out$i_type <- "piecewise"
  out$m[] <- NA
  out$i_effective <- expm1(force)
  if ("delta" %in% names(out)) out$delta <- force
  out$i_period <- NA_real_
  out$v_period <- NA_real_
  out
}

# Loan functions count n in periods; the contract declares it in years.
.loan_periods <- function(routed, supplied_n) {
  if (supplied_n || is.null(routed$args$n)) return(routed)
  periods <- routed$args$n * (routed$args$k %||% 1)
  if (abs(periods - round(periods)) > 1e-8) {
    stop("The contract term `n`, in years, must contain a whole number of periods: `n * k` is ",
         format(periods), ".", call. = FALSE)
  }
  routed$args$n <- round(periods)
  routed
}

# Remaining bond flows valued at each `t` with the law between both dates. The
# classic function validates dates and builds the output at a zero yield.
.bond_value_by_interval <- function(routed) {
  args <- routed$args
  tidy <- args$tidy
  if (is.null(tidy) || isFALSE(tidy)) args$tidy <- TRUE
  out <- do.call(bond_book_value, c(args, list(y = 0)))
  flows <- bond_cash_flows(out$face[1L], out$c[1L], out$n[1L], out$k[1L], out$R[1L],
                           check = FALSE)
  time <- flows$period / out$k[1L]
  start <- out$valuation_period / out$k
  out$book_value <- vapply(seq_along(start), function(j) {
    later <- flows$period > out$valuation_period[j]
    if (!any(later)) return(0)
    .cash_flow_sum(flows$cf[later], -.law_growth(routed$law, start[j], time[later]))
  }, numeric(1))
  out$yield_per_period <- NA_real_
  out$yield_effective_annual <- expm1(.law_mean_force(routed$law, start, out$n))
  out
}
