#' Payments of a life contract, one row per possible payment
#'
#' Lists the insurance benefits, annuity payments, survival benefits and
#' premiums of a [life_contract()], with the probability, discount and
#' contribution to the actuarial present value of each one.
#'
#' @param contract A `tidyact_life_contract` with at least one benefit or
#'   premium schedule.
#' @param premium Annual premium. `NULL` lists premiums as a unit factor, `"net"`
#'   uses the annual premium that balances the listed benefits, and a number is
#'   used as given. Each payment is `premium / k`.
#' @param component Optional names of the components to list. The default lists
#'   all of them.
#' @param perspective `"insured"` shows benefits as positive and premiums as
#'   negative; `"insurer"` shows the opposite.
#'
#' @return A tibble with one row per payment and these columns:
#'
#' * `component_id`, `component_type`: which part of the contract pays;
#' * `event`: `"death_interval"` if paid because the status ends inside the
#'   interval, `"survival"` if paid because it is in force at `t`;
#' * `state_from`, `state_to`: `"in_force"` and `"ended"`, or, for amounts by
#'   state of two lives, `"both"`, `"x_only"` or `"y_only"`;
#' * `interval_start`, `interval_end`: the interval of death, `NA` for payments
#'   on survival;
#' * `t`: payment time in years from issue;
#' * `cf`: signed amount if the event occurs;
#' * `probability`: probability of the event seen from issue;
#' * `discount`, `expected_cf`, `pv`;
#' * `known`: whether the life tables determine the probability. An amount of
#'   zero contributes zero even if the probability is unknown;
#' * `unit`: `"currency"`, or `"premium factor"` for unresolved premiums.
#'
#' The tibble carries attributes that keep four results apart:
#'
#' * `apv_benefits`: value of the listed benefits, `NA` if a probability that
#'   they need is unknown;
#' * `premium_factor`: value of one unit of annual premium, a factor and not an
#'   amount;
#' * `apv_premiums`: value of the premiums once they have an amount, `NA`
#'   before; `premium_status` is `"none"`, `"factor"` (no amount yet), `"net"`
#'   or `"given"`, and `premium` is the annual amount used;
#' * `apv_total`: signed sum of benefits and premiums. It is `NA` while the
#'   premiums are factors or a probability that it needs is unknown.
#'
#' `is_complete` is `TRUE` only for the net valuation of the whole contract:
#' every contribution known, a finite total, every premium with an amount and no
#' component left out (`omitted` names those excluded with `component`).
#' `components` has the value of each component, `apv_known` the sum of the known
#' monetary rows, `n_missing` the number of nonzero amounts with unknown
#' probability, and `perspective` the sign used.
#'
#' @details
#' For a contract with interest force \eqn{\delta}, each row contributes
#' \deqn{C_j\,P(E_j)\,e^{-\delta t_j}.}
#' The sum of a component equals [insurance_x()], [insurance_xy()],
#' [annuity_x()], [annuity_xy()] or [insurance_variable_k()] for that component,
#' under the same mortality. With `premium = "net"` and one insurance, the
#' premium equals [premium_x()] or [premium_xy()]; with several benefits it
#' balances all of them, and those functions require `component`. A net premium
#' must be finite and nonnegative.
#'
#' Payments are exact: a Woolhouse approximation requested for an annuity or
#' for the premiums is not applied here, and a message says so.
#'
#' Two lives are independent. The endowment is listed as a term insurance plus
#' a payment on survival, so its last year has two rows at the same time; they
#' are exclusive events, never a single one.
#'
#' **Open life tables.** A table is closed when its last row has `lx = 0`,
#' `qx = 1` or `px = 0`. If it is open, probabilities past its last age are
#' unknown: those rows have `known = FALSE`, the total is `NA`, and a warning
#' reports it. A whole-life benefit on an open table ends with one unknown row
#' that stands for everything that follows. A certain extinction in one table
#' settles the joint status even if the other table ends the year before. The classic functions assume by
#' default that nobody survives the year after the last age; see
#' [mortality_horizon].
#'
#' **Payments that cannot occur.** A benefit whose amounts are all zero, or that
#' starts after a certain extinction, is worth zero. Such a component may have no
#' rows; it stays in `components` with value zero.
#'
#' **Numerical limits.** Totals add amounts of opposite sign in double precision:
#' their rounding error is about 1e-16 times the sum of the absolute
#' contributions, so a balanced contract can show a tiny nonzero total.
#' Contributions too large to be represented cancel only if they share exactly
#' the same probability and discount; otherwise the total is not finite and a
#' warning says so.
#'
#' **Units.** With `premium = NULL` the premium rows hold `1 / k`, their value
#' is the premium annuity factor, and they are excluded from the monetary total.
#'
#' @family life-contingencies
#' @seealso [plot_contingent_cash_flow()], [apv_life_flow()], [payment_units]
#'
#' @examples
#' lt <- data.frame(x = 60:64, lx = c(1000, 800, 600, 300, 0))
#' policy <- life_contract(lt, x = 60, i = 0.04) |>
#'   add_insurance(type = "term", n = 3, benefit = 10000) |>
#'   add_premium_schedule()
#'
#' flows <- contract_cash_flows(policy, premium = "net")
#' flows
#' attr(flows, "components")
#' attr(flows, "apv_benefits")
#' attr(flows, "is_complete")
#'
#' # The same value from its definition and from the classic function
#' 10000 * (0.2 / 1.04 + 0.2 / 1.04^2 + 0.3 / 1.04^3)
#' insurance_x(policy)
#'
#' flows |> plot_contingent_cash_flow(view = "expected")
#'
#' @md
#' @export
contract_cash_flows <- function(
    contract,
    premium = NULL,
    component = NULL,
    perspective = c("insured", "insurer")
) {
  if (!inherits(contract, "tidyact_life_contract")) {
    stop("`contract` must be a `tidyact_life_contract` object.", call. = FALSE)
  }
  contract <- .read_contract(contract)
  perspective <- match.arg(perspective)
  net <- identical(premium, "net")
  if (!is.null(premium) && !net &&
      (!is.numeric(premium) || length(premium) != 1L || !is.finite(premium) || premium < 0)) {
    stop("`premium` must be NULL, \"net\", or one finite nonnegative annual amount.",
         call. = FALSE)
  }

  parts <- .contract_parts(contract)
  if (!length(parts)) {
    stop("The contract has no payments. Add them with `add_insurance()`, ",
         "`add_annuity()` or `add_premium_schedule()`.", call. = FALSE)
  }
  if (!is.null(component)) {
    if (!is.character(component) || !length(component) || !all(component %in% names(parts))) {
      stop("`component` must name components of the contract: ",
           paste0("'", names(parts), "'", collapse = ", "), ".", call. = FALSE)
    }
    kept <- parts[unique(component)]
  } else {
    kept <- parts
  }
  if (net && (!"premium_schedule" %in% names(kept) || length(kept) == 1L)) {
    stop("`premium = \"net\"` needs a premium schedule and the benefits that it pays for.",
         call. = FALSE)
  }
  if (any(vapply(kept, function(part) {
    !identical(part$spec$woolhouse %||% "none", "none") && part$spec$k > 1
  }, NA))) {
    message("Exact payments are listed; the Woolhouse approximation of the contract is not applied.")
  }

  life <- .contract_lives(contract)
  growth <- .interest_basis(contract$i_type, contract$i, contract$m)$growth
  rows <- lapply(names(kept), function(id) {
    part <- kept[[id]]
    spec <- part$spec
    out <- switch(part$kind,
      insurance = .insurance_payments(spec, life),
      annuity = .annuity_payments(spec, life),
      premium_schedule = .annuity_payments(.premium_terms(spec, parts), life)
    )
    out$component_id <- rep(id, nrow(out))
    out$component_type <- rep(part$kind, nrow(out))
    out
  })
  out <- dplyr::bind_rows(rows)
  is_premium <- out$component_type == "premium_schedule"
  # Discount and probability are combined before losing range.
  weight <- out$log_probability - growth * out$t
  # An amount of zero is worth zero whatever the probability, known or not.
  weight[out$log_probability == -Inf | out$cf == 0] <- -Inf

  # Value of one unit of annual premium, before any amount is applied.
  premium_factor <- .cash_flow_sum(out$cf[is_premium], weight[is_premium])
  premium_used <- NULL
  if (!is.null(premium)) {
    if (net) {
      factor <- premium_factor
      benefits <- .cash_flow_sum(out$cf[!is_premium], weight[!is_premium])
      # Benefits worth zero need no premium, even if the exact factor is unknown.
      if (is.na(factor) && benefits %in% 0) {
        paid <- is_premium & !is.na(weight)
        factor <- .cash_flow_sum(out$cf[paid], weight[paid])
      }
      if (is.na(factor) || is.na(benefits)) {
        stop("The net premium needs every payment probability, but the life table is open. ",
             "Close the table or use finite terms. See `?mortality_horizon`.", call. = FALSE)
      }
      if (!is.finite(factor) || factor <= 0) {
        stop("The premium schedule has no payment of positive finite value: its factor is ",
             format(factor), ".", call. = FALSE)
      }
      premium <- benefits / factor
      if (!is.finite(premium)) {
        stop("The net premium is not finite: the benefits are worth ", format(benefits),
             " and the premium factor is ", format(factor), ".", call. = FALSE)
      }
      if (premium < 0) {
        stop("The benefits have negative value (", format(benefits), "), so no premium ",
             "balances them. Check the signs of the amounts by state.", call. = FALSE)
      }
    }
    premium_used <- premium
    out$cf[is_premium] <- out$cf[is_premium] * premium
    weight[out$cf == 0] <- -Inf
  }
  resolved <- !is_premium | !is.null(premium)
  sign <- if (perspective == "insured") 1 else -1
  # An unresolved premium is a factor, not a payment by anyone: no sign.
  out$cf <- out$cf * ifelse(!resolved, 1, ifelse(is_premium, -sign, sign))

  probability <- exp(out$log_probability)
  pv <- .cash_flow_value(out$cf, weight)
  known <- !is.na(out$log_probability)
  unknown <- is.na(weight)
  out <- tibble::tibble(
    component_id = out$component_id,
    component_type = out$component_type,
    event = out$event,
    state_from = out$state_from,
    state_to = out$state_to,
    interval_start = out$interval_start,
    interval_end = out$interval_end,
    t = out$t,
    cf = out$cf,
    probability = probability,
    discount = exp(-growth * out$t),
    expected_cf = ifelse(out$cf == 0, 0, out$cf * probability),
    pv = pv,
    known = known,
    unit = ifelse(resolved, "currency", "premium factor")
  )

  total <- function(rows) {
    if (any(unknown[rows])) NA_real_ else .cash_flow_sum(out$cf[rows], weight[rows])
  }
  ids <- names(kept)
  attr(out, "components") <- tibble::tibble(
    component_id = ids,
    component_type = unname(vapply(kept, function(part) part$kind, "")),
    unit = unname(vapply(kept, function(part) {
      if (part$kind == "premium_schedule" && is.null(premium)) "premium factor" else "currency"
    }, "")),
    apv = vapply(ids, function(id) total(out$component_id == id), 0, USE.NAMES = FALSE),
    n_missing = vapply(ids, function(id) sum(unknown[out$component_id == id]), 0L,
                       USE.NAMES = FALSE)
  )
  missing_rows <- sum(unknown)
  unpriced <- any(!resolved)
  omitted <- setdiff(names(parts), ids)
  attr(out, "apv_benefits") <- if (any(!is_premium)) total(!is_premium) else NA_real_
  attr(out, "apv_premiums") <- if (any(is_premium) && !unpriced) total(is_premium) else NA_real_
  attr(out, "premium_factor") <- if (any(is_premium)) premium_factor else NA_real_
  attr(out, "premium_status") <- if (!any(is_premium)) "none" else
    if (unpriced) "factor" else if (net) "net" else "given"
  apv_total <- if (unpriced) NA_real_ else total(resolved)
  overflow <- !unpriced && missing_rows == 0L && !is.finite(apv_total)
  attr(out, "apv_total") <- apv_total
  attr(out, "apv_known") <- .cash_flow_sum(out$cf[resolved & !unknown], weight[resolved & !unknown])
  attr(out, "is_complete") <- missing_rows == 0L && !unpriced && !length(omitted) && !overflow
  attr(out, "omitted") <- omitted
  attr(out, "n_missing") <- missing_rows
  attr(out, "premium") <- premium_used
  attr(out, "perspective") <- perspective
  if (missing_rows) {
    warning(missing_rows, " of ", nrow(out), " payments have an unknown probability ",
            "because the life table is open, so their totals are NA. See `?mortality_horizon`.",
            call. = FALSE)
  }
  if (overflow) {
    warning("The total is not finite: contributions beyond the numeric range do not cancel. ",
            "Use a larger unit of money.", call. = FALSE)
  }
  out
}

# Probabilities needed by the payments of a contract, all measured from issue:
# survival and state occupation at `t`, and end of the status in (start, end].
# `years` is the last duration with observed mortality; `closed` says that the
# status has certainly ended there.
.contract_lives <- function(contract) {
  if (identical(contract$lives, "single")) {
    ends <- .mortality_horizon(contract$lt)
    lt <- ends$table
    basis <- .life_payment_basis(lt, contract$x, require_lx = TRUE)
    extinct <- if (ends$closed) min(lt$x[lt$lx == 0]) - contract$x else Inf
    # Past a certain extinction every probability is zero.
    survival <- function(t, frac) {
      if (t >= extinct) -Inf else basis$log_survival(t, frac)
    }
    return(list(
      default_frac = .table_frac(list(contract$lt)),
      years = min(extinct, max(lt$x) - contract$x),
      closed = ends$closed,
      survival = survival,
      state = NULL,
      ending = function(start, end, frac) {
        if (start >= extinct) -Inf else basis$log_death(start, end, frac)
      }
    ))
  }

  tables <- if (is.data.frame(contract$lt)) rep(list(contract$lt), 2L) else contract$lt
  ends <- lapply(tables, .mortality_horizon)
  ages <- c(contract$x, contract$y)
  closed <- vapply(ends, function(z) z$closed, NA)
  years <- vapply(1:2, function(j) {
    lt <- ends[[j]]$table
    (if (closed[j]) min(lt$x[lt$lx == 0]) else max(lt$x)) - ages[j]
  }, 0)
  status <- if (contract$lives == "joint") "joint" else "last"
  occupation <- new.env(parent = emptyenv())
  state <- function(t, frac) {
    if (is.null(occupation[[frac]])) {
      occupation[[frac]] <- .two_life_annuity_basis(
        ends[[1L]]$table, ends[[2L]]$table, ages[1L], ages[2L], frac
      )
    }
    occupation[[frac]]$states(t, strict = TRUE)
  }
  annual <- .two_life_insurance_basis(ends[[1L]]$table, ends[[2L]]$table,
                                      ages[1L], ages[2L], status, settled = TRUE)
  # A state ends for certain with the first extinction of a life it needs alive.
  extinct <- ifelse(closed, years, Inf)
  extinct <- c(both = min(extinct), x_only = extinct[1L], y_only = extinct[2L])
  follow <- function(states) {
    end <- max(extinct[states])
    if (is.finite(end)) list(years = end, closed = TRUE) else
      list(years = min(years[!closed]), closed = FALSE)
  }
  whole <- follow(if (status == "joint") "both" else names(extinct))
  list(
    default_frac = .table_frac(tables),
    years = whole$years,
    closed = whole$closed,
    # Amounts by state may outlive the status of the contract.
    by_state = function(benefit) {
      paid <- names(extinct)[unlist(benefit[names(extinct)]) != 0]
      if (length(paid)) follow(paid) else whole
    },
    survival = function(t, frac) {
      logs <- state(t, frac)
      if (status == "joint") return(logs[["both"]])
      if (anyNA(logs)) return(NA_real_)
      top <- max(logs)
      if (top == -Inf) -Inf else top + log(sum(exp(logs - top)))
    },
    state = state,
    ending = function(start, end, frac) {
      if (status == "joint" && start >= extinct[["both"]]) return(-Inf)
      if (!.two_life_horizon_known(years, closed, status, end, grid = 1)) return(NA_real_)
      annual$death(start)
    }
  )
}

# Fractional-age assumption recorded in the tables, as the classic functions do.
.table_frac <- function(tables) {
  recorded <- unique(unlist(lapply(tables, attr, "frac")))
  recorded[recorded == "CML"] <- "CF"
  recorded <- unique(recorded[recorded %in% c("UDD", "CF", "Balducci")])
  if (length(recorded) > 1L) return(NULL)
  if (length(recorded)) recorded else "UDD"
}

.payment_rows <- function(t, cf, log_probability, event, state_from, state_to,
                          start = NA_real_, end = NA_real_) {
  tibble::tibble(t = t, cf = cf, log_probability = log_probability, event = event,
                 state_from = state_from, state_to = state_to,
                 interval_start = start, interval_end = end)
}

.insurance_payments <- function(spec, life) {
  k <- 1
  benefit <- spec$benefit
  if (spec$type == "variable_k") {
    k <- spec$k
    count <- if (is.finite(spec$n)) spec$n * k else length(benefit)
    if (abs(count - round(count)) > 1e-10) {
      stop("The variable benefits need an integer number of subperiods `n * k`.", call. = FALSE)
    }
    count <- round(count)
    # `t` is measured from the start of coverage, as in insurance_variable_k().
    if (is.function(benefit)) benefit <- benefit(seq_len(count) / k)
    if (!is.numeric(benefit) || !length(benefit) %in% c(1, count) || any(!is.finite(benefit))) {
      stop("The variable benefit must provide ", count, " finite amounts.", call. = FALSE)
    }
  } else if (spec$type == "whole") {
    # On an open table, one unknown year stands for the rest of the cover.
    count <- max(life$years - spec$h, 0) + !life$closed
  } else {
    count <- if (spec$type == "pure_endowment") 0 else spec$n
  }
  frac <- spec$frac %||% "UDD"
  index <- seq_len(count)
  start <- (spec$h * k + index - 1) / k
  end <- (spec$h * k + index) / k
  rows <- .payment_rows(
    t = end, cf = rep_len(benefit, count),
    log_probability = vapply(index, function(j) life$ending(start[j], end[j], frac), 0),
    event = "death_interval", state_from = "in_force", state_to = "ended",
    start = start, end = end
  )
  if (spec$type %in% c("endowment", "pure_endowment")) {
    maturity <- spec$h + spec$n
    rows <- dplyr::bind_rows(rows, .payment_rows(
      maturity, benefit, life$survival(maturity, frac), "survival", "in_force", "in_force"
    ))
  }
  rows
}

.annuity_payments <- function(spec, life) {
  frac <- spec$frac %||% life$default_frac
  if (is.null(frac)) {
    stop("The two life tables record different `frac` assumptions. Supply `frac` in the contract.",
         call. = FALSE)
  }
  first <- if (spec$timing == "immediate") 1 else 0
  if (is.finite(spec$n)) {
    count <- round(spec$n * spec$k)
  } else {
    # Payments before a certain end, or those known plus the first unknown one.
    follow <- if (is.list(spec$benefit)) life$by_state(spec$benefit) else life
    count <- max((follow$years - spec$h) * spec$k - first + !follow$closed, 0) + !follow$closed
  }
  index <- seq_len(count) - 1
  t <- (spec$h * spec$k + first + index) / spec$k
  if (!is.list(spec$benefit)) {
    return(.payment_rows(
      t, rep(spec$benefit / spec$k, length(t)),
      vapply(t, life$survival, 0, frac = frac), "survival", "in_force", "in_force"
    ))
  }
  paid <- Filter(function(z) z != 0, spec$benefit)
  if (!length(paid)) {
    return(.payment_rows(numeric(), numeric(), numeric(), "survival", "both", "both"))
  }
  occupied <- vapply(t, life$state, c(both = 0, x_only = 0, y_only = 0), frac = frac)
  rows <- lapply(names(paid), function(state) {
    .payment_rows(t, rep(paid[[state]] / spec$k, length(t)), unname(occupied[state, ]),
                  "survival", "both", state)
  })
  dplyr::bind_rows(rows)[order(rep(t, length(paid))), ]
}

# Premiums as an annuity of one unit per year. An inferred term is the cover of
# the insurance, as in premium_x().
.premium_terms <- function(spec, parts) {
  insurances <- Filter(function(part) part$kind == "insurance", parts)
  needs_cover <- is.null(spec$n_prem) || spec$premium_start == "deferred"
  if (needs_cover && length(insurances) != 1L) {
    stop("Write `n_prem` and use `premium_start = \"issue\"` in `add_premium_schedule()`: ",
         "they are only inferred from a single insurance.", call. = FALSE)
  }
  cover <- if (length(insurances)) insurances[[1L]]$spec
  n <- spec$n_prem
  if (is.null(n)) {
    n <- if (cover$type == "variable_k" && is.infinite(cover$n)) {
      length(cover$benefit) / cover$k
    } else if (cover$type == "whole") Inf else cover$n
  }
  if (is.finite(n) && abs(n * spec$k - round(n * spec$k)) > 1e-10) {
    stop("The premium term must contain a whole number of payments.", call. = FALSE)
  }
  list(benefit = 1, n = n, k = spec$k, timing = spec$timing, frac = spec$frac,
       h = if (spec$premium_start == "deferred") cover$h else 0)
}
